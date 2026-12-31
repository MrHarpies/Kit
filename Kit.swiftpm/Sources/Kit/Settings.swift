import SwiftUI
import Foundation

struct UsageEntry: Codable, Identifiable {
    let id: String
    var name: String
    var symbol: String
    var count: Int
    var lastOpened: Date
}

enum UsageLedger {
    static func decode(_ data: Data) -> [UsageEntry] {
        (try? JSONDecoder().decode([UsageEntry].self, from: data)) ?? []
    }

    static func record(item: LibraryItem, in data: Data) -> Data {
        var entries = decode(data)
        if let index = entries.firstIndex(where: { $0.id == item.id }) {
            entries[index].count = min(1_000_000_000, entries[index].count + 1)
            entries[index].name = item.name
            entries[index].symbol = item.symbol
            entries[index].lastOpened = Date()
        } else {
            entries.append(UsageEntry(id: item.id, name: item.name, symbol: item.symbol, count: 1, lastOpened: Date()))
        }
        // Keep identifiers and counts only; no input values or generated content.
        entries.sort { $0.lastOpened > $1.lastOpened }
        return (try? JSONEncoder().encode(Array(entries.prefix(500)))) ?? data
    }
}

struct KitSettingsView: View {
    @Binding var storedSkills: Data
    @Binding var hiddenTools: String
    @Binding var usageData: Data
    @Binding var historyIDs: String
    @Binding var favoriteIDs: String

    var body: some View {
        Form {
            Section("Werkzeugkiste") {
                NavigationLink {
                    SkillsTool(stored: $storedSkills)
                } label: {
                    Label("Skills verwalten", systemImage: "puzzlepiece.extension")
                }
                NavigationLink {
                    NativeToolsSettings(hiddenTools: $hiddenTools)
                } label: {
                    Label("Integrierte Werkzeuge", systemImage: "square.grid.2x2")
                }
                NavigationLink {
                    UsageStatisticsView(data: $usageData)
                } label: {
                    Label("Nutzungsstatistik", systemImage: "chart.bar.xaxis")
                }
            }
            Section("Hilfe") {
                NavigationLink { KitWikiView() } label: { Label("Hilfe & Wiki", systemImage: "book.closed") }
            }
            Section("Datenschutz") {
                Label("Verarbeitung auf diesem Gerät", systemImage: "iphone")
                Text("Favoriten, Verlauf, installierte Skills und die Anzahl der Werkzeugaufrufe werden lokal gespeichert. Eingaben, Passwörter und Ergebnisse werden nicht für die Statistik erfasst. Nur bei ausdrücklich gestartetem GitHub-Import oder Speedtest wird eine Netzwerkverbindung aufgebaut. Der Speedtest kontaktiert Cloudflare; der Anbieter erhält deine IP-Adresse.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Verlauf löschen", role: .destructive) { historyIDs = "" }
                Button("Favoriten zurücksetzen") { favoriteIDs = "calendar,qr,pdf,color" }
            }
            Section("Über Kit") {
                VStack(alignment: .leading, spacing: 12) {
                    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                    Label(version.map { "Kit " + $0 } ?? "Kit", systemImage: "sparkles")
                        .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("Neu in dieser Version").font(.headline)
                    Label("30 neue native Module, darunter Farbpipette, Intervalltimer und PDF-Splitter. NFC erfordert eine gesonderte Freigabe.", systemImage: "slider.horizontal.3")
                    Label("Öffne den Katalog und die Skill-Ordner direkt aus dem Wiki.", systemImage: "book")
                    Label("Unter „Skills verwalten“ findest du jetzt alle Skill-Einstellungen.", systemImage: "puzzlepiece.extension")
                    Label("In breiten Fenstern zeigt die Übersicht mehrere Werkzeuge nebeneinander.", systemImage: "rectangle.split.2x1")
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct NativeToolsSettings: View {
    @Binding var hiddenTools: String
    private var hidden: Set<String> { Set(hiddenTools.split(separator: ",").map(String.init)) }
    private func visibility(_ tool: Tool) -> Binding<Bool> {
        Binding(get: { !hidden.contains(tool.rawValue) }, set: { visible in
            var next = hidden
            if visible { next.remove(tool.rawValue) }
            else { next.insert(tool.rawValue) }
            hiddenTools = next.sorted().joined(separator: ",")
        })
    }

    var body: some View {
        Form {
            Section {
                ForEach(Tool.allCases) { tool in
                    Toggle(isOn: visibility(tool)) {
                        Label(tool.name, systemImage: tool.symbol)
                            .foregroundStyle(.primary)
                    }
                }
            } header: {
                Text("Sichtbare Werkzeuge")
            } footer: {
                Text("Ausgeblendete Werkzeuge verschwinden aus Seitenleiste, Übersicht, Suche, Favoriten und Verlauf. Du kannst sie jederzeit wieder einblenden. Fest eingebauter Swift-Code kann nicht im laufenden Programm gelöscht oder bearbeitet werden.")
            }
            if !hidden.isEmpty {
                Section {
                    Button("Alle Werkzeuge wieder einblenden") { hiddenTools = "" }
                }
            }
        }
        .navigationTitle("Integrierte Werkzeuge")
    }
}

private struct UsageStatisticsView: View {
    @Binding var data: Data
    @State private var confirmReset = false

    private var entries: [UsageEntry] {
        UsageLedger.decode(data).sorted {
            if $0.count == $1.count { return $0.lastOpened > $1.lastOpened }
            return $0.count > $1.count
        }
    }

    private var total: Int { entries.reduce(0) { $0 + $1.count } }
    private var maxCount: Int { max(1, entries.first?.count ?? 1) }

    var body: some View {
        Form {
            Section("Übersicht") {
                HStack(alignment: .top, spacing: 24) {
                    metric(number: total, title: "Aufrufe", icon: "chart.bar")
                    metric(number: entries.count, title: "Werkzeuge", icon: "square.grid.2x2")
                }
                .padding(.vertical, 8)
            }
            Section("Am häufigsten geöffnet") {
                if entries.isEmpty {
                    ContentUnavailableView("Noch keine Aufrufe", systemImage: "chart.bar.xaxis",
                                           description: Text("Die Statistik beginnt mit dem nächsten geöffneten Werkzeug."))
                }
                ForEach(entries) { entry in
                    UsageStatRow(entry: entry, maximum: maxCount)
                }
            }
            Section {
                Button("Statistik zurücksetzen", role: .destructive) { confirmReset = true }
                    .disabled(entries.isEmpty)
            } footer: {
                Text("Gezählt wird das Öffnen eines Werkzeugs oder eigenen Skills, nicht jeder einzelne Vorgang. Die Zahlen beginnen mit dieser App-Version und bleiben auf diesem Gerät.")
            }
        }
        .navigationTitle("Nutzungsstatistik")
        .confirmationDialog("Nutzungsstatistik löschen?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Statistik löschen", role: .destructive) { data = Data() }
            Button("Abbrechen", role: .cancel) {}
        }
    }

    private func metric(number: Int, title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Image(systemName: icon).foregroundStyle(Color.accentColor)
            Text(number.formatted()).font(.largeTitle.bold()).monospacedDigit()
                .contentTransition(.numericText())
            Text(title).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct UsageStatRow: View {
    let entry: UsageEntry
    let maximum: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label(entry.name, systemImage: entry.symbol)
                Spacer()
                Text(entry.count.formatted()).monospacedDigit().foregroundStyle(.secondary)
            }
            ProgressView(value: Double(entry.count), total: Double(maximum))
                .accessibilityHidden(true)
            Text("Zuletzt: \(entry.lastOpened.formatted(date: .abbreviated, time: .shortened))")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
