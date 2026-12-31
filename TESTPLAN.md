# Testplan · Kit

Status: Quellcode-Review und statische Prüfungen am Erstellungsrechner. **Keine** Swift-Kompilierung, kein Apple-SDK und kein Simulator verfügbar. Vollständiges Quellprojekt mit Implementierungen, jedoch keine auf dem iPad verifizierte Release-Version.

| Bereich | Konkreter Test | Erwartung |
|---|---|---|
| Installation | Entpacken, Kit.swiftpm öffnen und Run | App startet, kein Manifest-/SwiftUI-Fehler |
| Layout | iPad Hoch/Quer, Stage Manager kleine Fenster, iPhone | passende Sidebar/TabView, kein abgeschnittener Text |
| Bedienungshilfen | VoiceOver, große Schrift, Reduce Motion, Dunkelmodus | klare Labels, lesbare Inhalte, reduzierte Bewegungen |
| Kalender | Termin, Ganztag, mehrtägig, wöchentlich mit COUNT, Sommerzeitgrenze | ICS importierbar; kein falsches Enddatum |
| Kalender | Kommas, Umlaute, lange Titel, Zeilenumbrüche | Escape und UTF-8-Faltung korrekt |
| QR | URL und WLAN, Kontakt | native Kamera liest QR |
| VCF | Kontakt mit Umlauten | Kontakt-App importiert Name, Nummern, Mail |
| PDF | zwei PDFs plus Reihenfolge, drehen, Seiten 2–3, Einzelseiten, Bilder | richtige Seitenzahl, PDF öffnet |
| Bild | hochkant JPEG, PNG transparent, HEIC | korrekte Ausrichtung und Format |
| Metadaten | Foto mit GPS | Metadaten sichtbar, im neuen Export kein ursprüngliches GPS |
| Text | leere Eingabe, Emoji, verschiedene Zeilen | sinnvolle Statistiken und Ausgabe |
| Passwort | 20 Zeichen alle Gruppen, eine Gruppe, keine Gruppe | alle Gruppen vorhanden, Fehler bei keiner |
| Farben | #000000 und #FFFFFF | RGB/HSL plausibel, 21:1 Kontrast bei passendem Hintergrund |
| Einheiten | 1 km → 1000 m; 32 °F → 0 °C | korrekt |
| Entwicklung | SHA-256 von abc | ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad |
| ZIP | ZIP mit Text und PNG, Windows/macOS/iOS Entpacken | Archiv lesbar, CRC korrekt |
| ZIP | ZIP extern, DEFLATE, beschädigte CRC, traversal-Pfad | entpackt sicher bzw. Fehler |
| Zeit | 0 als Unix-Zeit, DST, Sekunden/Millisekunden | plausibler Zeitstempel und Zielzonenformat |
| Scanner | Kamera erlauben/ablehnen, Textfoto und PDF | native Kamera, Fehler bzw. Text/PDF |
| Skills | Vorlagen lokal importieren und installieren | Felder, Berechnung und Ausgabe passen |
| Skills | öffentliche GitHub-Raw-Datei, normale Blob-URL | Vorschau erst, dann lokale Installation |
| Skills | falsche Domain, Weiterleitung, große Datei, unbekannte Operation | abgewiesen, keine Installation |
| Skills | offline nach Installation; 9,99 × 3 | Preis 29.97 (maschinenlesbarer Dezimalpunkt), kein Netzwerk |
| Skills | visueller Editor: zwei Felder, Ausgabe, Installation | native Formulare, exportierbarer Inhalt |
| Daten | App schließen/neu öffnen, Verlauf löschen, Skill löschen | lokale Einstellungen korrekt |
| Exporte | „Datei teilen“ → in Dateien sichern | gültiger Dateiname mit Endung, Datei lässt sich öffnen |

Hinweis: Die Prüfungen der iOS-26-Design-APIs und Camera-Capability beruhen auf Apple-/Playground-Dokumentation und statischer Durchsicht. Der GitHub-Link-Import wurde nicht tatsächlich gegen eine öffentliche Skill-Datei ausgeführt. Die beigelegten JSON-Dateien können direkt offline importiert werden.


## Regressionstests Version 1.1 (am Gerät noch offen)

| Bereich | Aktion | Erwartung |
|---|---|---|
| iPad | Sidebar nach unten scrollen, verschiedene Fenstergrößen | Keine überlagernden Einstellungen; Zahnrad im Detail/Übersicht |
| Skills | Vorlage installieren, zwischen Kalender und installiertem Skill wechseln | Kein blockierendes Runner-Sheet, Skill sofort sichtbar |
| Skills | Eigene Skills suchen, favorisieren, öffnen, entfernen | Alle Listen zeigen nur verfügbare Skills |
| Skills | Fehlerhafte JSON-Eingabe prüfen, zurück, korrigieren, installieren | Rotes Kreuz mit konkretem Fehler, Eingaben bleiben; grüner Haken nach erfolgreichem Speichern |
| Skills | Skill bearbeiten, ID verändern, erneut prüfen | ID-Wechsel abgewiesen; erfolgreiches Update mit ursprünglicher ID |
| Werkzeuge | Ausblenden / Wiederherstellen | Native Einträge in allen Bibliotheksansichten ausgeblendet/wieder da |
| Statistik | Zwei Werkzeuge öffnen, App neu starten, Statistik zurücksetzen | Dauerhafte lokale Zählung und definierter Reset |
| Passwort | Generieren, wischen, anzeigen, verbergen, neu generieren, App verlassen | Kein Klartext bis zur Enthüllung; erneutes Verbergen |
| Barrierefreiheit | VoiceOver, Dynamic Type, Reduce Motion | Anzeigetaste ohne Geste nutzbar; kein zwingender Animationseffekt |

## 1.2 – neue Regressionstests (Gerät offen)

- Installer: Einstieg aus Verwaltung, vier/fünf Quelloptionen, Vollbreite Fertig und Zurück, VoiceOver und große Textgrößen, Dark/Light Mode.
- Ein Link: öffentliche Raw/Blob-Datei, falscher Host, Token im Query, ungültiges JSON, Abbruch.
- Ordner: gemischte v1/v2 JSON-Dateien und unbekannte JSON-Dokumente, Duplikat-ID, abgewählte Updates, 30-Dateien-Grenze, Unterordner werden nicht durchlaufen. Auswahl aufheben und atomare Installation.
- Lokale Dateien: 2+ JSON aus Dateien-App, beschädigte Datei einzeln ablehnen.
- Modul: v1 installiert bleibt nach Update sichtbar; v2 Speedtest/Stoppuhr importieren; unbekannter Modultyp fehlschlägt. Modulvorschau nennt Netzwerkbedarf.
- Speedtest: offline Fehlermeldung; WLAN Quick/Standard, mit und ohne Upload, Abbrechen, Wechsel des Werkzeugs während Test, Hintergrund, Mobilfunk aus/an, Ergebnis teilen. Vergleich grober Größenordnung mit unabhängiger Messung. Keine Requests beim bloßen Öffnen oder Installieren. Testdaten nie aus Benutzereingaben.
- Stoppuhr: Start/Stopp, Runde, Reset, Limit, Hintergrund-/Vordergrundwechsel; kein Netzwerk.


## 1.3 – Regressionstests

- Sidebar: Suche bei geöffnetem Tool, Suchtext löschen, zwischen Ordnern und Tools navigieren, kompakte Ansicht.
- Ordner: erstellen, doppelte/leere Namen ablehnen, umbenennen, Skills verschieben, löschen ohne Deinstallation, App neu starten, Skill löschen und Zuordnung bereinigen.
- Stoppuhr: Zeit läuft, Pause/Fortsetzen, Runde und Gesamtzeit, schnellste/langsamste, Reset, Limit, Dynamic Type und Reduce Motion.
- App-Wiki: offline navigieren, Suche, JSON-Beispiel kopieren, zurück.
- Katalog: alle zehn Kategorien sichtbar, Suchergebnis, einzelner Import, Auswahl zehn Skills, Updates abgewählt, 100 Skills installiert ohne alte Daten zu überschreiben.
- Laufzeitprüfung der eigentlichen Swift-Engine auf macOS: `python3 scripts/test_skill_engine.py`. Prüft alle 100 Anfangswerte, Manifestparität, Batch-Speicherung, Ordnerwechsel/Bereinigung und Null-Divisor. Kein Ersatz für den iPad-UI-Test.

## 1.4 – native Bedienung (Gerätetest offen)

- iPad Vollbild, Hoch-/Querformat und schmales Fenster: native Suche erreicht die Systemposition, kein doppeltes Suchfeld, Abbrechen leert die Suche, Auswahl bleibt konsistent.
- Mehrere Skills installieren: Ordner direkt in der Sidebar anlegen, Skill auf Skill und in Ordner ziehen, Ordner verschachteln, auf Abschnittstitel ziehen, native Verschiebegriffe und Kontextmenü-Reihenfolge testen. Selbst-/Zyklusablage muss scheitern, danach keine Daten verloren.
- Ordner öffnen/schließen, App neu starten, temporär mit Suchfilter öffnen, Suche verlassen; vorheriger Aufklappzustand bleibt.
- Ordner löschen und prüfen, dass alle Skills und Unterordner erhalten sind. In Einstellungen gleichnamige Ordner in unterschiedlichen Pfaden unterscheiden.
- Kompakt: Werkzeug öffnen, native Zurück-Navigation, Tab wechseln, Fenstergröße wechseln, geöffnetes Werkzeug ausblenden/löschen.
- Installer einzeln/mehrfach: Progress nur während der Vorbereitung/Installation; Abschluss mit Haken oder Fehler und vollbreitem Fertig-Button ohne grünen Abschlussbalken.
- Wiki: Light/Dark, Kontrast, große Schrift, VoiceOver, kleine Fenster, Kapitel öffnen, Suche, JSON kopieren, offline. Illustrationen dürfen keine Informationen exklusiv vermitteln.
