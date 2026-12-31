# Kit Skills · Format v1

## Einen Skill benutzen

Kit → Einstellungen (Zahnrad) → Skills verwalten → Skill hinzufügen → JSON-Datei importieren oder öffentlichen GitHub-Link einfügen. Inhalt bearbeiten → Prüfen → Installieren (im selben Fenster). Ein Skill erscheint in der Seitenleiste unter „Eigene Skills“ und in der Übersicht/Suche. Tippe ihn an, fülle die Felder aus und führe ihn aus. In der Skill-Verwaltung können installierte Skills über das Menü bearbeitet (ID unverändert) oder gelöscht werden; Vorlagen lassen sich ausblenden und wieder einblenden. Eine Installation mit bestehender ID aktualisiert den Skill nach der Vorschau. Die Ausgabe lässt sich kopieren, teilen und – bei definiertem Dateinamen – als Datei sichern.

GitHub: Lade eine der beigefügten Vorlagen in ein öffentliches Repository hoch. Kopiere den Link zur JSON-Datei (github.com/.../blob/.../datei.json) oder die unveränderte Raw-URL (raw.githubusercontent.com/.../datei.json). Bei Branch-Namen mit Schrägstrichen nutze Raw. Kit verlangt HTTPS, die Dateiendung .json und maximal 64 KB; Umleitungen werden abgelehnt. Kein automatischer Abruf.

Ein identischer Skill-ID-Name ersetzt die bisherige Definition erst nach Bestätigung. Durch Streichen auf einem installierten Skill kannst du ihn entfernen. Über das Kontextmenü kannst du ihn als JSON ansehen und ändern.

## Ohne Programmieren

„Skill ohne Code erstellen“ öffnen. Titel, Beschreibung und Symbol wählen. Textfelder, Zahleneingaben, Schalter, Auswahllisten, Datumsfelder hinzufügen. Mit „In Ausgabe einfügen“ wird die Variable im Ausgabe-Template eingefügt. Optional Dateiname setzen. Vorschau prüfen und installieren. Der visuelle Editor ist für formularbasierte Exporte gedacht; Rechenschritte können im JSON-Editor ergänzt werden.

Integrierte Vorlagen: Notiz (Markdown), Preisrechner, CSV-Kontakt, Checkliste, Rabattrechner, Rechnung teilen, Internet-Speedtest und Stoppuhr. Über das Menü „JSON-Vorlage exportieren“ sichern. Im ZIP liegt auch das JSON-Formular.

## Schema

JSON ist kein Programmcode. Die Engine bietet feste native Bausteine. Minimal:

    {
      "version": 1,
      "id": "hello",
      "title": "Hallo",
      "summary": "Begrüßung erstellen",
      "icon": "sparkles",
      "fields": [
        {"id": "name", "label": "Name", "type": "text", "initial": "Finja"}
      ],
      "output": "Hallo {{name}}!",
      "filename": "Hallo.txt"
    }

- Pflicht: version (1), id, title, summary, icon, fields, output.
- ID: Buchstabe am Anfang; danach Buchstaben, Ziffern, Unterstriche/Bindestriche; max. 48 Zeichen; innerhalb eines Skills eindeutig.
- fields: 1–20 Objekte; id, label, type, optional initial, choices.
- Typen: text, multiline, number, toggle (true/false), choice (choices: Liste von max. 30 Strings), date (ISO yyyy-MM-dd, aktuell gewähltes Datum).
- Symbole: doc.text, calendar, number, list.bullet, paintpalette, link, clock, textformat, sparkles, checklist, puzzlepiece.extension. Unbekannte Symbole erhalten den Standard.
- steps (optional): max. 30; je id, op, args (Stringliste). Schritt-IDs dürfen nur frühere Felder oder Schritte referenzieren.
- output: Vorlage mit {{id}}-Platzhaltern.
- filename (optional): statischer Dateiname; txt, csv, json, ics, vcf, md, xml. Ohne Dateiname reine Textausgabe. Inhalt wird nicht automatisch als gültiges Kalender-/JSON-/XML-Dokument geprüft; nutze passende Vorlage und Escaping.

## Schritte

| op | Argumente | Ergebnis |
|---|---|---|
| add, subtract, multiply, divide | Zahl, Zahl | Rechenwert als String |
| round | Zahl, Nachkommastellen 0–10 | formatierte Dezimalzahl |
| upper, lower, trim | Text | Text |
| replace | Text, Suche, Ersatz | Text |
| join | Trennzeichen, Wert, weitere Werte | Text |
| urlEncode | Text | RFC-3986-Komponenten-Escaping |
| jsonEscape | Text | JSON-String einschließlich Anführungszeichen |
| csvEscape | Text | CSV-Feld in Anführungszeichen (beachte beim Öffnen in Tabellenprogrammen mögliche Formelauswertung) |
| icalEscape | Text | iCalendar-Text-Escaping (nicht vollständige ICS-Validierung) |

Beispiel: {"id":"sum","op":"multiply","args":["{{price}}","{{amount}}"]} und "output":"Gesamt: {{sum}} €".

Die Skill-Engine hat keinen Zugriff auf Kamera, Kontakte, Dateisystem, Web, Zwischenablage, Downloads, Shell, Swift, JavaScript oder Python. Nur die App selbst erzeugt nach dem Ausführen eine konfigurierte Exportdatei. Begrenzte Eingabe- und Ausgabelängen, feste Operationen und keine Schleifen. So kann ein fremder Skill nicht beliebige native Programme nachladen oder Daten übertragen.

Ein JSON-Skill enthält beliebig kombinierbare **vorhandene** Fähigkeiten, aber nicht beliebige neue iOS-APIs. Für eine neue Fähigkeit kann eine weitere geprüfte Operation in SkillSpec.render ergänzt und dokumentiert werden.

In Version 1.1 stehen zusätzlich Rabattrechner, Rechnung teilen und Checkliste direkt in der App zur Installation bereit. Alle drei sind bearbeitbare JSON-Beispiele im Ordner Skill-Vorlagen. Bei Rechnung teilen positive Personenzahl verwenden; Cent-Rundung pro Person kann einen kleinen Rundungsrest ergeben.

### Mehrfachimport (1.2)

Einstellungen → Skills verwalten → Skill hinzufügen → GitHub-Ordner importieren. Links wie `https://github.com/OWNER/REPO/tree/main/Skill-Vorlagen` oder die öffentliche Repository-Wurzel sind möglich. Jeder direkte JSON-Eintrag wird unabhängig geprüft; nicht kompatible Dateien und doppelte IDs erscheinen mit Fehler. Maximal 30 JSON-Dateien pro Vorgang, maximal 64 KB pro Datei; keine rekursive Suche, keine privaten Links/Tokens. Branch-Namen mit Schrägstrichen werden beim Ordnerlink nicht unterstützt. Wähle die kompatiblen Skills aus, vorhandene werden erst nach ausdrücklicher Auswahl aktualisiert. Auch mehrere Dateien aus der Dateien-App sind auswählbar.

## Format 2 – native Module

Version 1 bleibt kompatibel. Über Skill hinzufügen → Natives Modul konfigurieren kannst du Modulvarianten auch ohne JSON erstellen. Ein Modulmanifest (Version 2) wählt einen in Kit kompilierten, geprüft freigegebenen Modultyp. Im Gegensatz zu Version 1 liefert dieser eine eigenständige native SwiftUI-Oberfläche mit mehreren Zuständen, interaktiven Controls und eigener Engine. Beispiel:

```json
{
  "version": 2,
  "id": "speedtest",
  "title": "Internet-Speedtest",
  "summary": "Download und HTTP-Latenz messen.",
  "icon": "speedometer",
  "fields": [],
  "output": "",
  "module": {"kind": "speedTest", "profile": "quick", "upload": true}
}
```

- `kind: speedTest`: `profile` optional `quick`/ `standard`; `upload` optionaler boolescher Startwert. Der Nutzer kann beide Einstellungen verändern, Mobilfunk ist initial aus. Ausschließlich feste HTTPS-Endpunkte von Cloudflare, keine beliebigen URLs. Keine Netzwerkverbindung beim Installieren oder Öffnen, nur bei explizitem Teststart. IP-Adresse wird zwangsläufig dem Testserver bekannt.
- `kind: stopwatch`: `lapLimit` optional, 1 bis 100 (Standard 30). Kein Netzwerk.
- Felder müssen leer sein, output leer, keine Verarbeitungsschritte oder Dateiname. Unbekannte Modultypen / Profile werden abgewiesen. Die JSON-Dateien können wie bisher importiert und im Editor verändert werden.
- Entwickler:innen: Neue Modultypen in `SkillModules.swift` (Kind, Konfiguration, Validator, Router), eigener SwiftUI-View und ggf. Service, Offenlegung erforderlicher Fähigkeiten in der Installationsvorschau sowie Beispielmanifest und Tests ergänzen. Ein Kit-Update ist für neuartige native Fähigkeiten erforderlich. Keine Laufzeit-Ausführung von heruntergeladenem Code. Apple App Review Guideline 2.5.2: https://developer.apple.com/app-store/review/guidelines/


## Erweiterungen in Kit 1.3

Der [Katalog mit 100 weiteren Skills](Skill-Katalog/README.md) enthält zehn Ordner mit je zehn JSON-Dateien, die einzeln oder in der App gesammelt installierbar sind. Neue Format-1-Operationen benötigen Kit 1.3 oder neuer; alte Definitionen bleiben kompatibel.

| Operation | Argumente | Funktion |
|---|---|---|
| min / max | 2 Zahlen | Minimum / Maximum |
| floor / ceil / absolute | 1 Zahl | Abrunden / Aufrunden / Betrag |
| remainder | 2 Zahlen | Rest, Divisor darf nicht null sein |
| length / wordCount / lineCount | Text | Zeichen (Graphemcluster), Wörter (Leerraum), Zeilen |
| sortLines / uniqueLines / nonemptyLines | Text | Sortieren, Deduplizieren, leere Zeilen entfernen |
| normalizeSpace / slug | Text | Leerraum vereinheitlichen / ASCII-Kurzname |
| urlDecode | Text | Prozentkodierung dekodieren |
| base64Encode / base64Decode | UTF-8-Text | Base64 kodieren / dekodieren |
| sha256 | UTF-8-Text | SHA-256 als Hex |
| jsonPretty / jsonCompact | JSON-Text | Validieren und formatieren / komprimieren |

Die Formeln nutzen Double und gerundete Anzeigen, keine exakte Buchhaltungs- oder Finanzengine. Plausible Eingaben, insbesondere positive Mengen und Nenner, bleiben Voraussetzung; Division durch null wird abgelehnt. Texte und Ergebnisse sind weiterhin begrenzt. `scripts/generate_catalog.py` reproduziert alle Dateien und den in Swift gebündelten Katalog. Die Referenzfixtures befinden sich im Katalog-Wurzelordner, nicht in den importierbaren Themenordnern.
