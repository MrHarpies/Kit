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
- Keine Remote-Veröffentlichung verifiziert; die Erstellung eines GitHub-Remote-Repos ist wegen fehlender authentifizierter Schreibverbindung noch offen.

Für künftige Änderungen dieses Protokoll fortschreiben.
