import SwiftUI
import Foundation
import UIKit
import UniformTypeIdentifiers

private enum InstallPhase: Equatable {
    case source, link, editing, review, batchReview, installing, success, failure
    var showsResult: Bool { self == .installing || self == .success || self == .failure }
}

struct SkillInstallWizard: View {
    @Binding var stored: Data
    let request: SkillInstallRequest
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var json: String
    @State private var draft = VisualSkillDraft()
    @State private var phase: InstallPhase
    @State private var visual: Bool
    @State private var moduleEditing = false
    @State private var moduleDraft = ModuleSkillDraft()
    @State private var link = ""
    @State private var folderMode = false
    @State private var entries: [SkillImportEntry] = []
    @State private var selectedEntries: Set<UUID> = []
    @State private var batchMode = false
    @State private var installedCount = 0
    @State private var loading = false
    @State private var filePicker = false
    @State private var sourceError = ""
    @State private var importTask: Task<Void, Never>?
    @State private var candidate: SkillSpec?
    @State private var failure = ""
    @State private var failedDuringInstall = false

    init(stored: Binding<Data>, request: SkillInstallRequest) {
        _stored = stored
        self.request = request
        _json = State(initialValue: request.json)
        _phase = State(initialValue: request.catalogBatch != nil ? .batchReview : request.chooseSource ? .source : .editing)
        _visual = State(initialValue: request.visual)
        if let editor = request.editor, editor != .local {
            _moduleEditing = State(initialValue: editor == .module)
            _folderMode = State(initialValue: editor == .githubFolder)
            _phase = State(initialValue: editor == .module ? .editing : .link)
        }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(phase == .source || phase == .link ? "Skill hinzufügen" : request.originalID == nil ? "Skill erstellen" : "Skill bearbeiten")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(phase.showsResult ? .hidden : .visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Abbrechen") { dismiss() }
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if phase == .editing || phase == .review || phase == .batchReview { footer }
                }
        }
        .interactiveDismissDisabled(phase == .installing)
        .onAppear {
            if let catalog = request.catalogBatch, entries.isEmpty {
                let items = catalog.map { skill -> SkillImportEntry in
                    do {
                        try skill.validate()
                        return SkillImportEntry(filename: skill.id + ".json", skill: skill)
                    } catch { return SkillImportEntry(filename: skill.id + ".json", problem: error.localizedDescription) }
                }
                showBatch(SkillImportEntry.withoutDuplicates(items))
            }
        }
        .task {
            if request.editor == .local { filePicker = true }
        }
        .onDisappear { importTask?.cancel() }
        .fileImporter(isPresented: $filePicker, allowedContentTypes: [.json], allowsMultipleSelection: true) { result in
            do {
                let urls = try result.get()
                guard !urls.isEmpty, urls.count <= 30 else { throw KitError.message("Wähle 1 bis 30 JSON-Dateien.") }
                if urls.count == 1, let url = urls.first {
                    let data = try readLocal(url, max: 65536)
                    guard let text = String(data: data, encoding: .utf8) else { throw KitError.message("Die Datei ist kein UTF-8-Text.") }
                    openEditor(text: text, visual: false)
                } else {
                    let loaded = urls.map { url -> SkillImportEntry in
                        do { return .checked(filename: url.lastPathComponent, data: try readLocal(url, max: 65536)) }
                        catch { return SkillImportEntry(filename: url.lastPathComponent, problem: error.localizedDescription) }
                    }
                    showBatch(SkillImportEntry.withoutDuplicates(loaded))
                }
            } catch { sourceError = error.localizedDescription }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .source: sourcePicker
        case .link: linkPicker
        case .editing:
            if moduleEditing {
                ModuleSkillEditor(draft: $moduleDraft)
            } else if visual {
                VisualSkillEditor(draft: $draft)
            } else {
                jsonEditor
            }
        case .review:
            if let candidate {
                SkillInstallReview(skill: candidate, replacing: SkillStorage.decode(stored).contains { $0.id == candidate.id })
            }
        case .batchReview: batchReview
        case .installing, .success, .failure:
            resultScreen
        }
    }

    private var sourcePicker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                Image(systemName: "puzzlepiece.extension.fill")
                    .font(.system(size: 48)).foregroundStyle(.tint)
                    .padding(.bottom, 6).accessibilityHidden(true)
                Text("Wie möchtest du starten?").font(.largeTitle.bold())
                Text("Wähle die Quelle für deinen neuen Skill.").foregroundStyle(.secondary)
                    .padding(.bottom, 10)
                sourceOption("Eigenen Skill erstellen", detail: "Schritt für Schritt, ohne Code", icon: "square.and.pencil") {
                    openEditor(text: "", visual: true)
                }
                sourceOption("Natives Modul konfigurieren", detail: "Funktion und Voreinstellungen wählen", icon: "slider.horizontal.3") {
                    moduleEditing = true; batchMode = false; changePhase(.editing)
                }
                sourceOption("Von GitHub importieren", detail: "Einzelne öffentliche JSON-Datei", icon: "link") {
                    folderMode = false; sourceError = ""; changePhase(.link)
                }
                sourceOption("GitHub-Ordner importieren", detail: "Mehrere Skills prüfen und installieren", icon: "folder.badge.plus") {
                    folderMode = true; sourceError = ""; changePhase(.link)
                }
                sourceOption("Aus Dateien importieren", detail: "Eine oder mehrere lokale JSON-Dateien auswählen", icon: "folder") { filePicker = true }
                sourceOption("JSON-Editor", detail: "Definition direkt bearbeiten", icon: "curlybraces") {
                    openEditor(text: SkillTemplates.note, visual: false)
                }
                ErrorRow(message: sourceError)
            }
            .padding(24).frame(maxWidth: 560).frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private func sourceOption(_ title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 15) {
                Image(systemName: icon).font(.title2.weight(.medium))
                    .foregroundStyle(.tint).frame(width: 46, height: 46)
                    .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.secondary)
            }
            .padding(15).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var linkPicker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(folderMode ? "GitHub-Ordner" : "GitHub-Link").font(.largeTitle.bold())
                Text(folderMode ? "Kopiere den öffentlichen Link zu einem Repository oder Ordner. Kit prüft die JSON-Dateien direkt darin (maximal 30)." : "Kopiere den öffentlichen Link zur JSON-Datei. Kit lädt sie erst nach deiner Bestätigung.")
                    .foregroundStyle(.secondary)
                TextField("https://github.com/…", text: $link, axis: .vertical)
                    .font(.body).lineLimit(3...5).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .keyboardType(.URL).padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityLabel("Öffentlicher GitHub-Link")
                ErrorRow(message: sourceError)
                if loading { ProgressView(folderMode ? "Ordner prüfen …" : "Datei laden …") }
                Button {
                    loadLink()
                } label: {
                    Label("Weiter", systemImage: "arrow.right")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                }.buttonStyle(.glassProminent).disabled(loading || link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Zurück") { importTask?.cancel(); loading = false; sourceError = ""; changePhase(.source) }
                    .buttonStyle(.glass)
            }
            .padding(24).frame(maxWidth: 560).frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private func openEditor(text: String, visual: Bool) {
        json = text; self.visual = visual; moduleEditing = false; sourceError = ""; batchMode = false; changePhase(.editing)
    }

    @MainActor private func loadLink() {
        loading = true; sourceError = ""
        let suppliedLink = link
        importTask = Task { @MainActor in
            defer { loading = false }
            do {
                if folderMode {
                    let result = try await GitHubImport.folder(suppliedLink)
                    try Task.checkCancellation()
                    link = ""; showBatch(result)
                } else {
                    let text = try await GitHubImport.single(suppliedLink)
                    try Task.checkCancellation()
                    link = ""; openEditor(text: text, visual: false)
                }
            } catch is CancellationError {} catch {
                if !Task.isCancelled { sourceError = error.localizedDescription }
            }
        }
    }

    private var chosenSkills: [SkillSpec] {
        entries.filter { selectedEntries.contains($0.id) }.compactMap(\.skill)
    }

    private func showBatch(_ items: [SkillImportEntry]) {
        entries = items
        let existing = Set(SkillStorage.decode(stored).map(\.id))
        selectedEntries = Set(items.filter { item in
            guard let skill = item.skill else { return false }
            return !existing.contains(skill.id)
        }.map(\.id))
        batchMode = true; installedCount = 0; changePhase(.batchReview)
    }

    private var batchReview: some View {
        let existing = Set(SkillStorage.decode(stored).map(\.id))
        return List {
            Section {
                Text("\(entries.filter { $0.skill != nil }.count) von \(entries.count) Dateien kompatibel")
                    .font(.title2.bold())
                Text("Wähle die Skills aus. Bereits installierte Skills sind zunächst abgewählt und werden nur bei Auswahl aktualisiert.")
                    .foregroundStyle(.secondary)
                Button("Alle kompatiblen auswählen") {
                    selectedEntries = Set(entries.filter { $0.skill != nil }.map(\.id))
                }
                Button("Auswahl aufheben") { selectedEntries = [] }
            }
            Section("Geprüfte Dateien") {
                ForEach(entries) { entry in
                    if let skill = entry.skill {
                        Toggle(isOn: Binding(get: { selectedEntries.contains(entry.id) }, set: { enabled in
                            if enabled { selectedEntries.insert(entry.id) } else { selectedEntries.remove(entry.id) }
                        })) {
                            VStack(alignment: .leading, spacing: 5) {
                                Label(skill.title, systemImage: skill.symbol).font(.headline)
                                Text(skill.summary).font(.subheadline).foregroundStyle(.secondary)
                                if let module = skill.module { Text(module.kind.disclosure).font(.caption).foregroundStyle(.secondary) }
                                Text(existing.contains(skill.id) ? "Aktualisierung · " + entry.filename : "Neu · " + entry.filename)
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Label(entry.filename, systemImage: "xmark.circle").foregroundStyle(.red)
                            Text(entry.problem ?? "Unbekannter Fehler").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private var jsonEditor: some View {
        Form {
            Section("JSON-Definition") {
                TextEditor(text: $json)
                    .font(.system(.body, design: .monospaced))
                    .frame(minHeight: 340)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .accessibilityLabel("JSON-Definition")
            }
            Section {
                Text("Felder definieren die Eingaben, Schritte verarbeiten sie und das Ausgabe-Template setzt alles zusammen. Änderungen werden erst nach dem Installieren gespeichert.")
                    .font(.footnote).foregroundStyle(.secondary)
                if request.originalID != nil {
                    Text("Die vorhandene ID muss unverändert bleiben.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            HStack {
                Text(phase == .editing ? "1 von 3 · Bearbeiten" : "2 von 3 · Prüfung bestanden")
                    .font(.footnote.weight(.medium)).foregroundStyle(.secondary)
                Spacer()
                Text(phase == .editing ? "33 %" : "67 %")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            ProgressView(value: phase == .editing ? 1.0 / 3.0 : 2.0 / 3.0)
                .accessibilityLabel("Installationsfortschritt")
            HStack(spacing: 12) {
                if phase == .review || phase == .batchReview || (phase == .editing && request.chooseSource) {
                    Button("Zurück") {
                        if phase == .batchReview && request.catalogBatch != nil { dismiss() }
                        else if phase == .batchReview || phase == .editing { changePhase(.source) }
                        else { changePhase(.editing) }
                    }.buttonStyle(.glass)
                }
                Button {
                    if phase == .editing { check() }
                    else { install() }
                } label: {
                    Label(phase == .editing ? "Prüfen" : phase == .batchReview ? "\(chosenSkills.count) installieren" : "Installieren",
                          systemImage: phase == .editing ? "checkmark.shield" : "arrow.down.circle")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                }
                .buttonStyle(.glassProminent)
                .disabled(phase == .batchReview && chosenSkills.isEmpty)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .background(.regularMaterial)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: phase)
    }

    private var resultScreen: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                if phase == .installing {
                    ProgressView().tint(.white).controlSize(.large)
                    Text("Skill wird installiert …").font(.title2.bold())
                } else {
                    InstallResultSymbol(success: phase == .success)
                    Text(phase == .success ? (batchMode ? "\(installedCount) Skills installiert" : "Skill installiert") : "Nicht erfolgreich")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                    if phase == .success {
                        Text(batchMode ? "Deine ausgewählten Skills sind jetzt verfügbar." : "„\(candidate?.title ?? "Skill")“ ist jetzt in deiner Werkzeugkiste verfügbar.")
                            .foregroundStyle(.white.opacity(0.65))
                            .multilineTextAlignment(.center)
                    } else {
                        ScrollView {
                            Text(failure).foregroundStyle(.white.opacity(0.75))
                                .multilineTextAlignment(.center)
                                .textSelection(.enabled)
                        }
                        .frame(maxHeight: 180)
                    }
                }
                Spacer()
                if phase == .success {
                    Button { dismiss() } label: {
                        Text("Fertig").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.glassProminent)
                } else if phase == .failure {
                    Button {
                        changePhase(failedDuringInstall ? (batchMode ? .batchReview : .review) : .editing)
                    } label: {
                        Text(failedDuringInstall ? "Zurück zur Vorschau" : "Zurück zur Bearbeitung")
                            .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.glassProminent)
                    Button("Abbrechen") { dismiss() }.buttonStyle(.glass)
                }
            }
            .foregroundStyle(.white)
            .padding(32)
            .frame(maxWidth: 520)
        }
        .environment(\.colorScheme, .dark)
    }

    private func changePhase(_ next: InstallPhase) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.85)) { phase = next }
    }

    private func check() {
        do {
            let skill: SkillSpec
            if moduleEditing { skill = try moduleDraft.spec() }
            else if visual { skill = try draft.spec() }
            else { skill = try SkillSpec.parse(Data(json.utf8)) }
            if let originalID = request.originalID, originalID != skill.id {
                throw KitError.message("Beim Bearbeiten muss die Skill-ID unverändert bleiben.")
            }
            candidate = skill
            failedDuringInstall = false
            changePhase(.review)
        } catch {
            fail(error, duringInstall: false)
        }
    }

    @MainActor private func install() {
        guard batchMode ? !chosenSkills.isEmpty : candidate != nil else { return }
        failedDuringInstall = true
        changePhase(.installing)
        Task { @MainActor in
            // Yield once so the dark installation state can render before saving.
            await Task.yield()
            do {
                if batchMode {
                    let chosen = chosenSkills
                    stored = try SkillStorage.installBatch(chosen, in: stored)
                    installedCount = chosen.count
                } else if let candidate {
                    stored = try SkillStorage.install(candidate, in: stored, editing: request.originalID)
                } else { throw KitError.message("Keine geprüfte Definition.") }
                changePhase(.success)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch {
                fail(error, duringInstall: true)
            }
        }
    }

    private func fail(_ error: Error, duringInstall: Bool) {
        failedDuringInstall = duringInstall
        let ns = error as NSError
        if let decoding = error as? DecodingError {
            failure = "JSON konnte nicht gelesen werden: \(String(describing: decoding))"
        } else {
            failure = ns.localizedDescription
        }
        changePhase(.failure)
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

private struct InstallResultSymbol: View {
    let success: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        Image(systemName: success ? "checkmark.circle.fill" : "xmark.circle.fill")
            .font(.system(size: 96, weight: .medium))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(success ? Color.green : Color.red)
            .scaleEffect(reduceMotion || appeared ? 1 : 0.45)
            .opacity(appeared || reduceMotion ? 1 : 0.1)
            .symbolEffect(.bounce, value: reduceMotion ? false : appeared)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.62)) {
                    appeared = true
                }
            }
    }
}

private struct SkillInstallReview: View {
    let skill: SkillSpec
    let replacing: Bool
    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    Image(systemName: skill.symbol)
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(.indigo)
                        .frame(width: 62, height: 62)
                        .background(Color.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 19))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(skill.title).font(.title2.bold())
                        Text(skill.summary).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            if let module = skill.module {
                Section("Natives Modul") {
                    LabeledContent("Funktion", value: module.kind.title)
                    if let setting = module.kind.info.setting {
                        LabeledContent(setting, value: String(module.value))
                    }
                    Label(module.kind.disclosure, systemImage: module.kind.info.icon)
                        .foregroundStyle(.secondary)
                }
            } else {
                Section("Eingaben") {
                    ForEach(skill.fields) { field in
                        LabeledContent(field.label, value: field.type)
                    }
                }
                Section("Ausgabe") {
                    Text(skill.output).font(.system(.footnote, design: .monospaced))
                    if let filename = skill.filename { LabeledContent("Datei", value: filename) }
                    if let steps = skill.steps { LabeledContent("Verarbeitungsschritte", value: String(steps.count)) }
                }
            }
            if replacing {
                Section {
                    Label("Ein bereits installierter Skill mit derselben ID wird aktualisiert.", systemImage: "arrow.trianglehead.clockwise")
                        .foregroundStyle(.orange)
                }
            }
        }
    }
}

private struct ModuleSkillDraft {
    let id = "module_" + UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    var kind: SkillModule.Kind = .speedTest
    var title = ""
    var summary = ""
    var profile: SpeedProfile = .quick
    var upload = true
    var lapLimit = 30
    var parameter = 0

    func spec() throws -> SkillSpec {
        let module = kind == .speedTest
            ? SkillModule(kind: kind, profile: profile, upload: upload)
            : kind == .stopwatch ? SkillModule(kind: kind, lapLimit: lapLimit)
            : SkillModule(kind: kind, parameter: kind.info.setting == nil ? nil : parameter)
        let defaultSummary = kind.disclosure
        let result = SkillSpec(version: 2, id: id,
                               title: title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? kind.title : title,
                               summary: summary.isEmpty ? defaultSummary : summary,
                               icon: kind.info.icon,
                               fields: [], steps: nil, output: "", filename: nil, module: module)
        return try SkillSpec.parse(JSONEncoder().encode(result))
    }
}

private struct ModuleSkillEditor: View {
    @Binding var draft: ModuleSkillDraft
    var body: some View {
        Form {
            Section("Modultyp") {
                Picker("Funktion", selection: Binding(
                    get: { draft.kind },
                    set: { kind in
                        if kind != draft.kind {
                            draft.kind = kind
                            draft.parameter = kind.info.initial
                        }
                    }
                )) {
                    ForEach(SkillModule.Kind.allCases, id: \.self) { kind in
                        Label(kind.title, systemImage: kind.info.icon).tag(kind)
                    }
                }
                .pickerStyle(.navigationLink)
                Text(draft.kind.disclosure).font(.subheadline).foregroundStyle(.secondary)
            }
            Section("Darstellung") {
                TextField(draft.kind.title, text: $draft.title)
                    .accessibilityLabel("Name des Skills")
                TextField("Optionale Beschreibung", text: $draft.summary, axis: .vertical)
            }
            Section("Konfiguration") {
                if draft.kind == .speedTest {
                    Picker("Voreinstellung", selection: $draft.profile) {
                        ForEach(SpeedProfile.allCases) { Text($0.title).tag($0) }
                    }
                    Toggle("Upload standardmäßig aktiviert", isOn: $draft.upload)
                    Text(draft.profile.dataLabel(upload: draft.upload)).foregroundStyle(.secondary)
                } else if draft.kind == .stopwatch {
                    Stepper("Bis zu \(draft.lapLimit) Runden", value: $draft.lapLimit, in: 1...100)
                } else if let setting = draft.kind.info.setting {
                    Stepper("\(setting) · \(draft.parameter)", value: $draft.parameter, in: 1...draft.kind.info.maximum)
                } else {
                    Text("Weitere Optionen findest du im geöffneten Modul.").foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct VisualSkillDraft {
    struct FieldDraft: Identifiable {
        let id = UUID()
        var label = "Eingabe"
        var type = "text"
        var initial = ""
        var options = "Option A, Option B"
        var key = "feld1"
    }
    let id = "skill_" + UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    var name = ""
    var summary = ""
    var symbol = "sparkles"
    var fields = [FieldDraft()]
    var nextField = 2
    var output = ""
    var filename = "Ergebnis.txt"

    func spec() throws -> SkillSpec {
        let inputs = fields.map { field in
            let choices = field.type == "choice" ? field.options.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } : nil
            return SkillField(id: field.key, label: field.label, type: field.type,
                              initial: field.type == "choice" ? choices?.first : field.type == "toggle" ? "false" : field.initial,
                              choices: choices)
        }
        let spec = SkillSpec(version: 1, id: id, title: name, summary: summary, icon: symbol,
                             fields: inputs, steps: nil, output: output, filename: filename.isEmpty ? nil : filename)
        return try SkillSpec.parse(JSONEncoder().encode(spec))
    }
}

private struct VisualSkillEditor: View {
    @Binding var draft: VisualSkillDraft
    private let icons = ["sparkles", "doc.text", "calendar", "number", "list.bullet", "paintpalette",
                         "link", "clock", "textformat", "checklist", "tag", "person.2", "puzzlepiece.extension"]

    var body: some View {
        Form {
            Section("Grundlagen") {
                HStack {
                    Image(systemName: draft.symbol)
                        .font(.largeTitle).symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.indigo).frame(width: 64, height: 64)
                        .background(Color.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 20))
                    TextField("Name des Skills", text: $draft.name).font(.title3.bold())
                }
                TextField("Beschreibung", text: $draft.summary, axis: .vertical)
                Picker("Symbol", selection: $draft.symbol) {
                    ForEach(icons, id: \.self) { Label($0, systemImage: $0).tag($0) }
                }
            }
            ForEach($draft.fields) { $field in
                fieldSection($field)
            }
            Section {
                Button("Eingabefeld hinzufügen", systemImage: "plus") {
                    draft.fields.append(VisualSkillDraft.FieldDraft(key: "feld\(draft.nextField)"))
                    draft.nextField += 1
                }
                .disabled(draft.fields.count >= 20)
            }
            Section("Ausgabe") {
                TextEditor(text: $draft.output)
                    .frame(minHeight: 120).font(.system(.body, design: .monospaced))
                    .accessibilityLabel("Ausgabevorlage")
                TextField("Dateiname mit Endung (optional)", text: $draft.filename)
                    .textInputAutocapitalization(.never)
                Text("Nutze „In Ausgabe einfügen“, um die Inhalte eines Feldes zu übernehmen.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func fieldSection(_ field: Binding<VisualSkillDraft.FieldDraft>) -> some View {
        let id = field.wrappedValue.id
        return Section {
            TextField("Beschriftung", text: field.label)
            Picker("Eingabetyp", selection: field.type) {
                Text("Text").tag("text")
                Text("Mehrzeiliger Text").tag("multiline")
                Text("Zahl").tag("number")
                Text("Schalter").tag("toggle")
                Text("Auswahl").tag("choice")
                Text("Datum").tag("date")
            }
            if field.wrappedValue.type == "choice" {
                TextField("Optionen, durch Kommas getrennt", text: field.options)
            } else if field.wrappedValue.type != "date" && field.wrappedValue.type != "toggle" {
                TextField("Startwert", text: field.initial)
            }
            Button("In Ausgabe einfügen", systemImage: "plus.circle") {
                draft.output += "{{\(field.wrappedValue.key)}}"
            }
            Button("Feld entfernen", role: .destructive) {
                draft.fields.removeAll { $0.id == id }
            }
            .disabled(draft.fields.count <= 1)
        } header: {
            Text(field.wrappedValue.label.isEmpty ? "Eingabefeld" : field.wrappedValue.label)
        }
    }
}
