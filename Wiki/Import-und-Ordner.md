# Import und Ordner

[← Wiki](Home.md)

- Einzeldatei: öffentlicher GitHub-Blob- oder Raw-Link mit JSON-Endung, ohne Zugangsdaten/Query.
- Sammelimport: öffentlicher Repository-Link oder GitHub-Ordnerlink wie `https://github.com/OWNER/REPO/tree/main/Skills`. Bis zu 30 direkte JSON-Dateien, je maximal 64 KB. Unterordner werden bewusst nicht rekursiv durchsucht.
- Dateien: lokale JSON-Dateien einzeln oder mehrfach auswählen.
- Die Prüfung kennzeichnet fehlerhafte Dateien und doppelte IDs; bestehende Skills sind im Sammelimport zunächst nicht ausgewählt. Erst die bestätigte Installation ändert die lokale Sammlung.
- Private Repositories werden nicht direkt abgefragt. Lade die JSON-Datei manuell herunter und verwende den lokalen Import.

## Ordner

Einstellungen → Skill-Ordner → Neuer Ordner. Öffne den Ordner und aktiviere die Skills, die du hinein verschieben möchtest. Alternativ kannst du im Menü eines installierten Skills „In Ordner verschieben“ wählen. Jeder Skill gehört maximal einem Ordner. Ordner können umbenannt oder gelöscht werden, ohne darin enthaltene Skills zu deinstallieren. Ordner bleiben lokal gespeichert.

Ab Version 1.4 kannst du Ordner direkt in der Sidebar verwalten:

- Mit langem Druck öffnest du das Kontextmenü zum Umbenennen, Erstellen eines Unterordners oder Löschen.
- Über „Reihenfolge bearbeiten“ aktivierst du die nativen Verschiebegriffe; „Nach oben/unten“ ist die Alternative im Kontextmenü.
- Ziehe einen Skill auf einen anderen Skill, um einen Ordner zu erzeugen, oder auf einen Ordner, um ihn dort abzulegen. Ordner lassen sich ebenfalls auf andere Ordner ziehen. Der Abschnittstitel „Eigene Skills“ ist das Ziel für die oberste Ebene.
- Die Pfeile an den Ordnern klappen sie ein oder aus. Das wird lokal gespeichert. Beim Suchen werden passende Ordner automatisch geöffnet; die Reihenfolge kann erst nach Ende der Suche bearbeitet werden.
- Maximal 50 Ordner und fünf Ebenen. Ein Ordner kann nicht in sich selbst oder einen eigenen Unterordner verschoben werden.
