# Skills erstellen

[← Wiki](Home.md)

## Ohne Code

Im visuellen Editor Name, Beschreibung, Symbol und Eingabetypen bestimmen. Felder besitzen eindeutige Schlüssel, etwa `titel`. In der Ausgabe referenziert `{{titel}}` die Eingabe. Über Prüfen wird die Definition geprüft, danach installiert.

## JSON (Format 1)

```json
{
  "version": 1,
  "id": "beispiel_notiz",
  "title": "Meine Notiz",
  "summary": "Erzeugt einen Text aus einem Titel.",
  "icon": "doc.text",
  "fields": [{"id":"titel","label":"Titel","type":"text"}],
  "output": "# {{titel}}",
  "filename": "Notiz.md"
}
```

Rechenschritte verwenden `steps` mit einem eindeutigen `id`, einer erlaubten Operation `op` und `args`. Schritte werden in Reihenfolge ausgewertet. Für Beispiele und Grenzen siehe [SKILLS.md](../SKILLS.md).

Ein vorhandener Skill lässt sich über sein Menü bearbeiten; die ID muss bei Bearbeitung unverändert bleiben. Eine neue ID ergibt einen anderen Skill.
