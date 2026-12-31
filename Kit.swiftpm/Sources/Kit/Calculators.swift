import SwiftUI
import CryptoKit
import UIKit

struct TextTool: View {
    @State private var input = ""
    @State private var comparison = ""
    @State private var mode = "Großbuchstaben"
    var result: String {
        switch mode {
        case "Großbuchstaben": input.uppercased()
        case "Kleinbuchstaben": input.lowercased()
        case "Leerraum bereinigen": input.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        case "Zeilen sortieren": input.components(separatedBy: .newlines).sorted().joined(separator: "\n")
        case "Vergleichen":
            input == comparison ? "Die Texte sind identisch." : comparisonResult
        default: input
        }
    }
    var comparisonResult: String {
        let a = input.components(separatedBy: .newlines), b = comparison.components(separatedBy: .newlines)
        let count = max(a.count, b.count)
        let changes = (0..<count).filter { (a.indices.contains($0) ? a[$0] : nil) != (b.indices.contains($0) ? b[$0] : nil) }
        return "\(changes.count) abweichende Zeilenpositionen:\n" + changes.prefix(100).map { i in
            "Zeile \(i+1)\n− \(a.indices.contains(i) ? a[i] : "")\n+ \(b.indices.contains(i) ? b[i] : "")"
        }.joined(separator: "\n")
    }
    var body: some View {
        Form {
            Section("Text") { TextEditor(text: $input).frame(minHeight: 140).accessibilityLabel("Eingabetext") }
            Section("Analyse") {
                LabeledContent("Zeichen", value: "\(input.count)")
                LabeledContent("Wörter", value: "\(input.split(whereSeparator: \.isWhitespace).count)")
                LabeledContent("Zeilen", value: "\(input.isEmpty ? 0 : input.components(separatedBy: .newlines).count)")
            }.contentTransition(.numericText())
            Section("Bearbeiten") {
                Picker("Aktion", selection: $mode) { ForEach(["Großbuchstaben","Kleinbuchstaben","Leerraum bereinigen","Zeilen sortieren","Vergleichen"], id: \.self) { Text($0) } }
                if mode == "Vergleichen" { TextEditor(text: $comparison).frame(minHeight: 120).accessibilityLabel("Vergleichstext") }
                CopyResult(value: result)
            }
        }
    }
}

struct PasswordTool: View {
    @State private var length = 20
    @State private var upper = true
    @State private var lower = true
    @State private var digits = true
    @State private var symbols = true
    @State private var output = ""
    @State private var generation = UUID()
    @State private var error = ""
    var body: some View {
        Form {
            Section("Konfiguration") {
                Stepper("\(length) Zeichen", value: $length, in: 8...128)
                Toggle("Kleinbuchstaben", isOn: $lower)
                Toggle("Großbuchstaben", isOn: $upper)
                Toggle("Ziffern", isOn: $digits)
                Toggle("Sonderzeichen", isOn: $symbols)
            }
            Section {
                RunButton(title: "Passwort generieren", symbol: "lock.rotation") { generate() }
                ErrorRow(message: error)
            }
            if !output.isEmpty { Section("Passwort") { PasswordRevealCard(value: output).id(generation) } }
            Section { Text("Zufällige Auswahl mit dem systemeigenen Zufallszahlengenerator. Kopierte Passwörter bleiben nur 60 Sekunden lokal in der Zwischenablage.").font(.footnote).foregroundStyle(.secondary) }
        }
    }
    func generate() {
        let groups = [(lower,"abcdefghijklmnopqrstuvwxyz"),(upper,"ABCDEFGHIJKLMNOPQRSTUVWXYZ"),(digits,"0123456789"),(symbols,"!@#$%^&*()-_=+[]?")].filter { $0.0 }.map { Array($0.1) }
        guard !groups.isEmpty else { error = "Wähle mindestens eine Zeichengruppe."; output = ""; return }
        var rng = SystemRandomNumberGenerator()
        let pool = groups.flatMap { $0 }
        // Rejection sampling gives a uniform result conditioned on including every selected group.
        var candidate: [Character]
        repeat { candidate = (0..<length).compactMap { _ in pool.randomElement(using: &rng) } }
        while !groups.allSatisfy({ group in candidate.contains { group.contains($0) } })
        output = String(candidate); generation = UUID(); error = ""
    }
}

// An original reveal interaction: a concealed panel responds to horizontal
// movement, then reveals the password. An ordinary accessible button is always available.
private struct PasswordRevealCard: View {
    let value: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isRevealed = false
    @GestureState private var dragDistance: CGFloat = 0

    private var progress: Double { min(1, Double(abs(dragDistance) / 100)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isRevealed {
                CopyResult(value: value, sensitive: true)
                    .privacySensitive()
                Button("Passwort verbergen", systemImage: "eye.slash") { setRevealed(false) }
                    .buttonStyle(.borderless)
            } else {
                concealedPanel
                Button("Passwort anzeigen", systemImage: "eye") { setRevealed(true) }
                    .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 6)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { isRevealed = false }
        }
        .sensoryFeedback(.selection, trigger: isRevealed)
    }

    private var concealedPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(0..<8, id: \.self) { index in
                    Circle()
                        .fill(Color.accentColor.opacity(0.7 - 0.4 * progress))
                        .frame(width: 8, height: 8)
                        .offset(x: reduceMotion ? 0 : dragDistance * CGFloat(index + 1) / 36)
                        .scaleEffect(reduceMotion ? 1 : 1 - CGFloat(progress) * 0.25)
                }
            }
            .accessibilityHidden(true)
            Label("Zum Enthüllen wischen", systemImage: "hand.draw")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ProgressView(value: progress)
                .tint(.accentColor)
                .accessibilityHidden(true)
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: 116)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 12)
                .updating($dragDistance) { gesture, state, _ in
                    if abs(gesture.translation.width) > abs(gesture.translation.height) {
                        state = max(-100, min(100, gesture.translation.width))
                    }
                }
                .onEnded { gesture in
                    if abs(gesture.translation.width) >= 100 &&
                        abs(gesture.translation.width) > abs(gesture.translation.height) {
                        setRevealed(true)
                    }
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Passwort verdeckt")
        .accessibilityHint("Nutze die Taste Passwort anzeigen, um es zu lesen.")
    }

    private func setRevealed(_ revealed: Bool) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.76)) {
            isRevealed = revealed
        }
    }
}

struct DeveloperTool: View {
    @State private var source = ""
    @State private var output = ""
    @State private var mode = "JSON formatieren"
    @State private var error = ""
    let modes = ["JSON formatieren","JSON komprimieren","Base64 kodieren","Base64 dekodieren","SHA-256","SHA-512","URL kodieren","URL dekodieren","UUID"]
    var body: some View {
        Form {
            Section("Aktion") {
                Picker("Werkzeug", selection: $mode) { ForEach(modes, id: \.self) { Text($0) } }
                if mode != "UUID" { TextEditor(text: $source).frame(minHeight: 150).font(.system(.body, design: .monospaced)).accessibilityLabel("Eingabe") }
            }
            Section { RunButton(title: "Ausführen", symbol: "chevron.left.forwardslash.chevron.right") { run() }; ErrorRow(message: error) }
            if !output.isEmpty { Section("Ergebnis") { CopyResult(value: output) } }
        }
    }
    func run() {
        error = ""; output = ""
        let data = Data(source.utf8)
        do {
            switch mode {
            case "JSON formatieren", "JSON komprimieren":
                let value = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
                let options: JSONSerialization.WritingOptions = mode == "JSON formatieren" ? [.prettyPrinted,.sortedKeys,.fragmentsAllowed] : [.fragmentsAllowed]
                output = String(decoding: try JSONSerialization.data(withJSONObject: value, options: options), as: UTF8.self)
            case "Base64 kodieren": output = data.base64EncodedString()
            case "Base64 dekodieren":
                guard let decoded = Data(base64Encoded: source.trimmingCharacters(in: .whitespacesAndNewlines)), let string = String(data: decoded, encoding: .utf8) else { throw KitError.message("Kein gültiger Base64-Text (UTF-8).") }
                output = string
            case "SHA-256": output = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            case "SHA-512": output = SHA512.hash(data: data).map { String(format: "%02x", $0) }.joined()
            case "URL kodieren": output = source.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")) ?? ""
            case "URL dekodieren":
                guard let decoded = source.removingPercentEncoding else { throw KitError.message("Ungültige Prozentkodierung.") }
                output = decoded
            default: output = UUID().uuidString.lowercased()
            }
        } catch { self.error = error.localizedDescription }
    }
}

struct UnitOption: Identifiable {
    let name: String
    let factor: Double
    var id: String { name }
}
struct UnitTool: View {
    @State private var category = "Länge"
    @State private var input = "1"
    @State private var from = 0
    @State private var to = 1
    let categories = ["Länge","Fläche","Gewicht","Volumen","Temperatur","Daten"]
    var options: [UnitOption] {
        let pairs: [(String, Double)]
        switch category {
        case "Länge": pairs = [("Meter",1),("Kilometer",1000),("Zentimeter",0.01),("Millimeter",0.001),("Meile",1609.344),("Fuß",0.3048),("Zoll",0.0254)]
        case "Fläche": pairs = [("m²",1),("km²",1e6),("Hektar",10000),("ft²",0.09290304),("Acre",4046.8564224)]
        case "Gewicht": pairs = [("Kilogramm",1),("Gramm",0.001),("Pfund",0.45359237),("Unze",0.028349523125),("Tonne",1000)]
        case "Volumen": pairs = [("Liter",1),("Milliliter",0.001),("US-Gallone",3.785411784),("m³",1000)]
        case "Temperatur": pairs = [("°C",1),("°F",1),("K",1)]
        default: pairs = [("Byte",1),("kB",1000),("MB",1e6),("GB",1e9),("KiB",1024),("MiB",1048576),("GiB",1073741824)]
        }
        return pairs.map { UnitOption(name: $0.0, factor: $0.1) }
    }
    var value: Double? {
        guard let amount = Double(input.replacingOccurrences(of: ",", with: ".")), amount.isFinite, options.indices.contains(from), options.indices.contains(to) else { return nil }
        if category == "Temperatur" {
            let c = from == 0 ? amount : from == 1 ? (amount-32)*5/9 : amount-273.15
            guard c >= -273.15 else { return nil }
            return to == 0 ? c : to == 1 ? c*9/5+32 : c+273.15
        }
        let result = amount*options[from].factor/options[to].factor
        return result.isFinite ? result : nil
    }
    var body: some View {
        Form {
            Section {
                Picker("Kategorie", selection: $category) { ForEach(categories, id: \.self) { Text($0) } }
                    .onChange(of: category) { _,_ in from = 0; to = 1 }
                TextField("Wert", text: $input).keyboardType(.numbersAndPunctuation)
                Picker("Von", selection: $from) { ForEach(options.indices, id: \.self) { Text(options[$0].name).tag($0) } }
                Button("Einheiten tauschen", systemImage: "arrow.up.arrow.down") { let old = from; withAnimation(.spring()) { from = to; to = old } }
                Picker("Nach", selection: $to) { ForEach(options.indices, id: \.self) { Text(options[$0].name).tag($0) } }
            }
            Section("Ergebnis") {
                if let value, options.indices.contains(to) {
                    Text(value.formatted(.number.precision(.significantDigits(1...12)))).font(.largeTitle.weight(.medium)).contentTransition(.numericText()).textSelection(.enabled)
                    Text(options[to].name).foregroundStyle(.secondary)
                } else { Text("Ungültiger Wert").foregroundStyle(.secondary) }
            }
        }
    }
}

struct ColorTool: View {
    @State private var hex = "007AFF"
    @State private var color = Color(.sRGB, red: 0, green: 122.0/255, blue: 1)
    @State private var background = Color.white
    var rgb: (Double, Double, Double) { components(color) }
    func components(_ color: Color) -> (Double,Double,Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        func channel(_ value: CGFloat) -> Double { min(1, max(0, Double(value))) }
        return (channel(r), channel(g), channel(b))
    }
    func byte(_ value: Double) -> Int { Int((value * 255).rounded()) }

    private var hexColor: Color? {
        var input = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if input.hasPrefix("#") { input.removeFirst() }
        guard input.count == 6, input.allSatisfy(\.isHexDigit), let v = UInt32(input, radix: 16) else { return nil }
        return Color(.sRGB, red: Double(v >> 16)/255, green: Double(v >> 8 & 255)/255, blue: Double(v & 255)/255)
    }

    private func applyHex() {
        guard let hexColor else { return }
        color = hexColor
        hex = String(code(hexColor).dropFirst())
    }

    func code(_ c: Color) -> String {
        let (r,g,b) = components(c)
        return String(format: "#%02X%02X%02X", byte(r), byte(g), byte(b))
    }
    func luminance(_ c: Color) -> Double {
        let (r,g,b) = components(c)
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v/12.92 : pow((v+0.055)/1.055,2.4) }
        return 0.2126*linear(r)+0.7152*linear(g)+0.0722*linear(b)
    }
    var hsl: String {
        let (r,g,b) = rgb; let high = max(r,g,b), low = min(r,g,b), delta = high-low, l = (high+low)/2
        let saturation = delta == 0 ? 0 : delta/(1-abs(2*l-1))
        var hue = 0.0
        if delta != 0 {
            if high == r { hue = (g-b)/delta }
            else if high == g { hue = (b-r)/delta+2 }
            else { hue = (r-g)/delta+4 }
            hue *= 60; if hue < 0 { hue += 360 }
        }
        return String(format:"%.0f°, %.0f%%, %.0f%%", hue, saturation*100,l*100)
    }
    var body: some View {
        Form {
            Section {
                RoundedRectangle(cornerRadius: 24).fill(color).frame(height: 130).accessibilityLabel("Farbvorschau")
                ColorPicker("Farbe", selection: $color, supportsOpacity: false)
                TextField("HEX (RRGGBB)", text: $hex).textInputAutocapitalization(.characters).autocorrectionDisabled()
                    .onSubmit { applyHex() }
                if hexColor == nil {
                    Text("Gib sechs Hexadezimalstellen ein, z. B. #007AFF.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button("HEX übernehmen", action: applyHex).disabled(hexColor == nil)
            }
            Section("Farbwerte") {
                CopyResult(value: code(color))
                LabeledContent("RGB", value: "\(byte(rgb.0)), \(byte(rgb.1)), \(byte(rgb.2))")
                LabeledContent("HSL", value: hsl)
            }
            Section("Tonpalette") {
                ForEach(0..<5, id: \.self) { i in
                    let t = Double(i)/4
                    let c = Color(red: rgb.0*(1-t*0.8)+t*0.8, green: rgb.1*(1-t*0.8)+t*0.8, blue: rgb.2*(1-t*0.8)+t*0.8)
                    HStack { RoundedRectangle(cornerRadius: 8).fill(c).frame(width: 50,height: 35); Text(code(c)).monospaced(); Spacer(); Button("Kopieren", systemImage:"doc.on.doc") { UIPasteboard.general.string = code(c) }.labelStyle(.iconOnly) }
                }
            }
            Section("Kontrast") {
                ColorPicker("Hintergrund", selection: $background, supportsOpacity: false)
                Text("Beispieltext").font(.title2).foregroundStyle(color).frame(maxWidth: .infinity).padding().background(background, in: RoundedRectangle(cornerRadius: 12))
                let a = luminance(color), b = luminance(background)
                let ratio = (max(a,b)+0.05)/(min(a,b)+0.05)
                LabeledContent("Kontrast", value: String(format: "%.2f : 1", ratio))
                Text(ratio >= 4.5 ? "WCAG AA für normalen Text erfüllt." : ratio >= 3 ? "AA nur für großen Text." : "Kontrast für Text zu niedrig.").font(.footnote)
            }
        }.onChange(of: color) { _,_ in hex = String(code(color).dropFirst()) }
    }
}

struct TimeTool: View {
    @State private var begin = Date()
    @State private var end = Date().addingTimeInterval(86400)
    @State private var timestamp = ""
    @State private var millis = false
    @State private var zone = "Europe/Berlin"
    var body: some View {
        Form {
            Section("Datumsdifferenz") {
                DatePicker("Beginn", selection: $begin)
                DatePicker("Ende", selection: $end)
                LabeledContent("Kalendertage", value: "\(Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: begin), to: Calendar.current.startOfDay(for: end)).day ?? 0)")
                LabeledContent("Stunden", value: (end.timeIntervalSince(begin)/3600).formatted(.number.precision(.fractionLength(2))))
            }
            Section("Unix-Zeitstempel") {
                Toggle("Millisekunden", isOn: $millis)
                CopyResult(value: String(Int64(begin.timeIntervalSince1970*(millis ? 1000 : 1))))
                TextField("Zeitstempel eingeben", text: $timestamp).keyboardType(.numbersAndPunctuation)
                if let n = Double(timestamp.replacingOccurrences(of: ",", with: ".")), n.isFinite, abs(n/(millis ? 1000 : 1)) < 253402300799 {
                    Text(Date(timeIntervalSince1970: n/(millis ? 1000 : 1)).formatted())
                }
            }
            Section("Zeitzonen") {
                Picker("Zielzone", selection: $zone) { ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0).tag($0) } }
                CopyResult(value: dateString(begin, format: "yyyy-MM-dd HH:mm:ss zzz", zone: TimeZone(identifier: zone) ?? .current))
            }
        }
    }
}
