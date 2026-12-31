import SwiftUI
import CoreImage.CIFilterBuiltins
import UIKit

struct CalendarTool: View {
    @State private var title = ""
    @State private var location = ""
    @State private var notes = ""
    @State private var start = Date()
    @State private var end = Date().addingTimeInterval(3600)
    @State private var allDay = false
    @State private var repeatRule = ""
    @State private var repeatCount = 0
    @State private var alarm = 0
    @State private var floating = true
    @State private var item: ExportItem?
    @State private var error = ""
    var body: some View {
        Form {
            Section("Termin") {
                TextField("Titel", text: $title)
                TextField("Ort", text: $location)
                TextField("Notizen", text: $notes, axis: .vertical).lineLimit(2...5)
            }
            Section {
                Toggle("Ganztägig", isOn: $allDay)
                DatePicker("Beginn", selection: $start, displayedComponents: allDay ? [.date] : [.date, .hourAndMinute])
                DatePicker(allDay ? "Letzter Tag" : "Ende", selection: $end, displayedComponents: allDay ? [.date] : [.date, .hourAndMinute])
                if !allDay { Toggle("Lokale Uhrzeit (ohne Zeitzone)", isOn: $floating) }
                Picker("Wiederholen", selection: $repeatRule) {
                    Text("Nie").tag(""); Text("Täglich").tag("DAILY"); Text("Wöchentlich").tag("WEEKLY"); Text("Monatlich").tag("MONTHLY"); Text("Jährlich").tag("YEARLY")
                }
                if !repeatRule.isEmpty { Stepper(repeatCount == 0 ? "Ohne Ende" : "\(repeatCount) Termine", value: $repeatCount, in: 0...365) }
                Picker("Erinnerung", selection: $alarm) {
                    Text("Keine").tag(0); Text("5 Minuten vorher").tag(5); Text("15 Minuten vorher").tag(15); Text("Eine Stunde vorher").tag(60); Text("Ein Tag vorher").tag(1440)
                }
            } header: { Text("Zeit") } footer: {
                Text("Lokale Uhrzeiten bleiben bei Terminserien zur selben Ortszeit. UTC bindet den Termin an einen absoluten Zeitpunkt.")
            }
            Section {
                RunButton(title: "Kalenderdatei erstellen", symbol: "calendar.badge.plus", disabled: title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) { generate() }
                ErrorRow(message: error)
            }
            ExportPanel(item: item)
        }
    }
    func generate() {
        item = nil; error = ""
        let cal = Calendar.current
        guard allDay ? cal.startOfDay(for: end) >= cal.startOfDay(for: start) : end > start else { error = "Das Ende muss nach dem Beginn liegen."; return }
        let utc = TimeZone(secondsFromGMT: 0)!
        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Kit//Calendar 1.0//DE", "CALSCALE:GREGORIAN", "BEGIN:VEVENT", "UID:\(UUID().uuidString)@kit.local", "DTSTAMP:\(dateString(Date(), format: "yyyyMMdd'T'HHmmss'Z'", zone: utc))"]
        if allDay {
            let exclusive = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: end)) ?? end
            lines += ["DTSTART;VALUE=DATE:\(dateString(start, format: "yyyyMMdd"))", "DTEND;VALUE=DATE:\(dateString(exclusive, format: "yyyyMMdd"))"]
        } else {
            let fmt = floating ? "yyyyMMdd'T'HHmmss" : "yyyyMMdd'T'HHmmss'Z'"
            let zone = floating ? TimeZone.current : utc
            lines += ["DTSTART:\(dateString(start, format: fmt, zone: zone))", "DTEND:\(dateString(end, format: fmt, zone: zone))"]
        }
        lines += ["SUMMARY:\(escapeCalendar(title))", "LOCATION:\(escapeCalendar(location))", "DESCRIPTION:\(escapeCalendar(notes))"]
        if !repeatRule.isEmpty { lines.append("RRULE:FREQ=\(repeatRule)" + (repeatCount > 0 ? ";COUNT=\(repeatCount)" : "")) }
        if alarm > 0 { lines += ["BEGIN:VALARM", "ACTION:DISPLAY", "TRIGGER:-PT\(alarm)M", "DESCRIPTION:Erinnerung", "END:VALARM"] }
        lines += ["END:VEVENT", "END:VCALENDAR"]
        do { item = try ExportItem(Data(foldedLines(lines).utf8), name: safeName(title) + ".ics") } catch { self.error = error.localizedDescription }
    }
}

struct ContactFields {
    var first = "", last = "", phone = "", email = "", organization = "", website = ""
    var card: String {
        foldedLines(["BEGIN:VCARD", "VERSION:3.0", "N:\(escapeCalendar(last));\(escapeCalendar(first));;;", "FN:\(escapeCalendar([first,last].filter { !$0.isEmpty }.joined(separator: " ")))", "ORG:\(escapeCalendar(organization))", "TEL;TYPE=CELL:\(escapeCalendar(phone))", "EMAIL;TYPE=INTERNET:\(escapeCalendar(email))", "URL:\(escapeCalendar(website))", "END:VCARD"])
    }
}

struct ContactEditor: View {
    @Binding var contact: ContactFields
    var body: some View {
        TextField("Vorname", text: $contact.first)
        TextField("Nachname", text: $contact.last)
        TextField("Organisation", text: $contact.organization)
        TextField("Telefon", text: $contact.phone).keyboardType(.phonePad)
        TextField("E-Mail", text: $contact.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
        TextField("Website", text: $contact.website).keyboardType(.URL).textInputAutocapitalization(.never)
    }
}

struct ContactTool: View {
    @State private var contact = ContactFields()
    @State private var item: ExportItem?
    @State private var error = ""
    var body: some View {
        Form {
            Section("Kontaktdaten") { ContactEditor(contact: $contact) }
            Section {
                RunButton(title: "Visitenkarte erstellen", symbol: "person.crop.rectangle.badge.plus", disabled: contact.first.isEmpty && contact.last.isEmpty) {
                    do { item = try ExportItem(Data(contact.card.utf8), name: safeName(contact.first + " " + contact.last) + ".vcf"); error = "" } catch { self.error = error.localizedDescription }
                }
                ErrorRow(message: error)
            }
            ExportPanel(item: item)
        }
    }
}

struct QRTool: View {
    @State private var kind = "Text"
    @State private var input = ""
    @State private var ssid = ""
    @State private var password = ""
    @State private var security = "WPA"
    @State private var hidden = false
    @State private var contact = ContactFields()
    @State private var image: UIImage?
    @State private var item: ExportItem?
    @State private var error = ""
    func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ";", with: "\\;").replacingOccurrences(of: ":", with: "\\:").replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: "\"", with: "\\\"")
    }
    var payload: String {
        switch kind {
        case "WLAN": return "WIFI:T:\(security);S:\(esc(ssid));P:\(security == "nopass" ? "" : esc(password));H:\(hidden ? "true" : "false");;"
        case "Kontakt": return contact.card
        default: return input
        }
    }
    var body: some View {
        Form {
            Section("Inhalt") {
                Picker("Typ", selection: $kind) { ForEach(["Text", "URL", "WLAN", "Kontakt"], id: \.self) { Text($0) } }
                if kind == "WLAN" {
                    TextField("Netzwerkname", text: $ssid).textInputAutocapitalization(.never)
                    Picker("Verschlüsselung", selection: $security) { Text("WPA/WPA2").tag("WPA"); Text("WEP").tag("WEP"); Text("Offen").tag("nopass") }
                    if security != "nopass" { SecureField("Passwort", text: $password) }
                    Toggle("Verstecktes Netzwerk", isOn: $hidden)
                } else if kind == "Kontakt" { ContactEditor(contact: $contact) }
                else { TextField(kind == "URL" ? "https://…" : "Text", text: $input, axis: .vertical).textInputAutocapitalization(.never).lineLimit(3...7) }
            }
            Section {
                RunButton(title: "QR-Code erzeugen", symbol: "qrcode", disabled: payload.isEmpty || (kind == "WLAN" && ssid.isEmpty) || (kind == "Kontakt" && contact.first.isEmpty && contact.last.isEmpty)) { generate() }
                ErrorRow(message: error)
            }
            if let image {
                Section("Vorschau") {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit().frame(maxHeight: 270).padding(18).background(.white).frame(maxWidth: .infinity).accessibilityLabel("Erzeugter QR-Code")
                }
            }
            ExportPanel(item: item)
        }
    }
    func generate() {
        item = nil; image = nil; error = ""
        if kind == "URL" {
            guard let url = URL(string: input), ["http","https"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else { error = "Gib eine vollständige HTTP- oder HTTPS-Adresse ein."; return }
        }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
              let cg = CIContext().createCGImage(output, from: output.extent) else { error = "Inhalt ist zu groß oder ungültig."; return }
        let core = UIImage(cgImage: cg)
        let margin: CGFloat = 48
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
        let result = UIGraphicsImageRenderer(size: CGSize(width: core.size.width + margin*2, height: core.size.height + margin*2), format: format).image { context in
            UIColor.white.setFill(); context.fill(CGRect(origin: .zero, size: CGSize(width: core.size.width + margin*2, height: core.size.height + margin*2)))
            context.cgContext.interpolationQuality = .none
            core.draw(at: CGPoint(x: margin, y: margin))
        }
        image = result
        do { if let data = result.pngData() { item = try ExportItem(data, name: "QR-Code.png") } } catch { self.error = error.localizedDescription }
    }
}
