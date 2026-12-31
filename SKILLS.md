# Kit Skills · Format v1

## Einen Skill benutzen

Kit → Einstellungen (Zahnrad) → Skills verwalten → JSON-Datei importieren oder öffentlichen GitHub-Link einfügen. Inhalt bearbeiten → Prüfen → Installieren (im selben Fenster). Ein Skill erscheint in der Seitenleiste unter „Eigene Skills“ und in der Übersicht/Suche. Tippe ihn an, fülle die Felder aus und führe ihn aus. In der Skill-Verwaltung können installierte Skills über das Menü bearbeitet (ID unverändert) oder gelöscht werden; Vorlagen lassen sich ausblenden und wieder einblenden. Eine Installation mit bestehender ID aktualisiert den Skill nach der Vorschau. Die Ausgabe lässt sich kopieren, teilen und – bei definiertem Dateinamen – als Datei sichern.

GitHub: Lade eine der beigefügten Vorlagen in ein öffentliches Repository hoch. Kopiere den Link zur JSON-Datei (github.com/.../blob/.../datei.json) oder die unveränderte Raw-URL (raw.githubusercontent.com/.../datei.json). Bei Branch-Namen mit Schrägstrichen nutze Raw. Kit verlangt HTTPS, die Dateiendung .json und maximal 64 KB; Umleitungen werden abgelehnt. Kein automatischer Abruf.

Ein identischer Skill-ID-Name ersetzt die bisherige Definition erst nach Bestätigung. Durch Streichen auf einem installierten Skill kannst du ihn entfernen. Über das Kontextmenü kannst du ihn als JSON ansehen und ändern.

## Ohne Programmieren

„Skill ohne Code erstellen“ öffnen. Titel, Beschreibung und Symbol wählen. Textfelder, Zahleneingaben, Schalter, Auswahllisten, Datumsfelder hinzufügen. Mit „In Ausgabe einfügen“ wird die Variable im Ausgabe-Template eingefügt. Optional Dateiname setzen. Vorschau prüfen und installieren. Der visuelle Editor ist für formularbasierte Exporte gedacht; Rechenschritte können im JSON-Editor ergänzt werden.

Drei integrierte Einstiegsvorlagen: Notiz (Markdown), Preisrechner und CSV-Kontakt. Lange drücken → JSON-Vorlage exportieren. Im ZIP liegen zusätzlich Checkliste und JSON-Formular.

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
