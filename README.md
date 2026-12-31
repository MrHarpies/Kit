# Kit · Native Swift Utilities

Deutschsprachige, modulare Utility-App für iPad und iPhone – mit SwiftUI, Liquid Glass und installierbaren, deklarativen Skills.

## Wiki

[Kit-Handbuch im Repository](Wiki/Home.md) · In der App unter **Einstellungen → Hilfe & Wiki** vollständig offline verfügbar.

## Start

1. ZIP in der Dateien-App sichern und entpacken.
2. Paket **Kit.swiftpm** auswählen und in Apple Swift Playground öffnen (gegebenenfalls über Teilen → Swift Playground oder den Dateiimport in der App).
3. Projekt öffnen und ▶ ausführen. Beim ersten Dokumentenscan ist eine Kamera-Freigabe erforderlich.
4. Über „Datei teilen“ Exporte verschicken oder „In Dateien sichern“.

### Voraussetzungen

- iPadOS 26 / iOS 26, Swift Playground mit iOS-26-SDK.
- Alternativ Xcode 26 oder neuer auf dem Mac mit iOS-26-SDK; App Playground öffnen.
- AppleProductTypes ist ein App-Playground-Manifest, kein gewöhnliches SwiftPM-Kommandozeilenprogramm.
- Swift-tools-version 5.9 bezeichnet den Manifest-/Sprachmodus, nicht das SDK. Ein älteres SDK kennt Liquid Glass nicht.
- Keine externen Pakete, kein Konto. GitHub-Importe und der optionale Internet-Speedtest benötigen eine ausdrücklich gestartete Netzwerkverbindung. Kein signiertes IPA und keine App-Store-Veröffentlichung.
- Die konkrete SDK-Version in deiner Swift-Playground-App kann erst am Gerät geprüft werden.

## Werkzeuge

| Werkzeug | Funktion |
|---|---|
| Kalender | ICS, lokal oder UTC, ganztägig, Wiederholung, Anzahl, Erinnerung |
| QR | Text, HTTP(S), WLAN, vCard, PNG mit Ruhezone |
| Kontakt | VCF 3.0 mit Name, Organisation, Telefon, Mail, Website |
| PDF | Zusammenführen, Reihenfolge, Seitenbereich, Einzelseiten als ZIP, drehen, Bilder auf A4 |
| Bilder | JPEG, PNG, HEIC; Kantenlänge und Qualität |
| Metadaten | ImageIO-Eigenschaften lesen, neu gerendertes Bild ohne ursprüngliche GPS/EXIF/IPTC-Daten |
| Text | Zeichen, Wörter, Zeilen, Groß-/Kleinschreibung, Leerraum, Sortierung, positionsbasierter Vergleich |
| Passwort | Zufallszeichen, Länge und Gruppen, Wisch-Enthüllung und lokale Zwischenablage mit Ablaufzeit |
| Farben | HEX/RGB/HSL, Tonpalette, WCAG-Kontrast |
| Einheiten | Länge, Fläche, Gewicht, Volumen, Temperatur und Datenmengen |
| Entwicklung | JSON formatieren/minifizieren, Base64-UTF-8, SHA-256/SHA-512, URL-Encoding, UUID |
| ZIP | ZIP32 mit DEFLATE (oder stored), Entpacken, CRC, Grenzen und Pfadprüfung |
| Datum & Zeit | Kalendertage, Stunden, Unix-Sekunden/Millisekunden, Zeitzonen |
| Scanner | VisionKit-Kamera, Bilder, lokale Vision-Texterkennung, PDF oder TXT |
| Skills | Lokale JSON-Datei oder GitHub-Link, Prüfung, Installation, Ausführung, Vorlagen und visueller Editor |

## Verwaltung (Version 1.4)

Ein Zahnrad oben rechts öffnet die Einstellungen. Unter „Skills verwalten“ kannst du Skills importieren, aus Vorlagen oder visuell erstellen, bearbeiten und löschen. Der große Einstieg „Skill hinzufügen“ führt zur Quellenauswahl. Die Installation bleibt in einem Fenster: Bearbeiten → Prüfen → Installieren → Ergebnis. Öffentliche GitHub-Ordner und mehrere lokale Dateien (maximal 30) werden einzeln geprüft und können gesammelt installiert werden. Neue optionale Vorlagen: Rabattrechner, Rechnung teilen (inklusive Trinkgeld) und Markdown-Checkliste. Eigene Skills erscheinen unmittelbar in der Seitenleiste, Übersicht und Suche; Favoriten und Verlauf unterstützen sie ebenfalls. Unter „Integrierte Werkzeuge“ kannst du fest eingebauten Swift-Code nicht löschen, aber die Werkzeuge ausblenden und wiederherstellen. Die lokale Nutzungsstatistik zählt Öffnungen seit Version 1.1 und kann zurückgesetzt werden. Sie speichert keine Eingabe- oder Ergebniswerte.

Passwörter bleiben nach der Generierung verdeckt, bis du horizontal wischst oder die barrierefreie Anzeigetaste nutzt. Du kannst sie wieder verbergen; beim Verlassen der aktiven App werden sie verdeckt. Der QR-Code bleibt unverändert.

## 100 zusätzliche Skills (1.3)

Der [Skill-Katalog](Skill-Katalog/README.md) umfasst genau 100 zusätzliche, optionale JSON-Workflows in zehn Kategorien. In der App unter **Einstellungen → Skill-Katalog** oder **Skills verwalten → Skill-Katalog** suchen, einzeln bearbeiten/installieren oder eine Kategorie gesammelt auswählen. Jeder Skill hat ein konkretes Beispiel mit überprüfbarem Resultat. Kein zusätzlicher Netzwerkzugriff. Bis zu 250 installierte Skills.

Eigene Skill-Ordner sind in der Sidebar und der Übersicht sichtbar; in Einstellungen entstehen und verwalten sich Ordner, ohne Skills zu löschen. Die Suche liegt auf dem iPad in der Sidebar; auf kleinen Geräten im Werkzeugbereich. Die Stoppuhr hat ein Zifferblatt mit Zwischenzeit, Rundenübersicht, schnellster und langsamster Runde.

## Native Skill-Module (Format 2)

Neben den beliebig konfigurierbaren Formular-Workflows aus Format 1 unterstützt Kit installierbare, typisierte Modul-Manifeste. Die native Oberfläche und Funktion sind in der App kompiliert. Zwei Beispiele: **Internet-Speedtest** (Download, optional Upload, HTTP-Latenz und Schwankung, Abbruch, Ergebnis teilen) und **Stoppuhr** (Runden). Beide liegen als JSON im Ordner Skill-Vorlagen und sind direkt in der App installierbar. Über „Natives Modul konfigurieren“ lassen sich eigene Varianten ohne Code erstellen.

Der Speedtest ist eine bewusst gestartete Ausnahme zum Offline-Prinzip: Er kontaktiert die dokumentierten Cloudflare-Messendpunkte, sendet ausschließlich Testdaten, und der Server erhält deine IP-Adresse. Schnell ca. 2–3 MB, ausführlich ca. 20–25 MB plus HTTP/TLS-Overhead. Kein Tracking durch Kit. Die Werte sind HTTP-Schätzungen, keine garantierte Leitungsrate. Mobilfunk ist standardmäßig aus. Endpunkte: https://github.com/cloudflare/speedtest/blob/main/README.md. Kein externes SDK.

Weitere native Modultypen werden in Swift hinzugefügt und in einer neuen App-Version freigegeben. Ein JSON-Manifest darf keinen fremden Swift- oder JavaScript-Code ausführen.

## Design

Native NavigationSplitView auf breiten Geräten, TabView auf kompakten Geräten. SF Symbols, Systemfarben, SwiftUI-Formulare, Dark Mode, adaptive Schrift und native Menü-/Picker-/Teilen-Oberflächen. Echte iOS-26-Materialien mit GlassEffectContainer, glassEffect(.regular.interactive()), .glass und .glassProminent. Inhaltsflächen bleiben matt und ruhig. Gezielte SF-Symbol-Effekte, federnde Druckeffekte, Haptik und Ergebnisübergänge reagieren auf Interaktionen. Keine Endlosanimationen. Bei wesentlichen Icon-Effekten und Druckanimationen wird Reduce Motion berücksichtigt; die Systemanimationen/Picker und einzelne Spring-Übergänge verbleiben und sollten am Gerät überprüft werden. Eigenständiges Design; keine Kopie einer einzelnen Apple-App. Das App-Icon ist das App-Playground-Platzhaltersymbol Stern.

Offizielle Referenzen:
- https://developer.apple.com/design/human-interface-guidelines/materials
- https://developer.apple.com/design/human-interface-guidelines/motion
- https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views
- https://developer.apple.com/documentation/compression/compression_zlib

## Datenschutz

Nur Favoriten, zuletzt geöffnete Werkzeuge und installierte Skill-Definitionen werden in den lokalen App-Einstellungen gespeichert. Inhaltseingaben bleiben in der jeweiligen Ansicht. Exporte liegen temporär bereit; beim Start werden über einen Tag alte Exportordner entfernt, sofern das Dateisystem die Erstellungszeit liefert. Keine Telemetrie, keine Analyse-SDKs, kein eigener Server.

Absichtliche Netzwerkfunktionen: der bestätigte GitHub-Import (einzelne JSON-Datei oder direkter Ordnerinhalt) und der ausdrücklich gestartete Speedtest. Kein automatischer Abruf, keine Redirects, keine privaten Repos oder Konten. GitHub bzw. Cloudflare erhalten die üblichen Verbindungsdaten. Alle übrigen Skills laufen offline. Teilen-Menü und gewählte Dateianbieter können unabhängig von Kit synchronisieren; wähle für rein lokale Exporte einen lokalen Dateispeicher.

## Wichtige Einschränkungen

- Nicht kompiliert oder auf iPad ausgeführt: Der Erstellungsrechner hat kein Swift-/Apple-SDK und keinen iOS-Simulator. Quelltext und JSON-Formate wurden statisch überprüft, nicht Swift-Code ausgeführt.
- PDF, Bild- und ZIP-Verarbeitung ist für kleine bis mittelgroße Dateien gedacht; große Dateien können beim synchronen Verarbeiten kurz die Oberfläche blockieren.
- ZIP: kein ZIP64, kein Passwortschutz, keine mehrteiligen Archive, keine Wiederherstellung von Verzeichnisstrukturen. UTF-8-Dateinamen; entpackte Einträge separat. Auf Gerät testen.
- Bildmetadaten: Ausgabe ist neu kodiert, kein verlustfreies Editieren einzelner Tags; Animationen/Mehrbilddateien werden nicht als Mehrbild erhalten. HEIC hängt von der System-Unterstützung ab.
- PDF: Formulare, Lesezeichen und digitale Signaturen sind nach Änderungen nicht garantiert erhalten. Gesperrte PDFs werden abgewiesen.
- ICS: Export eines Termins bzw. einer Serie je Vorgang; kein Kalender-Synchronisationsservice. Floating-Zeit oder UTC, keine eingebetteten VTIMEZONE-Definitionen. Apple Kalender, Outlook und Google Kalender praktisch testen.
- QR WLAN: WPA/WPA2, WEP und offen; QR-Inhalt kann sensible Zugangsdaten enthalten.
- OCR: Lesbarkeit/Sprachsupport abhängig von Vision und Scanqualität. Scanner nur auf unterstützten Geräten.
- Textvergleich ist positionsbasiert, kein vollständiger Diff-Algorithmus.
- Skills führen keine heruntergeladenen Programme aus. Für neue Systemfähigkeiten muss die native Engine erweitert werden.
- Drag & Drop, eigene Tastaturkürzel und benutzerdefinierte Übergangsillustrationen aus früheren Designideen sind nicht separat implementiert. Die Plattform liefert übliches Navigations- und Eingabeverhalten.

Siehe SKILLS.md für Erweiterungen und TESTPLAN.md für Gerätetests.

## Native Bedienung (1.4)

Systemsuche mit nativer Toolbar-Platzierung, verschachtelte Sidebar-Ordner mit Drag & Drop und Kontextmenüs, native Navigation in kompakten Fenstern, neu gestaltetes Offline-Wiki und vereinfachter Installationsabschluss. Details: [UX-Review](UX-REVIEW.md) und [Gerätetestplan](TESTPLAN.md).
