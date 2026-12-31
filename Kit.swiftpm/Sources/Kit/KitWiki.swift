import SwiftUI

private struct HelpArticle: Identifiable {
    let title: String
    let icon: String
    let summary: String
    let sections: [HelpSection]
    var id: String { title }
}
private struct HelpSection: Identifiable {
    let title: String
    let text: String
    var code: String? = nil
    var id: String { title }
}

struct KitWikiView: View {
    @State private var search = ""
    private var results: [HelpArticle] {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty ? Self.articles : Self.articles.filter {
            ($0.title + " " + $0.summary + " " + $0.sections.map { $0.title + " " + $0.text }.joined(separator: " ")).localizedStandardContains(term)
        }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 9) {
                    Image(systemName: "book.closed.fill").font(.largeTitle).foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("Kit-Handbuch").font(.largeTitle.bold())
                    Text("Alles über Installation, eigene Skills und deine Werkzeugkiste. Auch ohne Internet verfügbar.")
                        .foregroundStyle(.secondary)
                }.padding(.vertical, 12)
            }
            Section("Kapitel") {
                ForEach(results) { article in
                    NavigationLink { WikiArticleView(article: article) } label: {
                        HStack(spacing: 13) {
                            Image(systemName: article.icon).font(.title2).foregroundStyle(.tint)
                                .frame(width: 42, height: 42)
                                .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(article.title).font(.headline)
                                Text(article.summary).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }.padding(.vertical, 5)
                    }
                }
                if results.isEmpty { ContentUnavailableView.search(text: search) }
            }
        }
        .navigationTitle("Hilfe & Wiki")
        .searchable(text: $search, prompt: "Handbuch durchsuchen")
    }

    private static let articles: [HelpArticle] = [
        HelpArticle(title: "Erste Schritte", icon: "sparkles", summary: "Deine Werkzeugkiste kennenlernen", sections: [
            HelpSection(title: "Skill hinzufügen", text: "Öffne das Zahnrad → Skills verwalten → Skill hinzufügen. Wähle eine Quelle, prüfe die Definition und installiere sie. Der Skill erscheint dann in deiner Werkzeugübersicht."),
            HelpSection(title: "Werkzeuge finden", text: "Auf dem iPad filtert die Suche in der Seitenleiste alle sichtbaren Werkzeuge. Auf kompakten Geräten befindet sich die Suche im Werkzeugbereich. Favoriten und Verlauf helfen dir beim Wiederfinden.")
        ]),
        HelpArticle(title: "Eigene Skills erstellen", icon: "square.and.pencil", summary: "Visueller Editor und JSON-Format", sections: [
            HelpSection(title: "Ohne Code", text: "Wähle „Eigenen Skill erstellen“, gib Name und Beschreibung an und füge Eingabefelder hinzu. Jeder Feldschlüssel kann in der Ausgabe mit doppelten geschweiften Klammern verwendet werden, etwa {{titel}}."),
            HelpSection(title: "Ein JSON-Beispiel", text: "Dieses Manifest beschreibt einen einfachen lokalen Notizexport. Kopiere es und passe Titel und ID an.", code: #"""
{
  "version": 1,
  "id": "meine_notiz",
  "title": "Meine Notiz",
  "summary": "Text exportieren",
  "icon": "doc.text",
  "fields": [{"id":"titel","label":"Titel","type":"text"}],
  "output": "# {{titel}}",
  "filename": "Notiz.md"
}
"""#),
            HelpSection(title: "Bearbeiten", text: "Öffne das Menü eines installierten Skills. Bei Bearbeitung muss die ID gleich bleiben. Geänderte Definitionen werden erst nach deiner Bestätigung installiert.")
        ]),
        HelpArticle(title: "Import und Sammelimport", icon: "square.and.arrow.down", summary: "GitHub und lokale Dateien", sections: [
            HelpSection(title: "GitHub-Datei", text: "Kopiere den öffentlichen HTTPS-Blob- oder Raw-Link zu einer JSON-Datei. Token, private Links und Weiterleitungen werden nicht verarbeitet. Private Dateien kannst du herunterladen und lokal importieren."),
            HelpSection(title: "GitHub-Ordner", text: "Nutze einen öffentlichen Repository- oder Ordnerlink. Kit prüft bis zu 30 direkte JSON-Dateien (je maximal 64 KB). Unterordner werden nicht durchlaufen. Wähle die kompatiblen Skills aus; Updates sind zunächst abgewählt."),
            HelpSection(title: "Lokale Dateien", text: "Wähle in der Dateien-App eine oder mehrere JSON-Dateien. Die Prüfung zeigt fehlerhafte Definitionen und doppelte IDs an.")
        ]),
        HelpArticle(title: "Skill-Ordner", icon: "folder", summary: "Eigene Skills organisieren", sections: [
            HelpSection(title: "Ordner erstellen", text: "Einstellungen → Skill-Ordner → Neuer Ordner. Öffne den Ordner und aktiviere die Skills, die dorthin gehören. Alternativ kannst du einen Skill über sein Menü verschieben."),
            HelpSection(title: "Ordner verwalten", text: "Ordner können umbenannt oder gelöscht werden. Beim Löschen gehen die enthaltenen Skills nicht verloren. Jeder Skill kann einem Ordner zugeordnet sein.")
        ]),
        HelpArticle(title: "100 Skills entdecken", icon: "square.grid.3x3", summary: "Der integrierte Offline-Katalog", sections: [
            HelpSection(title: "Katalog öffnen", text: "Einstellungen → Skill-Katalog. Zehn Kategorien mit je zehn installierbaren Workflows stehen bereit. Suche nach Namen oder Beschreibung; ein Skill öffnet die bekannte Prüfung und Installation."),
            HelpSection(title: "Sammelauswahl", text: "Öffne eine Kategorie und tippe Skills gesammelt auswählen. Bereits installierte Skills sind abgewählt. Die Katalog-Skills benötigen kein Netzwerk.")
        ]),
        HelpArticle(title: "Native Module", icon: "slider.horizontal.3", summary: "Komplexe Funktionen und Format 2", sections: [
            HelpSection(title: "Native Modultypen", text: "Format 2 wählt einen in Kit eingebauten Modultyp aus. Der Speedtest misst HTTP-Geschwindigkeit, die Stoppuhr Zeit und Runden. Eigene Varianten kannst du über „Natives Modul konfigurieren“ einstellen."),
            HelpSection(title: "Grenzen", text: "JSON ist eine deklarative Beschreibung, kein heruntergeladener ausführbarer Code. Neue native Fähigkeiten benötigen ein Kit-Update.")
        ]),
        HelpArticle(title: "Datenschutz & Probleme", icon: "lock.shield", summary: "Netzwerk, Fehler und Voraussetzungen", sections: [
            HelpSection(title: "Offline und Netzwerk", text: "Kit speichert Skills, Ordner und Aufrufstatistik lokal. Nur explizite GitHub-Importe und Speedtests verwenden Netzwerk. GitHub bzw. Cloudflare sehen dabei deine IP-Adresse. Das Teilen-Menü kann je nach Ziel synchronisieren."),
            HelpSection(title: "Prüfung fehlgeschlagen", text: "Kontrolliere Formatversion, Pflichtfelder, eindeutige IDs und Platzhalter. Unbekannte Operationen werden abgelehnt. Korrigiere die Datei und prüfe sie erneut."),
            HelpSection(title: "SDK", text: "iPadOS 26 oder neuer und Swift Playgrounds mit iOS-26-SDK sind erforderlich. Der GitHub-Compilercheck prüft den Swift-Code, ersetzt aber keinen Gerätetest.")
        ])
    ]
}

private struct WikiArticleView: View {
    let article: HelpArticle
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(article.summary).font(.title3).foregroundStyle(.secondary)
                ForEach(article.sections) { section in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(section.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        Text(section.text).font(.body).textSelection(.enabled)
                        if let code = section.code { CopyResult(value: code) }
                    }
                    .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                }
            }.padding(20).frame(maxWidth: 680).frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(article.title)
    }
}
