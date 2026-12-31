import SwiftUI
import UniformTypeIdentifiers
import Foundation
import CryptoKit

// A declarative, bounded format: no scripts, file access or network operations.
struct SkillField: Codable, Identifiable, Hashable {
    let id: String
    let label: String
    let type: String
    var initial: String?
    var choices: [String]?
}
struct SkillStep: Codable, Hashable {
    let id: String
    let op: String
    let args: [String]
}
struct SkillSpec: Codable, Identifiable, Hashable {
    let version: Int
    let id: String
    let title: String
    let summary: String
    let icon: String
    let fields: [SkillField]
    let steps: [SkillStep]?
    let output: String
    let filename: String?
    var module: SkillModule? = nil
    var symbol: String {
        if let module { return module.kind.info.icon }
        return ["doc.text","calendar","number","list.bullet","paintpalette","link","clock","textformat","sparkles","checklist","tag","person.2","speedometer","stopwatch","calculator","cart","house","airplane","book","graduationcap","hammer","camera","checkmark.circle","folder","list.clipboard","curlybraces","puzzlepiece.extension"].contains(icon) ? icon : "puzzlepiece.extension"
    }
    func validate() throws {
        func validID(_ value: String) -> Bool { value.range(of: #"^[a-zA-Z][a-zA-Z0-9_-]{0,47}$"#,options:.regularExpression) != nil }
        guard validID(id), !title.isEmpty, title.count <= 80, summary.count <= 300 else {
            throw KitError.message("Ungültige Skill-Metadaten.")
        }
        if version == 2 {
            guard let module, fields.isEmpty, steps?.isEmpty != false, output.isEmpty, filename == nil else {
                throw KitError.message("Format 2 benötigt ein Modul und keine Formularfelder, Schritte oder Datei-Ausgabe.")
            }
            try module.validate()
            return
        }
        guard version == 1, module == nil, !fields.isEmpty, fields.count <= 20, (steps?.count ?? 0) <= 30, output.count <= 12000 else { throw KitError.message("Skill-Format ungültig oder zu groß.") }
        var ids = Set<String>()
        for field in fields {
            guard validID(field.id), ids.insert(field.id).inserted, !field.label.isEmpty, field.label.count <= 100, ["text","multiline","number","toggle","choice","date"].contains(field.type), (field.initial?.count ?? 0) <= 4000 else { throw KitError.message("Ungültiges Eingabefeld: \(field.id)") }
            if field.type == "choice" {
                guard let choices = field.choices, !choices.isEmpty, choices.count <= 30, Set(choices).count == choices.count, choices.allSatisfy({ !$0.isEmpty && $0.count <= 80 }), field.initial == nil || choices.contains(field.initial ?? "") else { throw KitError.message("Auswahlfeld benötigt gültige Optionen.") }
            }
        }
        for step in steps ?? [] {
            guard validID(step.id), !ids.contains(step.id), ["add","subtract","multiply","divide","round","upper","lower","trim","replace","join","urlEncode","jsonEscape","csvEscape","icalEscape","min","max","floor","ceil","remainder","absolute","length","wordCount","lineCount","sortLines","uniqueLines","nonemptyLines","normalizeSpace","slug","urlDecode","base64Encode","base64Decode","sha256","jsonPretty","jsonCompact"].contains(step.op), step.args.count <= 12, step.args.allSatisfy({ $0.count <= 1000 }) else { throw KitError.message("Ungültiger Verarbeitungsschritt: \(step.id)") }
            let arity: [String:Int] = ["add":2,"subtract":2,"multiply":2,"divide":2,"round":2,"upper":1,"lower":1,"trim":1,"replace":3,"urlEncode":1,"jsonEscape":1,"csvEscape":1,"icalEscape":1,"min":2,"max":2,"floor":1,"ceil":1,"remainder":2,"absolute":1,"length":1,"wordCount":1,"lineCount":1,"sortLines":1,"uniqueLines":1,"nonemptyLines":1,"normalizeSpace":1,"slug":1,"urlDecode":1,"base64Encode":1,"base64Decode":1,"sha256":1,"jsonPretty":1,"jsonCompact":1]
            if let required = arity[step.op], step.args.count != required { throw KitError.message("Falsche Anzahl an Argumenten: \(step.op)") }
            if step.op == "join" && step.args.count < 2 { throw KitError.message("join benötigt Trennzeichen und mindestens einen Wert.") }
            for arg in step.args { try validateTemplate(arg, known: ids) }
            ids.insert(step.id)
        }
        try validateTemplate(output, known: ids)
        if let filename {
            guard filename.count <= 100, !filename.contains("/"), !filename.contains("\\"), ["txt","csv","json","ics","vcf","md","xml"].contains((filename as NSString).pathExtension.lowercased()) else { throw KitError.message("Nicht unterstützter Exportdateiname.") }
        }
    }
    func validateTemplate(_ text: String, known: Set<String>) throws {
        let regex = try NSRegularExpression(pattern: #"\{\{([a-zA-Z][a-zA-Z0-9_-]*)\}\}"#)
        let ns = text as NSString
        for match in regex.matches(in:text,range:NSRange(location:0,length:ns.length)) {
            let key = ns.substring(with:match.range(at:1))
            guard known.contains(key) else { throw KitError.message("Unbekannter Platzhalter: \(key)") }
        }
    }
    func render(_ values: [String:String]) throws -> String {
        guard version == 1 else { throw KitError.message("Native Module werden über ihre eigene Oberfläche ausgeführt.") }
        var context = values
        func expand(_ value:String) throws -> String {
            let regex = try! NSRegularExpression(pattern: #"\{\{([a-zA-Z][a-zA-Z0-9_-]*)\}\}"#)
            let ns = value as NSString
            var result = value
            for match in regex.matches(in:value,range:NSRange(location:0,length:ns.length)).reversed() {
                if let range = Range(match.range,in:result) {
                    let replacement = context[ns.substring(with:match.range(at:1))] ?? ""
                    guard result.utf8.count + replacement.utf8.count <= 262144 else { throw KitError.message("Platzhalter-Ausgabe zu groß.") }
                    result.replaceSubrange(range,with:replacement)
                }
            }
            return result
        }
        for step in steps ?? [] {
            let a = try step.args.map { try expand($0) }
            func numbers(_ count: Int) throws -> [Double] {
                guard a.count == count else { throw KitError.message("Falsche Anzahl an Argumenten: \(step.op)") }
                return try a.map { guard let n = Double($0.replacingOccurrences(of:",",with:".")),n.isFinite else { throw KitError.message("Zahl erwartet: \($0)") }; return n }
            }
            let value: String
            func lines(_ text: String) -> [String] {
                text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: .newlines)
            }
            switch step.op {
            case "add","subtract","multiply","divide":
                let n = try numbers(2)
                if step.op == "divide" && n[1] == 0 { throw KitError.message("Division durch null.") }
                let result = step.op == "add" ? n[0]+n[1] : step.op == "subtract" ? n[0]-n[1] : step.op == "multiply" ? n[0]*n[1] : n[0]/n[1]
                guard result.isFinite else { throw KitError.message("Zahl außerhalb des Bereichs.") }
                value = String(result)
            case "min", "max", "remainder":
                let n = try numbers(2)
                if step.op == "remainder" && n[1] == 0 { throw KitError.message("Division durch null.") }
                let result = step.op == "min" ? min(n[0], n[1]) : step.op == "max" ? max(n[0], n[1]) : n[0].truncatingRemainder(dividingBy: n[1])
                value = String(result)
            case "floor", "ceil", "absolute":
                let n = try numbers(1)[0]
                value = String(step.op == "floor" ? floor(n) : step.op == "ceil" ? ceil(n) : abs(n))
            case "length": value = String(a[0].count)
            case "wordCount": value = String(a[0].split(whereSeparator: \.isWhitespace).count)
            case "lineCount": value = String(a[0].isEmpty ? 0 : lines(a[0]).count)
            case "sortLines": value = lines(a[0]).sorted().joined(separator: "\n")
            case "uniqueLines":
                var seen = Set<String>()
                value = lines(a[0]).filter { seen.insert($0).inserted }.joined(separator: "\n")
            case "nonemptyLines": value = lines(a[0]).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: "\n")
            case "normalizeSpace": value = a[0].split(whereSeparator: \.isWhitespace).joined(separator: " ")
            case "slug":
                let normalized = a[0].folding(options: [.diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX")).lowercased()
                value = normalized.replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
            case "urlDecode":
                guard let decoded = a[0].removingPercentEncoding else { throw KitError.message("Ungültige URL-Kodierung.") }
                value = decoded
            case "base64Encode": value = Data(a[0].utf8).base64EncodedString()
            case "base64Decode":
                guard let decoded = Data(base64Encoded: a[0]), let string = String(data: decoded, encoding: .utf8) else { throw KitError.message("Ungültiger Base64-UTF-8-Text.") }
                value = string
            case "sha256": value = SHA256.hash(data: Data(a[0].utf8)).map { String(format: "%02x", $0) }.joined()
            case "jsonPretty", "jsonCompact":
                let object = try JSONSerialization.jsonObject(with: Data(a[0].utf8), options: [.fragmentsAllowed])
                let options: JSONSerialization.WritingOptions = step.op == "jsonPretty" ? [.prettyPrinted, .sortedKeys, .fragmentsAllowed] : [.sortedKeys, .fragmentsAllowed]
                value = String(decoding: try JSONSerialization.data(withJSONObject: object, options: options), as: UTF8.self)
            case "round":
                let n = try numbers(2)
                guard n[1] >= 0, n[1] <= 10, n[1].rounded() == n[1] else { throw KitError.message("Rundung: 0 bis 10 Nachkommastellen.") }
                value = String(format:"%.*f",Int(n[1]),n[0])
            case "upper": value = (a.first ?? "").uppercased()
            case "lower": value = (a.first ?? "").lowercased()
            case "trim": value = (a.first ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
            case "replace":
                guard a.count == 3,!a[1].isEmpty else { throw KitError.message("replace benötigt Text, Suchbegriff, Ersatz.") }
                let matches = a[0].components(separatedBy:a[1]).count - 1
                guard a[0].utf8.count + matches*a[2].utf8.count <= 65536 else { throw KitError.message("Ersetzung zu groß.") }
                value = a[0].replacingOccurrences(of:a[1],with:a[2])
            case "join": value = a.dropFirst().joined(separator:a.first ?? "")
            case "urlEncode": value = (a.first ?? "").addingPercentEncoding(withAllowedCharacters:CharacterSet(charactersIn:"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")) ?? ""
            case "jsonEscape": value = String(decoding:try JSONEncoder().encode(a.first ?? ""),as:UTF8.self)
            case "csvEscape": value = "\"" + (a.first ?? "").replacingOccurrences(of:"\"",with:"\"\"") + "\""
            case "icalEscape": value = escapeCalendar(a.first ?? "")
            default: throw KitError.message("Unbekannte Aktion.")
            }
            guard value.utf8.count <= 65536 else { throw KitError.message("Zwischenergebnis zu groß.") }
            context[step.id] = value
        }
        let result = try expand(output)
        guard result.utf8.count <= 262144 else { throw KitError.message("Ergebnis zu groß.") }
        return result
    }
    static func parse(_ data:Data) throws -> SkillSpec {
        guard data.count <= 65536 else { throw KitError.message("Skill-Datei darf maximal 64 KB groß sein.") }
        let spec = try JSONDecoder().decode(SkillSpec.self,from:data)
        try spec.validate(); return spec
    }
}

// One shared data format; existing installations remain intact.
enum SkillStorage {
    static func checked(_ data: Data) throws -> [SkillSpec] {
        if data.isEmpty { return [] }
        return try JSONDecoder().decode([SkillSpec].self, from: data)
    }
    static func decode(_ data: Data) -> [SkillSpec] { (try? checked(data)) ?? [] }
    static func install(_ skill: SkillSpec, in data: Data, editing originalID: String?) throws -> Data {
        try skill.validate()
        if let originalID, originalID != skill.id {
            throw KitError.message("Beim Bearbeiten muss die Skill-ID unverändert bleiben.")
        }
        var skills = try checked(data)
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            skills[index] = skill
        } else {
            guard skills.count < 250 else { throw KitError.message("Maximal 250 installierte Skills.") }
            skills.append(skill)
        }
        let encoded = try JSONEncoder().encode(skills)
        _ = try checked(encoded)
        return encoded
    }
    static func installBatch(_ incoming: [SkillSpec], in data: Data) throws -> Data {
        guard !incoming.isEmpty, incoming.count <= 30, Set(incoming.map(\.id)).count == incoming.count else {
            throw KitError.message("Keine eindeutige Skill-Auswahl.")
        }
        var next = data
        for skill in incoming { next = try install(skill, in: next, editing: nil) }
        return next
    }
    static func removing(_ id: String, from data: Data) throws -> Data {
        try JSONEncoder().encode(checked(data).filter { $0.id != id })
    }
}

struct SkillInstallRequest: Identifiable {
    let id = UUID()
    var json = ""
    var visual = false
    var originalID: String? = nil
    enum Editor { case module, githubFile, githubFolder, local }
    var editor: Editor? = nil
    var chooseSource = false
    var catalogBatch: [SkillSpec]? = nil
}

struct SkillsTool: View {
    @Binding var stored: Data
    @AppStorage("kit.hiddenTemplates.v1") private var hiddenTemplates = ""
    @AppStorage("kit.skillFolders.v1") private var folderData = Data()
    @State private var wizard: SkillInstallRequest?
    @State private var error = ""
    @State private var templateFile: ExportItem?
    @State private var deletion: SkillSpec?
    private var skills: [SkillSpec] { SkillStorage.decode(stored) }
    private var hidden: Set<String> { Set(hiddenTemplates.split(separator: "|").map(String.init)) }
    private var templates: [SkillTemplates.Template] { SkillTemplates.all.filter { !hidden.contains($0.name) } }

    var body: some View {
        List {
            addSection
            Section {
                NavigationLink { SkillCatalogView(stored: $stored) } label: {
                    Label { VStack(alignment: .leading, spacing: 4) { Text("Skill-Katalog").font(.headline); Text("100 weitere lokale Werkzeuge").font(.subheadline).foregroundStyle(.secondary) } } icon: { Image(systemName: "square.grid.3x3.fill") }
                }
                NavigationLink { SkillFoldersView(stored: $stored) } label: { Label("Skill-Ordner", systemImage: "folder") }
                NavigationLink { KitWikiView() } label: { Label("Wie erstelle ich Skills?", systemImage: "book.closed") }
            }
            installedSection
            templatesSection
            ExportPanel(item: templateFile)
        }
        .navigationTitle("Skills verwalten")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $wizard) { request in
            SkillInstallWizard(stored: $stored, request: request)
        }
        .alert("Skill entfernen?", isPresented: Binding(get: { deletion != nil }, set: { if !$0 { deletion = nil } }), presenting: deletion) { skill in
            Button("Entfernen", role: .destructive) { remove(skill) }
            Button("Abbrechen", role: .cancel) { deletion = nil }
        } message: { skill in
            Text("„\(skill.title)“ wird von diesem Gerät entfernt. Bereits exportierte Dateien bleiben erhalten.")
        }
    }

    private var installedSection: some View {
        Section("Installiert") {
            if skills.isEmpty {
                ContentUnavailableView("Keine eigenen Skills", systemImage: "puzzlepiece.extension",
                                       description: Text("Installierte Skills erscheinen direkt in deiner Werkzeugübersicht."))
            }
            ForEach(skills) { skill in
                HStack(spacing: 12) {
                    Image(systemName: skill.symbol)
                        .font(.title2).foregroundStyle(.indigo).frame(width: 36)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(skill.title)
                        Text(skill.summary).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Menu {
                        Button("Bearbeiten", systemImage: "square.and.pencil") { edit(skill) }
                        FolderMoveMenu(skillID: skill.id, folderData: $folderData)
                        Button("Entfernen", systemImage: "trash", role: .destructive) { deletion = skill }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Aktionen für \(skill.title)")
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) { deletion = skill } label: { Label("Entfernen", systemImage: "trash") }
                    Button { edit(skill) } label: { Label("Bearbeiten", systemImage: "square.and.pencil") }.tint(.indigo)
                }
            }
        }
    }

    private var addSection: some View {
        Section {
            Button {
                wizard = SkillInstallRequest(chooseSource: true)
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "plus.circle.fill").font(.title)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Skill hinzufügen").font(.headline)
                        Text("Erstellen oder importieren").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                }
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
            ErrorRow(message: error)
        }
    }

    private var templatesSection: some View {
        Section("Vorlagen") {
            if templates.isEmpty { Text("Keine sichtbaren Vorlagen").foregroundStyle(.secondary) }
            ForEach(templates, id: \.name) { template in
                HStack {
                    Button { wizard = SkillInstallRequest(json: template.json) } label: {
                        Label(template.name, systemImage: template.icon)
                    }
                    .buttonStyle(.borderless)
                    Spacer()
                    Menu {
                        Button("Bearbeiten und installieren", systemImage: "square.and.pencil") {
                            wizard = SkillInstallRequest(json: template.json)
                        }
                        Button("JSON-Vorlage exportieren", systemImage: "square.and.arrow.up") {
                            do { templateFile = try ExportItem(Data(template.json.utf8), name: template.name + ".json") }
                            catch { self.error = error.localizedDescription }
                        }
                        Button("Vorlage ausblenden", systemImage: "eye.slash", role: .destructive) {
                            hiddenTemplates = hidden.union([template.name]).sorted().joined(separator: "|")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle").font(.title3)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Aktionen für Vorlage \(template.name)")
                }
            }
            if !hidden.isEmpty {
                Button("Ausgeblendete Vorlagen wiederherstellen") { hiddenTemplates = "" }
            }
        }
    }

    private func edit(_ skill: SkillSpec) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let json = String(decoding: try encoder.encode(skill), as: UTF8.self)
            wizard = SkillInstallRequest(json: json, originalID: skill.id)
        } catch { self.error = error.localizedDescription }
    }

    private func remove(_ skill: SkillSpec) {
        do { stored = try SkillStorage.removing(skill.id, from: stored); error = "" }
        catch { self.error = error.localizedDescription }
        deletion = nil
    }


}

final class NoSkillRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void) { completionHandler(nil) }
}

struct SkillRunner: View {
    let skill: SkillSpec
    @State private var values:[String:String] = [:]
    @State private var dates:[String:Date] = [:]
    @State private var output = ""
    @State private var error = ""
    @State private var item:ExportItem?
    func binding(_ field:SkillField) -> Binding<String> {
        Binding(get:{values[field.id] ?? field.initial ?? (field.type == "choice" ? field.choices?.first ?? "" : "")},set:{values[field.id] = String($0.prefix(4000)); output = ""; item = nil})
    }
    var body: some View {
        Form {
            Section { Label(skill.summary,systemImage:skill.symbol).foregroundStyle(.secondary) }
            Section("Eingaben") {
                ForEach(skill.fields) { field in
                    switch field.type {
                    case "toggle": Toggle(field.label,isOn:Binding(get:{binding(field).wrappedValue == "true"},set:{binding(field).wrappedValue = $0 ? "true" : "false"}))
                    case "choice": Picker(field.label,selection:binding(field)) { ForEach(field.choices ?? [],id:\.self) { Text($0) } }
                    case "date": DatePicker(field.label,selection:Binding(get:{dates[field.id] ?? Date()},set:{dates[field.id] = $0; output = ""; item = nil}),displayedComponents:.date)
                    case "multiline": TextField(field.label,text:binding(field),axis:.vertical).lineLimit(3...8)
                    case "number": TextField(field.label,text:binding(field)).keyboardType(.numbersAndPunctuation)
                    default: TextField(field.label,text:binding(field))
                    }
                }
            }
            Section {
                RunButton(title:"Ausführen",symbol:skill.symbol) {
                    do {
                        var input:[String:String] = [:]
                        for field in skill.fields {
                            if field.type == "date" { input[field.id] = dateString(dates[field.id] ?? Date(),format:"yyyy-MM-dd") }
                            else { input[field.id] = binding(field).wrappedValue.isEmpty && field.type == "toggle" ? "false" : binding(field).wrappedValue }
                        }
                        output = try skill.render(input); item = nil; error = ""
                        if let filename = skill.filename { item = try ExportItem(Data(output.utf8),name:filename) }
                    } catch { self.error = error.localizedDescription; output = ""; item = nil }
                }
                ErrorRow(message:error)
            }
            if !output.isEmpty { Section("Ergebnis") { CopyResult(value:output) } }
            ExportPanel(item:item)
        }.navigationTitle(skill.title).navigationBarTitleDisplayMode(.inline)
    }
}

enum SkillTemplates {
    static let note = #"""
    {
      "version": 1, "id": "note", "title": "Notizexport",
      "summary": "Eine formatierte Notiz als Markdown speichern.",
      "icon": "doc.text",
      "fields": [
        {"id":"title","label":"Titel","type":"text","initial":"Meine Notiz"},
        {"id":"body","label":"Inhalt","type":"multiline"}
      ],
      "output": "# {{title}}\n\n{{body}}\n",
      "filename": "Notiz.md"
    }
    """#
    static let total = #"""
    {
      "version":1,"id":"total","title":"Preisrechner",
      "summary":"Menge und Einzelpreis berechnen.","icon":"number",
      "fields":[{"id":"amount","label":"Menge","type":"number","initial":"1"},
      {"id":"price","label":"Einzelpreis","type":"number","initial":"9.99"}],
      "steps":[{"id":"gross","op":"multiply","args":["{{amount}}","{{price}}"]},
      {"id":"total","op":"round","args":["{{gross}}","2"]}],
      "output":"Gesamtpreis: {{total}} €","filename":"Preis.txt"
    }
    """#
    static let csv = #"""
    {
      "version":1,"id":"csv_contact","title":"CSV-Kontakt",
      "summary":"Kontaktzeile für Tabellen exportieren.","icon":"list.bullet",
      "fields":[{"id":"name","label":"Name","type":"text"},
      {"id":"email","label":"E-Mail","type":"text"}],
      "steps":[{"id":"n","op":"csvEscape","args":["{{name}}"]},
      {"id":"e","op":"csvEscape","args":["{{email}}"]}],
      "output":"Name,E-Mail\r\n{{n}},{{e}}\r\n","filename":"Kontakt.csv"
    }
    """#
    static let checklist = #"""
    {
      "version": 1,
      "id": "checklist",
      "title": "Checkliste",
      "summary": "Erstellt eine kurze Markdown-Checkliste.",
      "icon": "checklist",
      "fields": [
        {
          "id": "title",
          "label": "Titel",
          "type": "text",
          "initial": "Meine Checkliste"
        },
        {
          "id": "one",
          "label": "Aufgabe 1",
          "type": "text"
        },
        {
          "id": "two",
          "label": "Aufgabe 2",
          "type": "text"
        },
        {
          "id": "three",
          "label": "Aufgabe 3",
          "type": "text"
        }
      ],
      "output": "# {{title}}\n\n- [ ] {{one}}\n- [ ] {{two}}\n- [ ] {{three}}\n",
      "filename": "Checkliste.md"
    }
    """#
    static let discount = #"""
    {
      "version": 1,
      "id": "discount",
      "title": "Rabattrechner",
      "summary": "Rabatt und verbleibenden Preis berechnen.",
      "icon": "tag",
      "fields": [
        {
          "id": "price",
          "label": "Ursprünglicher Preis (€)",
          "type": "number",
          "initial": "60"
        },
        {
          "id": "percentage",
          "label": "Rabatt (%)",
          "type": "number",
          "initial": "20"
        }
      ],
      "steps": [
        {
          "id": "rate",
          "op": "divide",
          "args": [
            "{{percentage}}",
            "100"
          ]
        },
        {
          "id": "savings",
          "op": "multiply",
          "args": [
            "{{price}}",
            "{{rate}}"
          ]
        },
        {
          "id": "remaining",
          "op": "subtract",
          "args": [
            "{{price}}",
            "{{savings}}"
          ]
        },
        {
          "id": "saved",
          "op": "round",
          "args": [
            "{{savings}}",
            "2"
          ]
        },
        {
          "id": "total",
          "op": "round",
          "args": [
            "{{remaining}}",
            "2"
          ]
        }
      ],
      "output": "Du sparst: {{saved}} €\nNeuer Preis: {{total}} €",
      "filename": "Rabatt.txt"
    }
    """#
    static let split_bill = #"""
    {
      "version": 1,
      "id": "split_bill",
      "title": "Rechnung teilen",
      "summary": "Rechnung inklusive Trinkgeld pro Person aufteilen.",
      "icon": "person.2",
      "fields": [
        {
          "id": "bill",
          "label": "Rechnungsbetrag (€)",
          "type": "number",
          "initial": "80"
        },
        {
          "id": "tip",
          "label": "Trinkgeld (%)",
          "type": "number",
          "initial": "10"
        },
        {
          "id": "people",
          "label": "Personen",
          "type": "number",
          "initial": "4"
        }
      ],
      "steps": [
        {
          "id": "rate",
          "op": "divide",
          "args": [
            "{{tip}}",
            "100"
          ]
        },
        {
          "id": "extra",
          "op": "multiply",
          "args": [
            "{{bill}}",
            "{{rate}}"
          ]
        },
        {
          "id": "total",
          "op": "add",
          "args": [
            "{{bill}}",
            "{{extra}}"
          ]
        },
        {
          "id": "person",
          "op": "divide",
          "args": [
            "{{total}}",
            "{{people}}"
          ]
        },
        {
          "id": "result",
          "op": "round",
          "args": [
            "{{person}}",
            "2"
          ]
        }
      ],
      "output": "Ungefähr {{result}} € pro Person (auf Cent gerundet).",
      "filename": "Rechnung.txt"
    }
    """#
    static let speedtest = #"""
    {
      "version": 2,
      "id": "speedtest",
      "title": "Internet-Speedtest",
      "summary": "Download, Upload und HTTP-Latenz messen.",
      "icon": "speedometer",
      "fields": [],
      "output": "",
      "module": {
        "kind": "speedTest",
        "profile": "quick",
        "upload": true
      }
    }
    """#
    static let stopwatch = #"""
    {
      "version": 2,
      "id": "stopwatch",
      "title": "Stoppuhr",
      "summary": "Zeit und Runden lokal messen.",
      "icon": "stopwatch",
      "fields": [],
      "output": "",
      "module": {
        "kind": "stopwatch",
        "lapLimit": 30
      }
    }
    """#
    struct Template { let name:String; let icon:String; let json:String }
    static let all = [Template(name:"Notizexport",icon:"doc.text",json:note),Template(name:"Preisrechner",icon:"number",json:total),Template(name:"CSV-Kontakt",icon:"list.bullet",json:csv), Template(name:"Checkliste",icon:"checklist",json:checklist), Template(name:"Rabattrechner",icon:"tag",json:discount), Template(name:"Rechnung teilen",icon:"person.2",json:split_bill), Template(name:"Internet-Speedtest",icon:"speedometer",json:speedtest), Template(name:"Stoppuhr",icon:"stopwatch",json:stopwatch)]
}

