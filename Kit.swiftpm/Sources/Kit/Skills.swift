import SwiftUI
import UniformTypeIdentifiers
import Foundation

// A declarative, bounded format: no scripts, file access or network operations.
struct SkillField: Codable, Identifiable {
    let id: String
    let label: String
    let type: String
    var initial: String?
    var choices: [String]?
}
struct SkillStep: Codable {
    let id: String
    let op: String
    let args: [String]
}
struct SkillSpec: Codable, Identifiable {
    let version: Int
    let id: String
    let title: String
    let summary: String
    let icon: String
    let fields: [SkillField]
    let steps: [SkillStep]?
    let output: String
    let filename: String?
    var symbol: String {
        ["doc.text","calendar","number","list.bullet","paintpalette","link","clock","textformat","sparkles","checklist","puzzlepiece.extension"].contains(icon) ? icon : "puzzlepiece.extension"
    }
    func validate() throws {
        func validID(_ value: String) -> Bool { value.range(of: #"^[a-zA-Z][a-zA-Z0-9_-]{0,47}$"#,options:.regularExpression) != nil }
        guard version == 1, validID(id), !title.isEmpty, title.count <= 80, summary.count <= 300, !fields.isEmpty, fields.count <= 20, (steps?.count ?? 0) <= 30, output.count <= 12000 else { throw KitError.message("Skill-Format ungültig oder zu groß.") }
        var ids = Set<String>()
        for field in fields {
            guard validID(field.id), ids.insert(field.id).inserted, !field.label.isEmpty, field.label.count <= 100, ["text","multiline","number","toggle","choice","date"].contains(field.type), (field.initial?.count ?? 0) <= 4000 else { throw KitError.message("Ungültiges Eingabefeld: \(field.id)") }
            if field.type == "choice" {
                guard let choices = field.choices, !choices.isEmpty, choices.count <= 30, Set(choices).count == choices.count, choices.allSatisfy({ !$0.isEmpty && $0.count <= 80 }), field.initial == nil || choices.contains(field.initial ?? "") else { throw KitError.message("Auswahlfeld benötigt gültige Optionen.") }
            }
        }
        for step in steps ?? [] {
            guard validID(step.id), !ids.contains(step.id), ["add","subtract","multiply","divide","round","upper","lower","trim","replace","join","urlEncode","jsonEscape","csvEscape","icalEscape"].contains(step.op), step.args.count <= 12, step.args.allSatisfy({ $0.count <= 1000 }) else { throw KitError.message("Ungültiger Verarbeitungsschritt: \(step.id)") }
            let arity: [String:Int] = ["add":2,"subtract":2,"multiply":2,"divide":2,"round":2,"upper":1,"lower":1,"trim":1,"replace":3,"urlEncode":1,"jsonEscape":1,"csvEscape":1,"icalEscape":1]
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
            switch step.op {
            case "add","subtract","multiply","divide":
                let n = try numbers(2)
                if step.op == "divide" && n[1] == 0 { throw KitError.message("Division durch null.") }
                let result = step.op == "add" ? n[0]+n[1] : step.op == "subtract" ? n[0]-n[1] : step.op == "multiply" ? n[0]*n[1] : n[0]/n[1]
                guard result.isFinite else { throw KitError.message("Zahl außerhalb des Bereichs.") }
                value = String(result)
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

struct SkillsTool: View {
    @AppStorage("kit.skills.v1") private var stored = Data()
    @State private var url = ""
    @State private var editor = ""
    @State private var showEditor = false
    @State private var showBuilder = false
    @State private var pendingPreview: SkillSpec?
    @State private var importer = false
    @State private var preview: SkillSpec?
    @State private var error = ""
    @State private var loading = false
    @State private var templateFile: ExportItem?
    var skills: [SkillSpec] { (try? JSONDecoder().decode([SkillSpec].self,from:stored)) ?? [] }
    func save(_ list:[SkillSpec]) {
        do { guard list.count <= 100 else { throw KitError.message("Maximal 100 installierte Skills.") }; stored = try JSONEncoder().encode(list) } catch { self.error = error.localizedDescription }
    }
    var body: some View {
        List {
            Section {
                HStack(spacing:16) {
                    Image(systemName:"puzzlepiece.extension").font(.system(size:42,weight:.medium)).symbolRenderingMode(.hierarchical).foregroundStyle(.indigo).frame(width:68,height:68).background(.indigo.opacity(0.10),in:RoundedRectangle(cornerRadius:22))
                    VStack(alignment:.leading,spacing:4) { Text("Deine Werkzeugkiste wächst").font(.headline); Text("Installiere native Formulare aus JSON-Dateien. Keine ausführbaren Skripte.").font(.subheadline).foregroundStyle(.secondary) }
                }
            }
            Section {
                TextField("GitHub-Link zur JSON-Datei",text:$url).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                RunButton(title:"Link prüfen",symbol:"arrow.down.circle",disabled:url.isEmpty || loading) { Task { await fetch() } }
                if loading { ProgressView("Skill laden …") }
                Button("JSON-Datei importieren",systemImage:"folder") { importer = true }
                Button("Skill ohne Code erstellen",systemImage:"square.and.pencil") { showBuilder = true }
                Button("JSON-Editor",systemImage:"curlybraces") { editor = SkillTemplates.note; showEditor = true }
                ErrorRow(message:error)
            } header: { Text("Skill hinzufügen") } footer: { Text("Nur beim Link-Import wird GitHub kontaktiert. Installierte Skills arbeiten vollständig offline.") }
            Section("Vorlagen") {
                ForEach(SkillTemplates.all,id:\.name) { template in
                    Button { editor = template.json; showEditor = true } label: {
                        Label(template.name,systemImage:template.icon)
                    }
                    .contextMenu { Button("JSON-Vorlage exportieren",systemImage:"square.and.arrow.up") {
                        do { templateFile = try ExportItem(Data(template.json.utf8),name:template.name+".json") } catch { self.error = error.localizedDescription }
                    } }
                }
            }
            ExportPanel(item:templateFile)
            Section("Installiert") {
                if skills.isEmpty { Text("Noch keine eigenen Skills").foregroundStyle(.secondary) }
                ForEach(skills) { skill in
                    NavigationLink { SkillRunner(skill:skill) } label: {
                        HStack(spacing:12) {
                            Image(systemName:skill.symbol).font(.title2).foregroundStyle(.indigo).frame(width:36)
                            VStack(alignment:.leading) { Text(skill.title); Text(skill.summary).font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                    .contextMenu {
                        Button("JSON ansehen & ändern",systemImage:"square.and.pencil") {
                            let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted,.sortedKeys]
                            if let data = try? encoder.encode(skill) { editor = String(decoding:data,as:UTF8.self); showEditor = true }
                        }
                    }
                }
                .onDelete { indexes in var next = skills; next.remove(atOffsets:indexes); save(next) }
            }
        }
        .sheet(isPresented:$showBuilder,onDismiss:{ if let pendingPreview { preview = pendingPreview; self.pendingPreview = nil } }) {
            NativeSkillBuilder { spec in pendingPreview = spec; showBuilder = false }
        }
        .sheet(isPresented:$showEditor,onDismiss:{ if let pendingPreview { preview = pendingPreview; self.pendingPreview = nil } }) {
            NavigationStack {
                Form {
                    Section("JSON-Definition") { TextEditor(text:$editor).font(.system(.body,design:.monospaced)).frame(minHeight:340).autocorrectionDisabled().textInputAutocapitalization(.never) }
                    Section { Text("Felder definieren die Eingaben, Schritte verarbeiten sie und das Ausgabe-Template setzt alles zusammen.").font(.footnote).foregroundStyle(.secondary) }
                }
                .navigationTitle("Skill erstellen").toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Abbrechen") { showEditor = false } }
                    ToolbarItem(placement:.confirmationAction) { Button("Prüfen") { do { pendingPreview = try SkillSpec.parse(Data(editor.utf8)); error = ""; showEditor = false } catch { self.error = error.localizedDescription; showEditor = false } } }
                }
            }
        }
        .sheet(item:$preview) { skill in
            NavigationStack {
                Form {
                    Section { Label(skill.title,systemImage:skill.symbol).font(.title2.bold()); Text(skill.summary) }
                    Section("Eingaben") { ForEach(skill.fields) { field in LabeledContent(field.label,value:field.type) } }
                    Section("Ausgabe") { Text(skill.output).font(.system(.footnote,design:.monospaced)); if let filename = skill.filename { LabeledContent("Datei",value:filename) } }
                    if skills.contains(where:{$0.id == skill.id}) { Section { Text("Ein Skill mit derselben ID wird ersetzt.").foregroundStyle(.orange) } }
                }.navigationTitle("Installation prüfen").toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Abbrechen") { preview = nil } }
                    ToolbarItem(placement:.confirmationAction) { Button("Installieren") { save(skills.filter{$0.id != skill.id}+[skill]); preview = nil } }
                }
            }
        }
        .fileImporter(isPresented:$importer,allowedContentTypes:[.json]) { result in
            do { preview = try SkillSpec.parse(readLocal(try result.get(),max:65536)); error = "" } catch { self.error = error.localizedDescription }
        }
    }
    @MainActor func fetch() async {
        loading = true; error = ""
        defer { loading = false }
        do {
            guard let url = URL(string:url.trimmingCharacters(in:.whitespacesAndNewlines)),url.scheme == "https",url.user == nil,url.password == nil,url.port == nil else { throw KitError.message("Nur HTTPS-GitHub-Links sind erlaubt.") }
            let raw: URL
            if url.host == "raw.githubusercontent.com" { raw = url }
            else if url.host == "github.com" {
                let parts = url.pathComponents.filter{$0 != "/"}
                guard parts.count >= 5,parts[2] == "blob" else { throw KitError.message("Kopiere den Link zu einer einzelnen GitHub-Datei.") }
                var components = URLComponents(); components.scheme = "https"; components.host = "raw.githubusercontent.com"; components.path = "/" + ([parts[0],parts[1]]+Array(parts.dropFirst(3))).joined(separator:"/")
                guard let converted = components.url else { throw KitError.message("Ungültiger GitHub-Link.") }; raw = converted
            } else { throw KitError.message("Nur öffentliche GitHub-Dateien werden unterstützt.") }
            guard raw.pathExtension.lowercased() == "json" else { throw KitError.message("Der Link muss zu einer JSON-Datei führen.") }
            let config = URLSessionConfiguration.ephemeral
            config.httpShouldSetCookies = false; config.urlCache = nil; config.timeoutIntervalForRequest = 20
            let session = URLSession(configuration:config,delegate:NoSkillRedirect(),delegateQueue:nil)
            defer { session.finishTasksAndInvalidate() }
            let (bytes,response) = try await session.bytes(from:raw)
            guard let http = response as? HTTPURLResponse,http.statusCode == 200,response.url?.host == "raw.githubusercontent.com" else { throw KitError.message("GitHub-Datei nicht verfügbar. Verwende einen öffentlichen Raw-Link.") }
            var data = Data()
            for try await byte in bytes { guard data.count < 65536 else { throw KitError.message("Skill-Datei zu groß.") }; data.append(byte) }
            preview = try SkillSpec.parse(data)
        } catch { self.error = error.localizedDescription }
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
    struct Template { let name:String; let icon:String; let json:String }
    static let all = [Template(name:"Notizexport",icon:"doc.text",json:note),Template(name:"Preisrechner",icon:"number",json:total),Template(name:"CSV-Kontakt",icon:"list.bullet",json:csv)]
}

struct NativeSkillBuilder: View {
    struct FieldDraft: Identifiable {
        let id = UUID()
        var label = "Eingabe"
        var type = "text"
        var initial = ""
        var options = "Option A, Option B"
        var key = "feld1"
    }
    let complete: (SkillSpec) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var summary = ""
    @State private var symbol = "sparkles"
    @State private var fields = [FieldDraft()]
    @State private var nextField = 2
    @State private var output = ""
    @State private var filename = "Ergebnis.txt"
    @State private var error = ""
    let icons = ["sparkles","doc.text","calendar","number","list.bullet","paintpalette","link","clock","textformat","checklist","puzzlepiece.extension"]
    var body: some View {
        NavigationStack {
            Form {
                Section("Grundlagen") {
                    HStack { Image(systemName:symbol).font(.largeTitle).symbolRenderingMode(.hierarchical).foregroundStyle(.indigo).frame(width:64,height:64).background(.indigo.opacity(0.1),in:RoundedRectangle(cornerRadius:20)); TextField("Name des Skills",text:$name).font(.title3.bold()) }
                    TextField("Beschreibung",text:$summary,axis:.vertical)
                    Picker("Symbol",selection:$symbol) { ForEach(icons,id:\.self) { Label($0,systemImage:$0).tag($0) } }
                }
                ForEach($fields) { $field in
                    Section {
                        TextField("Beschriftung",text:$field.label)
                        Picker("Eingabetyp",selection:$field.type) {
                            Text("Text").tag("text"); Text("Mehrzeiliger Text").tag("multiline"); Text("Zahl").tag("number"); Text("Schalter").tag("toggle"); Text("Auswahl").tag("choice"); Text("Datum").tag("date")
                        }
                        if field.type == "choice" { TextField("Optionen, durch Kommas getrennt",text:$field.options) }
                        else if field.type != "date" && field.type != "toggle" { TextField("Startwert",text:$field.initial) }
                        Button("In Ausgabe einfügen",systemImage:"plus.circle") { output += "{{\(field.key)}}" }
                        Button("Feld entfernen",role:.destructive) { fields.removeAll{$0.id == field.id} }.disabled(fields.count <= 1)
                    } header: { Text(field.label.isEmpty ? "Eingabefeld" : field.label) }
                }
                Section { Button("Eingabefeld hinzufügen",systemImage:"plus") { withAnimation(.spring()) { fields.append(FieldDraft(key:"feld\(nextField)")); nextField += 1 } }.disabled(fields.count >= 20) }
                Section("Ausgabe") {
                    TextEditor(text:$output).frame(minHeight:120).font(.system(.body,design:.monospaced)).accessibilityLabel("Ausgabevorlage")
                    TextField("Dateiname mit Endung (optional)",text:$filename).textInputAutocapitalization(.never)
                    Text("Nutze „In Ausgabe einfügen“, um automatisch die Inhalte eines Feldes zu übernehmen.").font(.footnote).foregroundStyle(.secondary)
                }
                ErrorRow(message:error)
            }
            .navigationTitle("Neuer Skill")
            .toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement:.confirmationAction) { Button("Vorschau") { prepare() }.disabled(name.isEmpty || output.isEmpty) }
            }
        }
    }
    func prepare() {
        let inputs = fields.map { field in
            let choices = field.type == "choice" ? field.options.split(separator:",").map { $0.trimmingCharacters(in:.whitespacesAndNewlines) } : nil
            return SkillField(id:field.key,label:field.label,type:field.type,initial:field.type == "choice" ? choices?.first : field.type == "toggle" ? "false" : field.initial,choices:choices)
        }
        let spec = SkillSpec(version:1,id:"skill_"+UUID().uuidString.replacingOccurrences(of:"-",with:"").lowercased(),title:name,summary:summary,icon:symbol,fields:inputs,steps:nil,output:output,filename:filename.isEmpty ? nil : filename)
        do { try spec.validate(); complete(spec) } catch { self.error = error.localizedDescription }
    }
}
