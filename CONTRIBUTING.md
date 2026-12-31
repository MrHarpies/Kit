# Entwicklung und Versionskontrolle

## Ablauf für jeden größeren Schritt

1. Einen eng begrenzten, funktionsfähigen Änderungsumfang wählen.
2. Quellcode, Datenvalidierung, Datenschutz sowie UX/Accessibility prüfen.
3. Static Review: python3 scripts/review.py.
4. Wenn Apple-SDK verfügbar: in Swift Playground oder Xcode kompilieren. Geänderte Werkzeuge anhand TESTPLAN.md testen; auch einen Negativtest ausführen.
5. Befunde beheben oder ausdrücklich in REVIEW.md dokumentieren. Keine erfolgreiche Geräteprüfung behaupten, wenn sie nicht ausgeführt wurde.
6. git diff --check und git diff --staged --check; anschließend Commit mit beschreibendem Betreff und Teststatus.
7. Einen größeren stabilen Meilenstein taggen; niemals bestehende Historie überschreiben oder force-pushen ohne explizite Entscheidung.

Die mitgelieferte statische Prüfung prüft Klammer-/Stringstruktur, Konfliktmarker, Werkzeugregistrierung, Skill-Beispiele und unabhängige Referenzergebnisse. Sie ist kein Swift-Compiler. Der Workflow in .github/workflows/review.yml führt sie bei Push und Pull Request aus.

## GitHub-Publishing

Die ZIP enthält die Projektdateien und das Git-Bundle Kit-History.bundle. Das Bundle enthält alle tatsächlich erstellten Git-Commits und Tags. Die Commits wurden in logisch getrennten, statisch geprüften Meilensteinen der initialen Entwicklung angelegt.

Auf einem Mac oder Rechner mit Git und GitHub CLI (gh), nach Entpacken:

    git clone -b main Kit-History.bundle Kit
    cd Kit
    git remote remove origin
    gh auth login
    gh repo create Kit --private --source=. --remote=origin --push
    git push origin --tags

Ein privates Repository ist die vorgeschlagene Voreinstellung. Wenn die Beispiel-Skills über öffentliche GitHub-Links abrufbar sein sollen, kannst du die JSON-Dateien separat in einem öffentlichen Repository bereitstellen. Kit unterstützt keine Authentifizierung für private Raw-Dateien.

Zum Wechsel auf einen früheren Stand:

    git switch --detach v0.1-core

Zum Weiterarbeiten am früheren Stand eine neue Branch erstellen:

    git switch -c experiment v0.1-core

Zum Hauptstand zurück:

    git switch main

Eine Lizenz zur öffentlichen Weitereverbreitung wurde nicht eigenständig gesetzt.
