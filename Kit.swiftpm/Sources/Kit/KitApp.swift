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
    case calendar, qr, contact, pdf, image, metadata, text, password, color, units, developer, archive, time, scanner, skills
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
        case .skills: "Skills"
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
        case .skills: "Neue lokale Werkzeuge hinzufügen"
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
        case .skills: "puzzlepiece.extension"
        }
    }
    var tint: Color {
        switch self {
        case .calendar, .pdf: .red
        case .qr, .contact, .time: .blue
        case .image, .color: .purple
        case .password, .text: .green
        case .units, .archive: .orange
        case .developer: .indigo
        case .metadata, .scanner: .teal
        case .skills: .indigo
        }
    }
    var category: String {
        switch self {
        case .calendar, .time: "Datum & Zeit"
        case .contact, .pdf, .archive, .scanner: "Dokumente & Dateien"
        case .image, .metadata, .qr, .color: "Bilder & Gestaltung"
        case .text, .developer, .units, .password, .skills: "Text & Berechnungen"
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

struct KitRoot: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("kit.favorites") private var favoriteIDs = "calendar,qr,pdf,color"
    @AppStorage("kit.history") private var historyIDs = ""
    @State private var destination: Destination = .overview
    @State private var selection: Tool?
    @State private var presentedTool: Tool?
    @State private var search = ""
    @State private var settings = false
    var favorites: [Tool] { favoriteIDs.split(separator: ",").compactMap { Tool(rawValue: String($0)) } }
    var history: [Tool] { historyIDs.split(separator: ",").compactMap { Tool(rawValue: String($0)) } }

    func visit(_ tool: Tool) {
        historyIDs = ([tool] + history.filter { $0 != tool }).prefix(14).map(\.rawValue).joined(separator: ",")
    }
    func toggle(_ tool: Tool) {
        let next = favorites.contains(tool) ? favorites.filter { $0 != tool } : favorites + [tool]
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.76)) { favoriteIDs = next.map(\.rawValue).joined(separator: ",") }
    }
    var body: some View {
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    List {
                        Section {
                            ForEach(Destination.allCases) { item in
                                Button { destination = item; selection = nil } label: {
                                    Label(item.rawValue, systemImage: item.icon)
                                        .foregroundStyle(destination == item && selection == nil ? Color.accentColor : Color.primary)
                                }
                            }
                        }
                        Section("Werkzeuge") {
                            ForEach(Tool.allCases) { tool in
                                Button { selection = tool; visit(tool) } label: {
                                    Label(tool.name, systemImage: tool.symbol)
                                        .foregroundStyle(selection == tool ? Color.accentColor : Color.primary)
                                }
                            }
                        }
                    }
                    .listStyle(.sidebar)
                    .navigationTitle("Kit")
                    .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 340)
                    .toolbar { ToolbarItem(placement: .bottomBar) { Button("Einstellungen", systemImage: "gearshape") { settings = true } } }
                } detail: {
                    NavigationStack {
                        if let tool = selection {
                            detail(tool)
                        } else {
                            library(destination) { tool in selection = tool; visit(tool) }
                        }
                    }
                }
            } else {
                TabView(selection: $destination) {
                    ForEach(Destination.allCases) { item in
                        NavigationStack {
                            library(item) { tool in visit(tool); presentedTool = tool }
                        }
                        .tabItem { Label(item.rawValue, systemImage: item.icon) }
                        .tag(item)
                    }
                }
            }
        }
        .sheet(item: $presentedTool) { tool in
            NavigationStack { detail(tool).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fertig") { presentedTool = nil } } } }
        }
        .sheet(isPresented: $settings) {
            NavigationStack {
                Form {
                    Section("Datenschutz") {
                        Label("Verarbeitung auf diesem Gerät", systemImage: "iphone")
                        Text("Kit speichert Favoriten, den Werkzeugverlauf und installierte Skills lokal. Nur beim ausdrücklich gestarteten GitHub-Import wird eine Netzwerkverbindung aufgebaut. Exporte liegen temporär bereit.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Section {
                        Button("Verlauf löschen", role: .destructive) { historyIDs = "" }
                        Button("Favoriten zurücksetzen") { favoriteIDs = "calendar,qr,pdf,color" }
                    }
                    Section("Über Kit") { LabeledContent("Version", value: "1.0") }
                }
                .navigationTitle("Einstellungen")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { settings = false } } }
            }
        }
    }
    @ViewBuilder func detail(_ tool: Tool) -> some View {
        ToolScreen(tool: tool)
            .id(tool)
            .navigationTitle(tool.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { toggle(tool) } label: {
                        Image(systemName: favorites.contains(tool) ? "star.fill" : "star")
                            .foregroundStyle(favorites.contains(tool) ? Color.orange : Color.primary)
                            .symbolEffect(.bounce, value: reduceMotion ? false : favorites.contains(tool))
                    }
                    .accessibilityLabel(favorites.contains(tool) ? "Aus Favoriten entfernen" : "Als Favorit hinzufügen")
                    .sensoryFeedback(.selection, trigger: favorites.contains(tool))
                }
            }
    }
    func library(_ page: Destination, open: @escaping (Tool) -> Void) -> some View {
        let list = page == .favorites ? favorites : page == .history ? history : Tool.allCases
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = list.filter { query.isEmpty || ("\($0.name) \($0.subtitle)").localizedStandardContains(query) }
        return ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if page == .overview && query.isEmpty {
                    if let recent = history.first {
                        Button { open(recent) } label: {
                            HStack(alignment: .center, spacing: 16) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("Zuletzt verwendet").font(.subheadline).foregroundStyle(.secondary)
                                    Text(recent.name).font(.title2.bold())
                                    Text(recent.subtitle).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 4)
                                ToolGlyph(tool: recent, large: true)
                            }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
                            .background(.background, in: RoundedRectangle(cornerRadius: 28))
                        }.buttonStyle(SoftPress())
                    }
                    if !favorites.isEmpty {
                        Text("Favoriten").font(.title2.bold())
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 106), spacing: 12)], spacing: 14) {
                            ForEach(favorites) { tool in
                                Button { open(tool) } label: {
                                    VStack(spacing: 9) {
                                        ToolGlyph(tool: tool, large: true)
                                        Text(tool.name).font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
                                    }.frame(maxWidth: .infinity).padding(.vertical, 8)
                                }.buttonStyle(SoftPress())
                            }
                        }
                    }
                }
                if filtered.isEmpty {
                    ContentUnavailableView(query.isEmpty ? "Noch nichts hier" : "Keine Treffer", systemImage: page.icon, description: Text(query.isEmpty ? "Öffne ein Werkzeug oder markiere es mit einem Stern." : "Versuche einen anderen Suchbegriff."))
                }
                ForEach(page == .overview ? ["Datum & Zeit", "Dokumente & Dateien", "Bilder & Gestaltung", "Text & Berechnungen"] : [page.rawValue], id: \.self) { category in
                    let items = filtered.filter { page != .overview || $0.category == category }
                    if !items.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            if page == .overview { Text(category).font(.title3.bold()) }
                            VStack(spacing: 0) {
                                ForEach(items) { tool in
                                    Button { open(tool) } label: {
                                        HStack(spacing: 14) {
                                            ToolGlyph(tool: tool)
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(tool.name).font(.body.weight(.medium))
                                                Text(tool.subtitle).font(.footnote).foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                                        }.padding(13).contentShape(Rectangle())
                                    }.buttonStyle(SoftPress())
                                    .contextMenu { Button(favorites.contains(tool) ? "Favorit entfernen" : "Favorit hinzufügen", systemImage: "star") { toggle(tool) } }
                                    if tool != items.last { Divider().padding(.leading, 65) }
                                }
                            }.background(.background, in: RoundedRectangle(cornerRadius: 22))
                        }
                    }
                }
            }.frame(maxWidth: 760).padding(20).frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(page == .overview ? "Kit" : page.rawValue)
        .searchable(text: $search, prompt: "Werkzeuge suchen")
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Einstellungen", systemImage: "ellipsis") { settings = true } } }
    }
}

struct ToolGlyph: View {
    let tool: Tool
    var large = false
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.kitPressed) private var pressed
    var icon: some View {
        Image(systemName: tool.symbol)
            .font(.system(size: large ? 31 : 21, weight: .medium))
            .symbolRenderingMode(.hierarchical)
    }
    @ViewBuilder var animatedIcon: some View {
        switch tool {
        case .calendar, .color, .password: icon.symbolEffect(.wiggle, value: reduceMotion ? false : pressed)
        case .qr, .scanner: icon.symbolEffect(.pulse, value: reduceMotion ? false : pressed)
        case .time, .units: icon.symbolEffect(.rotate, value: reduceMotion ? false : pressed)
        default: icon.symbolEffect(.bounce, value: reduceMotion ? false : pressed)
        }
    }
    var body: some View {
        animatedIcon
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
        case .skills: SkillsTool()
        }
    }
}
