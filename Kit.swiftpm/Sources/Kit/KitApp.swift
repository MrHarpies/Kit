import SwiftUI
import UIKit

@main
struct KitApp: App {
    init() { pruneOldExports() }
    var body: some Scene {
        WindowGroup { KitRoot() }
    }
}

enum Tool: String, CaseIterable, Identifiable {
    case calendar, qr, contact, pdf, image, metadata, text, password, color, units, developer, archive, time, scanner
    var id: String { rawValue }
    var name: String {
        switch self {
        case .calendar: "Kalender"
        case .qr: "QR-Code"
        case .contact: "Kontakt"
        case .pdf: "PDF"
        case .image: "Bildkonverter"
        case .metadata: "Metadaten"
        case .text: "Text"
        case .password: "Passwort"
        case .color: "Farben"
        case .units: "Einheiten"
        case .developer: "Entwicklung"
        case .archive: "ZIP-Archiv"
        case .time: "Datum & Zeit"
        case .scanner: "Scanner & OCR"
        }
    }
    var subtitle: String {
        switch self {
        case .calendar: "Termine und Serien als ICS"
        case .qr: "Links, WLAN und Kontakte"
        case .contact: "Visitenkarten als VCF"
        case .pdf: "Zusammenführen, aufteilen und drehen"
        case .image: "JPEG, PNG und HEIC"
        case .metadata: "Bildinformationen und Datenschutz"
        case .text: "Analysieren und umformen"
        case .password: "Zufällige sichere Passwörter"
        case .color: "Farbcodes und Kontrast"
        case .units: "Maße und Datenmengen"
        case .developer: "JSON, Base64, Hashes und UUID"
        case .archive: "Dateien lokal bündeln"
        case .time: "Zeitstempel, Zeitzonen und Differenzen"
        case .scanner: "Dokumente und Text erfassen"
        }
    }
    var symbol: String {
        switch self {
        case .calendar: "calendar"
        case .qr: "qrcode"
        case .contact: "person.crop.rectangle"
        case .pdf: "doc.richtext"
        case .image: "photo.on.rectangle"
        case .metadata: "info.circle"
        case .text: "text.alignleft"
        case .password: "lock.shield"
        case .color: "paintpalette"
        case .units: "ruler"
        case .developer: "chevron.left.forwardslash.chevron.right"
        case .archive: "archivebox"
        case .time: "clock"
        case .scanner: "document.viewfinder"
        }
    }
    var tint: Color {
        switch self {
        case .calendar, .pdf: Color(uiColor: .systemRed)
        case .qr, .contact, .time: Color(uiColor: .systemBlue)
        case .image, .color: Color(uiColor: .systemPurple)
        case .password, .text: Color(uiColor: .systemGreen)
        case .units, .archive: Color(uiColor: .systemOrange)
        case .developer: Color(uiColor: .systemIndigo)
        case .metadata, .scanner: Color(uiColor: .systemTeal)
        }
    }
    var category: String {
        switch self {
        case .calendar, .time: "Datum & Zeit"
        case .contact, .pdf, .archive, .scanner: "Dokumente & Dateien"
        case .image, .metadata, .qr, .color: "Bilder & Gestaltung"
        case .text, .developer, .units, .password: "Text & Berechnungen"
        }
    }
}

enum Destination: String, CaseIterable, Identifiable {
    case overview = "Übersicht", favorites = "Favoriten", history = "Verlauf"
    var id: String { rawValue }
    var icon: String {
        switch self { case .overview: "square.grid.2x2"; case .favorites: "star"; case .history: "clock.arrow.circlepath" }
    }
}

// A stable identifier also lets existing favorites/history migrate untouched.
enum LibraryItem: Identifiable, Equatable {
    case native(Tool)
    case custom(SkillSpec)

    var id: String {
        switch self {
        case .native(let tool): tool.rawValue
        case .custom(let skill): "skill:" + skill.id
        }
    }
    static func == (lhs: LibraryItem, rhs: LibraryItem) -> Bool { lhs.id == rhs.id }
    var name: String {
        switch self { case .native(let tool): tool.name; case .custom(let skill): skill.title }
    }
    var subtitle: String {
        switch self { case .native(let tool): tool.subtitle; case .custom(let skill): skill.summary }
    }
    var symbol: String {
        switch self { case .native(let tool): tool.symbol; case .custom(let skill): skill.symbol }
    }
    var tint: Color {
        switch self { case .native(let tool): tool.tint; case .custom: Color(uiColor: .systemIndigo) }
    }
    var category: String {
        switch self { case .native(let tool): tool.category; case .custom: "Eigene Skills" }
    }
}

extension View {
    func sidebarSelection(_ selected: Bool) -> some View {
        self
            .foregroundStyle(selected ? Color.accentColor : Color.primary)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .listRowBackground(selected ? Color.accentColor.opacity(0.14) : nil)
    }
}

struct KitRoot: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @AppStorage("kit.favorites") private var favoriteIDs = "calendar,qr,pdf,color"
    @AppStorage("kit.history") private var historyIDs = ""
    @AppStorage("kit.skills.v1") private var storedSkills = Data()
    @AppStorage("kit.hiddenTools.v1") private var hiddenTools = ""
    @AppStorage("kit.usage.v1") private var usageData = Data()
    @AppStorage("kit.skillFolders.v1") private var folderData = Data()
    @AppStorage("kit.sidebarOrder.v1") private var rootOrderData = Data()
    @AppStorage("kit.collapsedFolders.v1") private var collapsedData = Data()
    @State private var sidebarEditMode: EditMode = .inactive
    @State private var destination: Destination = .overview
    @State private var selectionID: String?
    @State private var search = ""
    @State private var settings = false

    private var nativeTools: [LibraryItem] {
        let hidden = Set(hiddenTools.split(separator: ",").map(String.init))
        return Tool.allCases.filter { !hidden.contains($0.rawValue) }.map(LibraryItem.native)
    }
    private var customTools: [LibraryItem] {
        SkillStorage.decode(storedSkills).map(LibraryItem.custom)
    }
    private var allTools: [LibraryItem] { nativeTools + customTools }
    private var folders: [SkillFolder] { SkillFolders.decode(folderData) }
    private func matches(_ item: LibraryItem) -> Bool {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty || (item.name + " " + item.subtitle).localizedStandardContains(term)
    }
    private func items(for ids: String) -> [LibraryItem] {
        ids.split(separator: ",").compactMap { id in allTools.first { $0.id == String(id) } }
    }
    private var favorites: [LibraryItem] { items(for: favoriteIDs) }
    private var history: [LibraryItem] { items(for: historyIDs) }

    private func visit(_ item: LibraryItem) {
        let previous = historyIDs.split(separator: ",").map(String.init).filter { $0 != item.id }
        historyIDs = ([item.id] + previous).prefix(40).joined(separator: ",")
        usageData = UsageLedger.record(item: item, in: usageData)
    }

    private func toggle(_ item: LibraryItem) {
        var ids = favoriteIDs.split(separator: ",").map(String.init)
        if ids.contains(item.id) { ids.removeAll { $0 == item.id } }
        else { ids.append(item.id) }
        favoriteIDs = ids.joined(separator: ",")
    }

    private func open(_ item: LibraryItem) {
        if selectionID != item.id { visit(item) }
        selectionID = item.id
    }

    var body: some View {
        Group {
            if sizeClass == .regular { splitView }
            else { compactView }
        }
        .sheet(isPresented: $settings) {
            NavigationStack {
                KitSettingsView(
                    storedSkills: $storedSkills, hiddenTools: $hiddenTools,
                    usageData: $usageData, historyIDs: $historyIDs,
                    favoriteIDs: $favoriteIDs
                )
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Fertig") { settings = false }
                    }
                }
            }
        }
        .onChange(of: search) { _, value in
            if !value.isEmpty { sidebarEditMode = .inactive }
        }
        .onChange(of: allTools.map(\.id)) { _, ids in
            if let selectionID, !ids.contains(selectionID) { self.selectionID = nil }
            folderData = SkillFolders.cleaned(folderData, installed: Set(SkillStorage.decode(storedSkills).map(\.id)))
        }
    }

    private var splitView: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            NavigationStack {
                if let selectionID, let item = allTools.first(where: { $0.id == selectionID }) {
                    detail(item, showSettings: true)
                } else {
                    library(destination)
                }
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: "Werkzeuge suchen")
    }

    private var sidebar: some View {
        List {
            Section {
                ForEach(Destination.allCases) { item in
                    Button { destination = item; selectionID = nil } label: {
                        Label(item.rawValue, systemImage: item.icon)
                            .foregroundStyle(destination == item && selectionID == nil ? Color.accentColor : Color.primary)
                    }
                    .sidebarSelection(destination == item && selectionID == nil)
                    .keyboardShortcut(item == .overview ? "1" : item == .favorites ? "2" : "3", modifiers: .command)
                    .help(item.rawValue)
                }
            }
            SkillSidebarSection(folderData: $folderData, rootOrderData: $rootOrderData,
                                expandedData: $collapsedData, editMode: $sidebarEditMode,
                                tools: customTools, search: search, selectionID: selectionID, onOpen: open)
            Section("Werkzeuge") {
                ForEach(nativeTools.filter(matches)) { item in sidebarRow(item) }
            }
            if !search.isEmpty && allTools.filter(matches).isEmpty && !folders.contains(where: { $0.name.localizedStandardContains(search) }) {
                Text("Keine passenden Werkzeuge").foregroundStyle(.secondary)
            }
        }
        .listStyle(.sidebar)
        .environment(\.editMode, $sidebarEditMode)
        .toolbar {
            if !ProcessInfo.processInfo.isiOSAppOnMac {
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
            }
            if sidebarEditMode.isEditing {
                ToolbarItem(placement: .confirmationAction) { Button("Fertig") { sidebarEditMode = .inactive } }
            }
        }
        .navigationTitle("Kit")
        .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 340)
    }

    private func sidebarRow(_ item: LibraryItem) -> some View {
        Button { open(item) } label: {
            Label(item.name, systemImage: item.symbol)
                .foregroundStyle(selectionID == item.id ? Color.accentColor : Color.primary)
        }
        .sidebarSelection(selectionID == item.id)
    }

    private var compactView: some View {
        TabView(selection: $destination) {
            ForEach(Destination.allCases) { page in
                CompactToolTab(page: page, allTools: allTools, favorites: favorites, history: history,
                               folders: folders, search: $search, onOpen: visit, onToggleFavorite: toggle,
                               onSettings: { settings = true }) { item in
                    detail(item, showSettings: true)
                }
                .tabItem { Label(page.rawValue, systemImage: page.icon) }
                .tag(page)
            }
        }
    }

    @ViewBuilder private func toolContent(_ item: LibraryItem) -> some View {
        switch item {
        case .native(let tool): ToolScreen(tool: tool)
        case .custom(let skill):
            if let module = skill.module {
                SkillModuleView(skill: skill, module: module).id(skill)
            } else {
                SkillRunner(skill: skill).id(skill)
            }
        }
    }

    private func detail(_ item: LibraryItem, showSettings: Bool) -> some View {
        toolContent(item)
            .id(item.id)
            .navigationTitle(item.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { toggle(item) } label: {
                        Image(systemName: favorites.contains(item) ? "star.fill" : "star")
                            .foregroundStyle(favorites.contains(item) ? Color.orange : Color.primary)
                    }
                    .accessibilityLabel(favorites.contains(item) ? "Aus Favoriten entfernen" : "Als Favorit hinzufügen")
                    .sensoryFeedback(.selection, trigger: favorites.contains(item))
                }
                if showSettings {
                    ToolbarItem(placement: .primaryAction) {
                        Button { settings = true } label: {
                            Label("Einstellungen", systemImage: "gearshape")
                        }
                    }
                }
            }
    }

    private func library(_ page: Destination) -> some View {
        KitLibraryView(
            page: page, allTools: allTools, favorites: favorites,
            history: history, folders: folders, search: $search, onOpen: open,
            onToggleFavorite: toggle, onSettings: { settings = true }
        )
    }
}

private struct CompactToolTab<Detail: View>: View {
    let page: Destination
    let allTools: [LibraryItem]
    let favorites: [LibraryItem]
    let history: [LibraryItem]
    let folders: [SkillFolder]
    @Binding var search: String
    let onOpen: (LibraryItem) -> Void
    let onToggleFavorite: (LibraryItem) -> Void
    let onSettings: () -> Void
    @ViewBuilder let detail: (LibraryItem) -> Detail
    @State private var selection: String?

    var body: some View {
        NavigationStack {
            KitLibraryView(page: page, allTools: allTools, favorites: favorites, history: history, folders: folders,
                           search: $search, onOpen: { item in onOpen(item); selection = item.id },
                           onToggleFavorite: onToggleFavorite, onSettings: onSettings)
                .navigationDestination(item: $selection) { id in
                    if let item = allTools.first(where: { $0.id == id }) { detail(item) }
                    else { ContentUnavailableView("Werkzeug nicht verfügbar", systemImage: "square.dashed") }
                }
        }
        .onChange(of: allTools.map(\.id)) { _, ids in
            if let selection, !ids.contains(selection) { self.selection = nil }
        }
    }
}

// MARK: - Library components

/// Keep each ViewBuilder small so Swift Playgrounds can resolve the view types
/// independently, rather than inferring a single deeply nested ScrollView.
private struct KitLibraryView: View {
    let page: Destination
    let allTools: [LibraryItem]
    let favorites: [LibraryItem]
    let history: [LibraryItem]
    let folders: [SkillFolder]
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Binding var search: String
    let onOpen: (LibraryItem) -> Void
    let onToggleFavorite: (LibraryItem) -> Void
    let onSettings: () -> Void

    private var query: String {
        search.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var displayedTools: [LibraryItem] {
        let source: [LibraryItem]
        switch page {
        case .overview: source = allTools
        case .favorites: source = favorites
        case .history: source = history
        }
        let term = query
        guard !term.isEmpty else { return source }
        return source.filter { tool in
            let searchableText = tool.name + " " + tool.subtitle
            return searchableText.localizedStandardContains(term)
        }
    }

    private var sectionGroups: [LibraryToolGroup] {
        let tools = displayedTools
        if page != .overview {
            return tools.isEmpty ? [] : [LibraryToolGroup(title: page.rawValue, tools: tools)]
        }
        let categories: [String] = [
            "Eigene Skills", "Datum & Zeit", "Dokumente & Dateien",
            "Bilder & Gestaltung", "Text & Berechnungen"
        ]
        let assigned = Set(folders.flatMap(\.skillIDs))
        let folderGroups = folders.compactMap { folder -> LibraryToolGroup? in
            let items = tools.filter { item in item.id.hasPrefix("skill:") && folder.skillIDs.contains(String(item.id.dropFirst(6))) }
            return items.isEmpty ? nil : LibraryToolGroup(title: SkillFolders.path(for: folder.id, in: folders), tools: items, key: "folder:" + folder.id.uuidString)
        }
        return folderGroups + categories.compactMap { category in
            let items = tools.filter { $0.category == category && !($0.id.hasPrefix("skill:") && assigned.contains(String($0.id.dropFirst(6)))) }
            guard !items.isEmpty else { return nil }
            return LibraryToolGroup(title: category, tools: items)
        }
    }

    var body: some View {
        if sizeClass == .regular { libraryBody }
        else { libraryBody.searchable(text: $search, prompt: "Werkzeuge suchen") }
    }

    private var libraryBody: some View {
        ScrollView {
            libraryContent
                .frame(maxWidth: sizeClass == .regular ? 1120 : 760)
                .padding(20)
                .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(page == .overview ? "Kit" : page.rawValue)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: onSettings) {
                    Label("Einstellungen", systemImage: "gearshape")
                }
            }
        }
    }

    private var libraryContent: some View {
        VStack(alignment: .leading, spacing: 26) {
            if page == .overview && query.isEmpty && (history.first != nil || !favorites.isEmpty) {
                OverviewHighlights(recent: history.first, favorites: favorites, onOpen: onOpen)
            }
            if displayedTools.isEmpty {
                LibraryEmptyState(page: page, isSearching: !query.isEmpty)
            }
            ForEach(sectionGroups) { group in
                LibraryToolSection(
                    group: group,
                    showsHeading: page == .overview,
                    favorites: favorites,
                    onOpen: onOpen,
                    onToggleFavorite: onToggleFavorite
                )
            }
        }
    }
}

private struct LibraryToolGroup: Identifiable {
    let title: String
    let tools: [LibraryItem]
    var key: String? = nil
    var id: String { key ?? title }
}

private struct LibraryEmptyState: View {
    let page: Destination
    let isSearching: Bool

    var body: some View {
        ContentUnavailableView(
            isSearching ? "Keine Treffer" : "Noch nichts hier",
            systemImage: page.icon,
            description: Text(isSearching
                ? "Versuche einen anderen Suchbegriff."
                : "Öffne ein Werkzeug oder markiere es mit einem Stern.")
        )
    }
}

private struct OverviewHighlights: View {
    let recent: LibraryItem?
    let favorites: [LibraryItem]
    let onOpen: (LibraryItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            if let recent {
                RecentToolCard(tool: recent, onOpen: onOpen)
            }
            if !favorites.isEmpty {
                FavoriteToolGrid(tools: favorites, onOpen: onOpen)
            }
        }
    }
}

private struct RecentToolCard: View {
    let tool: LibraryItem
    let onOpen: (LibraryItem) -> Void

    var body: some View {
        Button(action: { onOpen(tool) }) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Zuletzt verwendet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(tool.name)
                        .font(.title2.bold())
                    Text(tool.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                ToolGlyph(tool: tool, large: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 28))
        }
        .buttonStyle(SoftPress())
    }
}

private struct FavoriteToolGrid: View {
    let tools: [LibraryItem]
    let onOpen: (LibraryItem) -> Void

    private let columns: [GridItem] = [
        GridItem(.adaptive(minimum: 106), spacing: 12)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Favoriten").font(.title2.bold())
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(tools) { tool in
                    FavoriteToolTile(tool: tool, onOpen: onOpen)
                }
            }
        }
    }
}

private struct FavoriteToolTile: View {
    let tool: LibraryItem
    let onOpen: (LibraryItem) -> Void

    var body: some View {
        Button(action: { onOpen(tool) }) {
            VStack(spacing: 9) {
                ToolGlyph(tool: tool, large: true)
                Text(tool.name)
                    .font(.subheadline.weight(.medium))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(SoftPress())
    }
}

private struct LibraryToolSection: View {
    let group: LibraryToolGroup
    let showsHeading: Bool
    let favorites: [LibraryItem]
    let onOpen: (LibraryItem) -> Void
    let onToggleFavorite: (LibraryItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showsHeading {
                Text(group.title).font(.title3.bold())
            }
            rows
        }
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    private var rows: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 900 : 350), spacing: 12)], spacing: 10) {
            ForEach(group.tools) { tool in
                LibraryToolRow(
                    tool: tool,
                    isFavorite: favorites.contains(tool),
                    onOpen: onOpen,
                    onToggleFavorite: onToggleFavorite
                )
                .frame(maxHeight: .infinity)
                .background(Color(uiColor: .secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }
}

private struct LibraryToolRow: View {
    let tool: LibraryItem
    let isFavorite: Bool
    let onOpen: (LibraryItem) -> Void
    let onToggleFavorite: (LibraryItem) -> Void

    var body: some View {
        Button(action: { onOpen(tool) }) {
            rowLabel
        }
        .buttonStyle(SoftPress())
        .hoverEffect(.highlight)
        .accessibilityAction(named: Text(isFavorite ? "Favorit entfernen" : "Favorit hinzufügen")) {
            onToggleFavorite(tool)
        }
        .contextMenu {
            Button(action: { onToggleFavorite(tool) }) {
                Label(isFavorite ? "Favorit entfernen" : "Favorit hinzufügen",
                      systemImage: "star")
            }
        }
    }

    private var rowLabel: some View {
        HStack(spacing: 14) {
            ToolGlyph(tool: tool)
            VStack(alignment: .leading, spacing: 3) {
                Text(tool.name).font(.body.weight(.medium))
                Text(tool.subtitle).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: isFavorite ? "star.fill" : "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(isFavorite ? Color(uiColor: .systemOrange) : Color(uiColor: .tertiaryLabel))
                .accessibilityHidden(true)
        }
        .padding(13)
        .contentShape(Rectangle())
    }
}

struct ToolGlyph: View {
    let tool: LibraryItem
    var large = false
    var icon: some View {
        Image(systemName: tool.symbol)
            .font(.system(size: large ? 31 : 21, weight: .medium))
            .symbolRenderingMode(.hierarchical)
    }
    var body: some View {
        icon
            .foregroundStyle(tool.tint)
            .frame(width: large ? 70 : 42, height: large ? 70 : 42)
            .background(tool.tint.opacity(0.10), in: RoundedRectangle(cornerRadius: large ? 23 : 12))
            .accessibilityHidden(true)
    }
}

private struct KitPressedKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var kitPressed: Bool { get { self[KitPressedKey.self] } set { self[KitPressedKey.self] = newValue } } }

struct SoftPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.kitPressed, configuration.isPressed)
            .foregroundStyle(.primary)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.70), value: configuration.isPressed)
    }
}

struct ToolScreen: View {
    let tool: Tool
    var body: some View {
        switch tool {
        case .calendar: CalendarTool()
        case .qr: QRTool()
        case .contact: ContactTool()
        case .pdf: PDFTool()
        case .image: ImageTool(metadataOnly: false)
        case .metadata: ImageTool(metadataOnly: true)
        case .text: TextTool()
        case .password: PasswordTool()
        case .color: ColorTool()
        case .units: UnitTool()
        case .developer: DeveloperTool()
        case .archive: ArchiveTool()
        case .time: TimeTool()
        case .scanner: ScannerTool()
        }
    }
}
