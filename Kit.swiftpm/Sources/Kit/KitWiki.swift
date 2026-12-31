import SwiftUI

private struct HelpArticle: Identifiable {
    let title: String
    let icon: String
    let summary: String
    let sections: [HelpSection]
    var id: String { title }
    var tint: Color {
        switch icon {
        case "sparkles": .blue
        case "square.and.pencil": .indigo
        case "square.and.arrow.down": .teal
        case "folder": .orange
        case "square.grid.3x3": .purple
        case "slider.horizontal.3": .pink
        default: .green
        }
    }
    var companion: String {
        switch icon {
        case "sparkles": "checkmark.circle.fill"
        case "square.and.pencil": "curlybraces"
        case "square.and.arrow.down": "doc.badge.arrow.up"
        case "folder": "square.stack.3d.up"
        case "square.grid.3x3": "puzzlepiece.extension"
        case "slider.horizontal.3": "speedometer"
        default: "checkmark.shield"
        }
    }
}
private struct HelpSection: Identifiable {
    let title: String
    let text: String
    enum Target: String {
        case local = "Dateien auswählen", add = "Skill hinzufügen", manage = "Skills verwalten", visual = "Editor öffnen"
        case json = "Beispiel im Editor öffnen", file = "GitHub-Datei importieren", folder = "GitHub-Ordner importieren"
        case folders = "Skill-Ordner öffnen", catalog = "Skill-Katalog öffnen", module = "Natives Modul konfigurieren"
    }
    var target: Target? = nil
    var code: String? = nil
    var id: String { title }
}

struct KitWikiView: View {
    @State private var search = ""
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private var results: [HelpArticle] {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty ? Self.articles : Self.articles.filter {
            ($0.title + " " + $0.summary + " " + $0.sections.map { $0.title + " " + $0.text }.joined(separator: " ")).localizedStandardContains(term)
        }
    }

    private var searching: Bool { !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if searching {
                    if results.isEmpty { ContentUnavailableView.search(text: search) }
                    else { chapterList(results) }
                } else {
                    introduction
                    if let first = results.first {
                        NavigationLink { WikiArticleView(article: first) } label: {
                            WikiFeatureCard(article: first, prominent: true)
                        }.buttonStyle(.plain)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Skills entdecken & erstellen").font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: dynamicTypeSize.isAccessibilitySize ? [GridItem(.flexible())] : [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 14) {
                            ForEach(Array(results.dropFirst().prefix(2))) { article in
                                NavigationLink { WikiArticleView(article: article) } label: {
                                    WikiFeatureCard(article: article, prominent: false)
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Weitere Hilfethemen").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        chapterList(Array(results.dropFirst(3)))
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Hilfe & Wiki")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Handbuch durchsuchen")
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Deine Werkzeugkiste").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Text("Lerne Kit kennen, erstelle eigene Skills und organisiere alles an einem Ort.")
                .font(.body).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chapterList(_ articles: [HelpArticle]) -> some View {
        VStack(spacing: 0) {
            ForEach(articles) { article in
                NavigationLink { WikiArticleView(article: article) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: article.icon)
                            .font(.title3.weight(.medium))
                            .foregroundStyle(article.tint)
                            .frame(width: 42, height: 42)
                            .background(article.tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 13))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(article.title).font(.headline).foregroundStyle(.primary)
                            Text(article.summary).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary).accessibilityHidden(true)
                    }
                    .padding(14).contentShape(Rectangle())
                }.buttonStyle(.plain)
                if article.id != articles.last?.id { Divider().padding(.leading, 70) }
            }
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private static let articles: [HelpArticle] = [
        HelpArticle(title: "Erste Schritte", icon: "sparkles", summary: "Deine Werkzeugkiste kennenlernen", sections: [
            HelpSection(title: "Skill hinzufügen", text: "Öffne das Zahnrad → Skills verwalten → Skill hinzufügen. Wähle eine Quelle, prüfe die Definition und installiere sie. Der Skill erscheint dann in deiner Werkzeugübersicht.", target: .add),
            HelpSection(title: "Werkzeuge finden", text: "Auf dem iPad suchst du mit der nativen Suchleiste in der Seitenleiste. Die Position passt sich an das aktuelle Fenster an. Auf kompakten Geräten befindet sich die Suche im Werkzeugbereich. Favoriten und Verlauf helfen dir beim Wiederfinden.")
        ]),
        HelpArticle(title: "Eigene Skills erstellen", icon: "square.and.pencil", summary: "Visueller Editor und JSON-Format", sections: [
            HelpSection(title: "Ohne Code", text: "Wähle „Eigenen Skill erstellen“, gib Name und Beschreibung an und füge Eingabefelder hinzu. Jeder Feldschlüssel kann in der Ausgabe mit doppelten geschweiften Klammern verwendet werden, etwa {{titel}}.", target: .visual),
            HelpSection(title: "Ein JSON-Beispiel", text: "Dieses Manifest beschreibt einen einfachen lokalen Notizexport. Kopiere es und passe Titel und ID an.", target: .json, code: #"""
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
            HelpSection(title: "Bearbeiten", text: "Öffne das Menü eines installierten Skills. Bei Bearbeitung muss die ID gleich bleiben. Geänderte Definitionen werden erst nach deiner Bestätigung installiert.", target: .manage)
        ]),
        HelpArticle(title: "Import und Sammelimport", icon: "square.and.arrow.down", summary: "GitHub und lokale Dateien", sections: [
            HelpSection(title: "GitHub-Datei", text: "Kopiere den öffentlichen HTTPS-Blob- oder Raw-Link zu einer JSON-Datei. Token, private Links und Weiterleitungen werden nicht verarbeitet. Private Dateien kannst du herunterladen und lokal importieren.", target: .file),
            HelpSection(title: "GitHub-Ordner", text: "Nutze einen öffentlichen Repository- oder Ordnerlink. Kit prüft bis zu 30 direkte JSON-Dateien (je maximal 64 KB). Unterordner werden nicht durchlaufen. Wähle die kompatiblen Skills aus; Updates sind zunächst abgewählt.", target: .folder),
            HelpSection(title: "Lokale Dateien", text: "Wähle in der Dateien-App eine oder mehrere JSON-Dateien. Die Prüfung zeigt fehlerhafte Definitionen und doppelte IDs an.", target: .local)
        ]),
        HelpArticle(title: "Skill-Ordner", icon: "folder", summary: "Eigene Skills organisieren", sections: [
            HelpSection(title: "Ordner erstellen", text: "Halte in der Seitenleiste einen Ordner gedrückt, um ihn umzubenennen oder einen Unterordner anzulegen. Ziehe einen Skill auf einen anderen Skill, um einen Ordner zu erzeugen, oder auf einen Ordner, um ihn zu verschieben. Über das Menü „Reihenfolge bearbeiten“ erscheinen die nativen Verschiebegriffe.", target: .folders),
            HelpSection(title: "Ordner verwalten", text: "Ordner können bis zu fünf Ebenen verschachtelt und dauerhaft auf- oder zugeklappt werden. Ziehe einen Ordner auf einen anderen, um ihn dort abzulegen. Beim Löschen bleiben Skills erhalten; Inhalte rücken eine Ebene nach oben.", target: .folders)
        ]),
        HelpArticle(title: "100 Skills entdecken", icon: "square.grid.3x3", summary: "Der integrierte Offline-Katalog", sections: [
            HelpSection(title: "Katalog öffnen", text: "Einstellungen → Skills verwalten → Skill-Katalog. Zehn Kategorien mit je zehn installierbaren Workflows stehen bereit. Suche nach Namen oder Beschreibung; ein Skill öffnet die bekannte Prüfung und Installation.", target: .catalog),
            HelpSection(title: "Sammelauswahl", text: "Öffne eine Kategorie und tippe Skills gesammelt auswählen. Bereits installierte Skills sind abgewählt. Die Katalog-Skills benötigen kein Netzwerk.", target: .catalog)
        ]),
        HelpArticle(title: "Native Module", icon: "slider.horizontal.3", summary: "Komplexe Funktionen und Format 2", sections: [
            HelpSection(title: "Native Modultypen", text: "Format 2 wählt einen in Kit eingebauten Modultyp aus. Wähle unter „Funktion“ eines von 32 Modulen, zum Beispiel die Farbpipette, den PDF-Splitter oder den Intervalltimer. Gib deiner Variante einen Namen, passe die verfügbaren Startwerte an und bestätige die Installation.", target: .module),
            HelpSection(title: "Gerätefunktionen", text: "Kamera, Mikrofon und Bewegungssensoren starten erst nach einem Tipp auf Start. Manche Geräte haben kein Barometer oder keinen Kompass. Der NFC-Leser benötigt ein unterstütztes iPhone und eine Version mit NFC-Berechtigung."),
            HelpSection(title: "Dateien und Bilder", text: "Kit erstellt Kopien. Beim Schwärzen werden markierte Stellen in ein neues PNG eingebrannt. Prüfe das Ergebnis vor dem Teilen. Beim Komprimieren eines PDFs werden Seiten zu Bildern und verlieren durchsuchbaren Text."),
            HelpSection(title: "Zeit und Zähler", text: "Projektzeiten, Countdown-Ziele, Zähler und Zeitzonen bleiben lokal gespeichert. Multitimer und Intervalltimer geben Signale nur in der geöffneten Ansicht aus."),
            HelpSection(title: "Grenzen", text: "JSON ist eine deklarative Beschreibung, kein heruntergeladener ausführbarer Code. Neue native Fähigkeiten benötigen ein Kit-Update.")
        ]),
        HelpArticle(title: "Datenschutz & Probleme", icon: "lock.shield", summary: "Netzwerk, Fehler und Voraussetzungen", sections: [
            HelpSection(title: "Offline und Netzwerk", text: "Kit speichert Skills, Ordner und Aufrufstatistik lokal. Nur explizite GitHub-Importe und Speedtests verwenden Netzwerk. GitHub bzw. Cloudflare sehen dabei deine IP-Adresse. Das Teilen-Menü kann je nach Ziel synchronisieren."),
            HelpSection(title: "Prüfung fehlgeschlagen", text: "Kontrolliere Formatversion, Pflichtfelder, eindeutige IDs und Platzhalter. Unbekannte Operationen werden abgelehnt. Korrigiere die Datei und prüfe sie erneut."),
            HelpSection(title: "SDK", text: "iPadOS 26 oder neuer und Swift Playgrounds mit iOS-26-SDK sind erforderlich. Der GitHub-Compilercheck prüft den Swift-Code, ersetzt aber keinen Gerätetest.")
        ])
    ]
}

// Original, lightweight native illustration. System background fades naturally in both color schemes.
private struct WikiArtwork: View {
    let article: HelpArticle
    let height: CGFloat

    var body: some View {
        LinearGradient(colors: [article.tint.opacity(0.30), article.tint.opacity(0.10)],
                           startPoint: .top, endPoint: .bottom)
        .overlay {
            Circle()
                .fill(article.tint.opacity(0.13))
                .frame(width: height * 1.65)
                .offset(x: height * 0.58, y: -height * 0.54)
                .blur(radius: 18)
            RoundedRectangle(cornerRadius: 23)
                .fill(.thinMaterial)
                .frame(width: height * 0.66, height: height * 0.66)
                .rotationEffect(.degrees(-11))
                .offset(x: -height * 0.34, y: height * 0.03)
                .overlay {
                    Image(systemName: article.companion)
                        .font(.system(size: height * 0.24, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(article.tint.opacity(0.8))
                        .rotationEffect(.degrees(-11))
                        .offset(x: -height * 0.34, y: height * 0.03)
                }
            RoundedRectangle(cornerRadius: 26)
                .fill(.regularMaterial)
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.24), lineWidth: 1) }
                .frame(width: height * 0.72, height: height * 0.72)
                .rotationEffect(.degrees(9))
                .offset(x: height * 0.20, y: -height * 0.05)
                .shadow(color: article.tint.opacity(0.13), radius: 16, y: 8)
                .overlay {
                    Image(systemName: article.icon)
                        .font(.system(size: height * 0.33, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(article.tint)
                        .rotationEffect(.degrees(9))
                        .offset(x: height * 0.20, y: -height * 0.05)
                }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .mask(LinearGradient(stops: [.init(color: .black, location: 0),
                                     .init(color: .black, location: 0.72),
                                     .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

private struct WikiFeatureCard: View {
    let article: HelpArticle
    let prominent: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WikiArtwork(article: article, height: prominent ? 182 : 120)
            VStack(alignment: .leading, spacing: 7) {
                Text(article.title)
                    .font(prominent ? .title2.bold() : .headline)
                    .foregroundStyle(.primary)
                Text(article.summary)
                    .font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                }.foregroundStyle(article.tint)
                .accessibilityHidden(true)
                .padding(.top, 5)
            }
            .padding(.horizontal, prominent ? 20 : 13)
            .padding(.bottom, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .contentShape(RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }
}

private struct WikiArticleView: View {
    let article: HelpArticle
    @AppStorage("kit.skills.v1") private var stored = Data()
    @State private var wizard: SkillInstallRequest?

    @ViewBuilder private func descriptionLink(_ section: HelpSection) -> some View {
        if let target = section.target {
            let label = VStack(alignment: .leading, spacing: 10) {
                Text(section.text).foregroundStyle(.primary).lineSpacing(5)
                Label(target.rawValue, systemImage: "arrow.right.circle").font(.headline).foregroundStyle(.tint)
            }.multilineTextAlignment(.leading).contentShape(Rectangle())
            Group {
                switch target {
                case .folders: NavigationLink { SkillFoldersView(stored: $stored) } label: { label }
                case .catalog: NavigationLink { SkillCatalogView(stored: $stored) } label: { label }
                case .manage: NavigationLink { SkillsTool(stored: $stored) } label: { label }
                default:
                    Button {
                        switch target {
                        case .local: wizard = SkillInstallRequest(editor: .local, chooseSource: true)
                        case .visual: wizard = SkillInstallRequest(visual: true)
                        case .json: wizard = SkillInstallRequest(json: section.code ?? "")
                        case .file: wizard = SkillInstallRequest(editor: .githubFile)
                        case .folder: wizard = SkillInstallRequest(editor: .githubFolder)
                        case .module: wizard = SkillInstallRequest(editor: .module)
                        default: wizard = SkillInstallRequest(chooseSource: true)
                        }
                    } label: { label }
                }
            }.buttonStyle(.plain)
        } else {
            Text(section.text).lineSpacing(5).textSelection(.enabled)
        }
    }

    var body: some View {
        ScrollView {
            WikiArtwork(article: article, height: 200)
                .background(alignment: .top) {
                    article.tint.opacity(0.30)
                        .frame(height: 200)
                        .offset(y: -200)
                }
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(article.title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    Text(article.summary).font(.title3).foregroundStyle(.secondary)
                }.padding(.bottom, 30)
                ForEach(article.sections) { section in
                    VStack(alignment: .leading, spacing: 13) {
                        Text(section.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        descriptionLink(section)
                        if let code = section.code {
                            CopyResult(value: code)
                                .padding(16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    .padding(.bottom, 28)
                    if section.id != article.sections.last?.id { Divider().padding(.bottom, 28) }
                }
            }.padding(.horizontal, 24).padding(.bottom, 30).frame(maxWidth: 680).frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .sheet(item: $wizard) { SkillInstallWizard(stored: $stored, request: $0) }
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationTitle(article.title).navigationBarTitleDisplayMode(.inline)
    }
}
