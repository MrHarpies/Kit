# Datenschutz und Fehlerbehebung

[← Wiki](Home.md)

Kit benötigt kein Konto, kein externes Paket und keine App-Analyse. Eingaben und Ergebnisse bleiben auf dem Gerät; der ausdrücklich gestartete GitHub-Import und Speedtest kontaktieren GitHub beziehungsweise Cloudflare. Beide Dienste erhalten Verbindungsdaten wie die IP-Adresse. Das Teilen-Menü kann abhängig vom gewählten Ziel synchronisieren.

## Häufige Probleme

- **Link funktioniert nicht:** öffentliche HTTPS-Datei bzw. Ordner prüfen, keine Tokens, Queryparameter oder privaten Links. Private Dateien lokal importieren.
- **Unbekannte Operation:** nur die in der Skill-Format-Dokumentation beschriebenen Operationen verwenden.
- **Doppelte ID:** jeden eigenständigen Skill mit einer eindeutigen ID versehen.
- **Keine Netzverbindung:** lokale Skills funktionieren weiterhin. Speedtest und GitHub-Import benötigen Netz.
- **Compilerfehler:** prüfe iPadOS und SDK-Version; ältere SDKs kennen Liquid Glass nicht. Der Quelltypcheck in GitHub Actions ersetzt keinen Geräte-Build.
- **Ordner gelöscht:** die Skills bleiben installiert; sie erscheinen wieder unter Eigene Skills.
