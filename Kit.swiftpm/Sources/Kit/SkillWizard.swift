import SwiftUI
import Foundation
import UIKit

private enum InstallPhase: Equatable {
    case editing, review, installing, success, failure
    var showsResult: Bool { self == .installing || self == .success || self == .failure }
}

struct SkillInstallWizard: View {
    @Binding var stored: Data
    let request: SkillInstallRequest
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var json: String
    @State private var draft = VisualSkillDraft()
    @State private var phase: InstallPhase = .editing
    @State private var candidate: SkillSpec?
    @State private var failure = ""
    @State private var failedDuringInstall = false

    init(stored: Binding<Data>, request: SkillInstallRequest) {
        _stored = stored
        self.request = request
        _json = State(initialValue: request.json)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(request.originalID == nil ? "Skill erstellen" : "Skill bearbeiten")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(phase.showsResult ? .hidden : .visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Abbrechen") { dismiss() }
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !phase.showsResult { footer }
                }
        }
        .interactiveDismissDisabled(phase == .installing)
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .editing:
            if request.visual {
                VisualSkillEditor(draft: $draft)
            } else {
                jsonEditor
            }
        case .review:
            if let candidate {
                SkillInstallReview(skill: candidate, replacing: SkillStorage.decode(stored).contains { $0.id == candidate.id })
            }
        case .installing, .success, .failure:
            resultScreen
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
                if phase == .review {
                    Button("Zurück") { changePhase(.editing) }.buttonStyle(.glass)
                }
                Button {
                    if phase == .editing { check() }
                    else { install() }
                } label: {
                    Label(phase == .editing ? "Prüfen" : "Installieren",
                          systemImage: phase == .editing ? "checkmark.shield" : "arrow.down.circle")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                }
                .buttonStyle(.glassProminent)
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
                    Text(phase == .success ? "Skill installiert" : "Nicht erfolgreich")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                    if phase == .success {
                        Text("„\(candidate?.title ?? "Skill")“ ist jetzt in deiner Werkzeugkiste verfügbar.")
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
                ProgressView(value: phase == .success ? 1.0 : failedDuringInstall ? 2.0 / 3.0 : 1.0 / 3.0)
                    .tint(phase == .success ? .green : phase == .failure ? .red : .white)
                    .accessibilityLabel("Installationsfortschritt")
                if phase == .success {
                    Button("Fertig") { dismiss() }
                        .buttonStyle(.glassProminent)
                        .frame(maxWidth: .infinity)
                } else if phase == .failure {
                    Button(failedDuringInstall ? "Zurück zur Vorschau" : "Zurück zur Bearbeitung") {
                        changePhase(failedDuringInstall ? .review : .editing)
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
            let skill = try (request.visual ? draft.spec() : SkillSpec.parse(Data(json.utf8)))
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
        guard let candidate else { return }
        failedDuringInstall = true
        changePhase(.installing)
        Task { @MainActor in
            // Yield once so the dark installation state can render before saving.
            await Task.yield()
            do {
                let next = try SkillStorage.install(candidate, in: stored, editing: request.originalID)
                stored = next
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
            if replacing {
                Section {
                    Label("Ein bereits installierter Skill mit derselben ID wird aktualisiert.", systemImage: "arrow.trianglehead.clockwise")
                        .foregroundStyle(.orange)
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
