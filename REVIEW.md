# Review-Protokoll

## Meilenstein 1: v0.1-core

Commit b82e975. Native Shell, 14 Utilities, Dateifreigabe und lokale Speicherung.
- Statische Prüfung: alle Swift-Dateien auf Klammer-/Stringstruktur und Konfliktmarker; 14 deklarierte Werkzeuge geprüft.
- Statische Durchsicht der Apple-API-Verwendung anhand Dokumentation; Dateiinhalte und Größen begrenzt, Archivpfad-/CRC-Prüfung, sichere Zeichenauswahl, lokale OCR.
- Kein Swift-Build/Simulator/Device-Test verfügbar. Offene Punkte: TESTPLAN.md.

## Meilenstein 2: v0.2-skills

Commit d5f16a6. JSON-Engine, opt-in HTTPS-GitHub-Download, visuelle Erstellung, drei integrierte und fünf beigelegte Vorlagen.
- Statische Prüfung: 15 Werkzeuge, alle Swift-Dateien, alle fünf JSON-Vorlagen und Platzhalterreferenzen.
- Unabhängige Python-Referenztests für Preisberechnung, CSV-Quoting und JSON-Escaping erfolgreich. Das sind keine Tests der Swift-Engine.
- Review: nur feste Operationen, begrenzte Eingabe-/Ausgabelänge, kein fremder ausführbarer Code, HTTPS-GitHub-Host, keine Redirects, explizite Installationsvorschau.
- Offline-Import, echter GitHub-Abruf und Installation auf iOS noch nicht ausgeführt.

## Meilenstein 3: Dokumentation und Übergabe

- README, SKILLS, TESTPLAN, Entwicklungsablauf und statischer CI-Workflow ergänzt.
- Vollständige statische Prüfung vor Commit erneut ausführen.
- Git-Bundle und Liefer-ZIP nach dem letzten Commit verifizieren.
- Git-Bundle und ZIP wurden lokal verifiziert.
- GitHub-Übertragung nach erfolgreicher Connector-Freigabe: siehe unten.

Für künftige Änderungen dieses Protokoll fortschreiben.

## GitHub-Übertragung

Alle drei geprüften Datei-Bäume wurden unverändert auf das private Repository MrHarpies/Kit übertragen. Die Git-Tree-SHAs stimmten jeweils exakt mit den lokalen Meilensteinen überein. Wegen des initialen GitHub-Commits unterscheiden sich die Commit-SHAs von den lokalen Originalen im Bundle.

| Meilenstein | GitHub-Commit | Wiederherstellungs-Branch |
|---|---|---|
| v0.1-core | 64bc0c472452325f3a7e29849c53b21b08c849fd | milestone/v0.1-core |
| v0.2-skills | ffdebed19a90c20e96c1bcfe9e5686f40c1aec51 | milestone/v0.2-skills |
| v0.3-review | 5a286ef2106368e4e387bdb19138dc2145d6d6ec | milestone/v0.3-review |

Die GitHub-Actions-Prüfung wurde gestartet. Ein erfolgreicher CI-Lauf ist kein Ersatz für Swift-Kompilierung, Geräte- und Bedienbarkeitstests.

## Fix: Swift-Playground-Compiler-Timeout (KitApp.swift)

- Gemeldeter Fehler: SwiftUI-ScrollView der Werkzeugübersicht ist zu komplex für den Typechecker (Zeile 211 im früheren Stand).
- Bibliothek, Highlights, Favoriten-Grid, Gruppen und Zeilen in getrennte View-Typen aufgeteilt; Filterung und Gruppierung explizit typisiert, Standardhintergrund als konkrete Systemfarbe festgelegt. Navigation, Favoriten, Suche und Design beibehalten.
- Lokale statische Prüfung und git diff --check erfolgreich. Neuer optionaler iOS-Compiler-Workflow mit Apple-SDK (initial einmal automatisch, danach manuell). iOS-Compilercheck erfolgreich (GitHub Actions Run 52992715091, alle Swift-Quelldateien gegen iOS-26-Simulator-SDK typgeprüft); statische Prüfung ebenfalls erfolgreich (Run 52992715043). Fix-Commit 46098bcab55d7927a88b11bd80c8afea002e86a1. App-Playground-Paketbuild, Ausführung und visuelle Kontrolle auf dem iPad weiterhin offen.

## 1.1 – Navigation, Skill-Lebenszyklus und Einstellungen

- Screenshot-Review: überlagerndes Einstellungszahnrad aus der Sidebar entfernt. Gemeinsame Werkzeugidentität für native und installierte Skills; Auswahl über dieselbe adaptive Navigation, kein blockierendes Runner-Sheet auf dem iPad.
- Skill-Verwaltung in Einstellungen; native Werkzeuge ein-/ausblendbar, JSON-Skills bearbeitbar/löschbar, Vorlagen ausblendbar. Eine Installationsansicht mit Validierung, Vorschau, Fortschritt, Ergebnis und Wiederholung ohne Verlust der Eingabe.
- Lokale Statistik zählt Werkzeugaufrufe, nicht Eingaben/Ergebnisse.
- Statisches Review: scripts/review.py erfolgreich; iOS-SDK-Quelltypprüfung per Actions bei Swift-Änderungen vorgesehen. UI-, Laufzeit- und Device-Tests bleiben offen.


## 1.1 – Passwort-Interaktion und Übergabe

- Verdeckte Passwörter mit horizontaler, interaktiver Enthüllung und alternativem Anzeigen-Button; bei neuem Passwort und inaktiver Szene erneut verdeckt. Keine Klartext-Ansicht im verdeckten Zustand. Bestehende lokale Zwischenablage mit Ablaufzeit beibehalten; QR-Tool unverändert.
- Review: Zustandswechsel, Rücksetzung, Reduce Motion, VoiceOver-Alternative und unveränderte Zufallserzeugung statisch überprüft. Statische Prüfroutine erfolgreich. Bedienung, Haptik, Datenschutz der App-Umschalter-Vorschau und visuelle Ergebnisse am iPad bleiben zu testen.
- Dokumentation und Regressionstestplan aktualisiert.

Die erste 1.1-Änderung (bfa2a0170dc822450029e5365504fd539db455d0) hat beide GitHub-Actions-Prüfungen bestanden: statisches Review (52995845390) und echte Swift-Quelltypprüfung mit iOS-26-Simulator-SDK (52995845302). Kein vollständiger Paketbuild oder Gerätetest.

## 1.1 – Optionale kleine Utilities

- Rabattrechner, Rechnung teilen und Markdown-Checkliste als integrierte, optionale JSON-Vorlagen. Keine neue native Systemberechtigung, keine Netzwerkverbindung für deren Verwendung. Neue unabhängige Referenztests für Rabatt und Rechnungsteilung erfolgreich; tatsächliche Ausführung der Swift-Engine am Gerät noch offen.

Passwort-Commit f9075f05eeb7f0ee4c1e57d740ff034a73952be7: statisches GitHub-Review (52996066161) und iOS-SDK-Quelltypprüfung (52996066141) erfolgreich.

Nachreview: Bei Änderung eines gerade geöffneten JSON-Skills wird dessen Formular anhand der vollständigen Definition neu aufgebaut, um alte Eingaben und Exporte nicht weiterzuverwenden. Neue Vorlagensymbole in die bestehende Symbol-Allowlist übernommen.

Vorlagen-Commit 20a0f7013173c2491dec1191cec81d3419c79144: statisches GitHub-Review (52996233686) und iOS-SDK-Quelltypprüfung (52996233757) erfolgreich.

## 1.2 – Einstieg in die Skill-Installation

- Screenshot-Review: die Breite der Fertig-/Fehler-Taste wird nun im Button-Label statt außerhalb des Glass-Stils gesetzt. Große Trefferflächen, dynamische Schrift und geführte Quellenauswahl; Link- und Dateiauswahl im Installationsfenster.
- Private oder mit Zugangsdaten/Queryparametern versehene Links werden abgewiesen; keine Zugangsdaten gespeichert oder weitergegeben. Import nur nach explizitem Weiter.
- Statisches Review erfolgreich; Geräteprüfung insbesondere Button-Breite, kleine Fenster, VoiceOver und Abbruch der Netzwerkabfrage offen.

Einstieg-Commit a882b62d0dfb3b3c93e58c8038b36de38179fdce: statisches Review (52998098819), iOS-26-Quelltypprüfung (52998099014) erfolgreich.

## 1.2 – Mehrfachimport

- Öffentliche GitHub-Ordnerlinks und Repository-Wurzeln über GitHub Contents API, maximal 30 direkte JSON-Dateien, je maximal 64 KB; Unterordner werden nicht durchlaufen. Lokale Mehrfachauswahl ebenfalls möglich. Alle Dateien werden vor Speicherung geprüft, doppelte IDs im Batch ausgeschlossen und einzelne Fehler angezeigt.
- Vorhandene Installationen sind zunächst abgewählt; explizite Auswahl erlaubt Updates. Batch wird erst nach komplett erfolgreicher Verarbeitung geschrieben. Netzwerk und Dateigrößen begrenzt, Weiterleitungen abgelehnt. Statische Prüfung erfolgreich; tatsächlicher GitHub-API-Import, Dateiauswahl und UI-Gerätetest offen.

Mehrfachimport-Commit c0b8cd35329ab30a5d525618a8a883595a3c6f4d: statisches Review (52998352637), iOS-26-Quelltypprüfung (52998352622) erfolgreich.

## 1.2 – Native Modularchitektur

- Abwärtskompatible v2-Manifest-Auswahl über eine typisierte Allowlist. Stoppuhr und Speedtest als optionale Beispiele, keine neu geladenen ausführbaren Programme. Native SwiftUI-Oberflächen, offen sichtbare Netzwerkfähigkeit.
- Speedtest: ausdrücklicher Start, feste dokumentierte Cloudflare-Endpunkte, begrenzte Nutzdaten, HTTP-Antwortzeit statt ICMP-Ping, Upload optional, Mobilfunk standardmäßig deaktiviert, temporäre Daten und Abbruch bei Wechsel/Background. Kein Konto und keine App-Telemetrie; Cloudflare sieht IP-Adresse.
- Statische Referenztests für v1/v2 und Mbit/s-Umrechnung; echte Netzwerkentfernung, Genauigkeit, Download-/Upload-Laufzeit und Geräte-UI nicht ausgeführt. Apple-SDK-Typprüfung über GitHub Actions vorgesehen.


Modul-Commit 9f50a24f466a379e33dbc45376a1b3d839645e45: statisches Review (52998921234), iOS-26-Quelltypprüfung (52998921216) erfolgreich.

## 1.2 – Abschlussreview

- Visuelle Konfiguration der beiden Modultypen mit gemeinsamem Prüfen/Installieren-Ablauf; Zurück zur Quellenauswahl; Speedtest mit animiertem, klar als Messphase gekennzeichnetem Fortschrittsring und numerischem Ergebnis. Kein vorgetäuschter Live-Durchsatz.
- Datenschutzbeschreibung und Dokumentation durchgehend auf expliziten GitHub-Import und Speedtest angepasst. Statische Prüfroutine erfolgreich. Vollständiger Build, UI, externer Dienst und echte Messwerte bleiben am iPad zu überprüfen.

## 1.3 – Navigation, Ordner und Stoppuhr

- Werkzeug-Suche sitzt auf regulären iPad-Layouts in der Sidebar und filtert native und eigene Skills, auch bei geöffnetem Werkzeug. Kompakte Geräte behalten die native Suche im Werkzeugbereich.
- Eigene Skill-Ordner lokal gespeichert: erstellen, umbenennen, zuordnen, verschieben und löschen ohne Skill-Verlust. Ordner in Übersicht/Sidebar, Favoriten und Verlauf verwenden weiterhin dieselben Skill-IDs. Ein Skill maximal in einem Ordner, keine Verschachtelung.
- Stoppuhr mit Zifferblatt, adaptiven Glass-Bedienelementen, Zwischen- und Gesamtzeit, schnellster/langsamster Runde und monotonic clock. Statische Prüfroutine bestanden; echte Bedienbarkeit, kleine Fenster, VoiceOver und Laufzeit am iPad offen.

## 1.3 – Wiki und Offline-Hilfe

- Versioniertes Repository-Wiki mit verlinkten Kapiteln, Anleitung, Beispielmanifest, Import, Ordnern, nativen Modulen und Datenschutz/Fehlerbehebung. Die Offline-Hilfe in der App ist durchsuchbar und bietet kopierbare JSON-Beispiele.
- Statisches Review erfolgreich; Geräteprüfung Navigation, Suchfunktion und Kopieren offen.

Navigation-Commit f54dd275c348f20df2cc9bd22d99881ac8929437: statisches Review (53001338554), iOS-26-Quelltypprüfung (53001338633) erfolgreich.


Wiki-Commit 0c07e57c0419a2b069c46f4671062bacd72fe22f: statisches Review (53001640747), iOS-26-Quelltypprüfung (53001640780) erfolgreich.

## 1.3 – Skill-Katalog

- 100 tatsächlich implementierte und kuratierte deklarative Workflows in 10 Kategorien, jeder mit Beispielwert und Erwartungswert. Alle Manifestdateien und der eingebettete App-Katalog werden reproduzierbar generiert. Suchbarer Katalog, einzelne Installation oder Auswahl je Kategorie, 250 lokale Installationen möglich.
- Zusätzliche begrenzte Text-, Zahlen- und Kodierungsoperationen, keine Netzfunktionen, keine fremde Codeausführung. Statische Prüfroutine und unabhängige Referenztests für alle 100 erfolgreich; Manifestparität zwischen Repo und eingebettetem Katalog erfolgreich. Neue CI-Stufe führt den echten Swift-Engine-Code und Ordnerzustände auf macOS aus. iPad-Benutzertests offen.

Katalog-Commit d6df647e498b7bb63d8ca91aa0112655256084ea: statisches Review (53002655376), iOS-26-Quelltypprüfung und echte Ausführung der Swift-Engine/Folders-Tests auf macOS (53002655294, Job 164112466469) erfolgreich. Alle 100 Beispielausgaben, Speicherung von 100 Skills, Ordnerbewegung/Bereinigung sowie Null-Divisor wurden tatsächlich ausgeführt.

## 1.3 – Randfall-Review

- Dezimalstunden werden zunächst auf ganze Gesamtminuten gerundet; Sekunden werden vor Zerlegung gerundet, sodass 59,9 Sekunden korrekt zur nächsten Minute übergehen. Windows-CRLF wird vor Zeilenoperationen vereinheitlicht. Stoppuhr-Visualisierung pausiert bei gestoppter Uhr, statt unnötig weiter zu aktualisieren.
- Referenzprüfungen erfolgreich, zusätzliche echte Swift-Regressionstests für die drei Randfälle. 

## 1.4 – Native Suche, Sidebar-Interaktion und Installer

- Apple HIG „Searching“ und SwiftUI-Dokumentation zu SearchFieldPlacement.sidebar und ToolbarDefaultItemKind.search geprüft. Selbstgebautes Textfeld entfernt; NavigationSplitView nutzt die native Suche im Sidebar-Kontext und DefaultToolbarItem für die untere Werkzeugleiste. System passt Darstellung an Fenster und SDK an; tatsächliche Position am iPad offen.
- Sidebar-Ordner direkt mit nativen Kontextmenüs, DisclosureGroup, Drag-and-drop und EditMode organisierbar. Native Reihenfolge und Gruppierung sind getrennte Modi; Drag auf Skill gruppiert zwei Skills, Drag auf Ordner verschiebt Inhalt, Ordner auf Ordner verschachtelt bis fünf Ebenen. Zyklusverhinderung, lokale Reihenfolge, Klappzustand und alte Ordnerdaten beibehalten, Löschen verschiebt Inhalte eine Ebene nach oben.
- Installationsabschluss: kein überflüssiger Fortschrittsbalken mehr; Ergebnis-Haken und Fertig-Taste bleiben. Fehleransicht hat Fehlergrund und Wiederholung ohne Balken.
- Statisches Review erfolgreich; zusätzliche Swift-Datenmodelltests für Migrationsdaten, Gruppierung, verschachteltes Löschen, Zyklus und Reihenfolge. Gesten, native Suchposition und Layout müssen auf dem iPad tatsächlich bedient werden.

### 1.4 – visuelles Wiki und Navigationsreview
- Offline-Wiki mit originalen lokalen Illustrationen, auslaufenden Farbflächen, nativer Suche, großzügiger Typografie und kopierbaren Beispielen.
- Kompakte Werkzeugnavigation auf NavigationStack umgestellt; Ordnerpfade disambiguieren, Suchzustand und Reihenfolge entkoppeln; ungültige Zielordner werden abgelehnt.
- UX-Audit, Dokumentation und Gerätetestplan ergänzt. SDK-Build und Laufzeittests über CI; visuelle iPad-Prüfung bleibt offen.
