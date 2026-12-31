# Kit 1.4 – UX-Review

## Gestaltungsprinzip
Kit bleibt eine eigenständige App. Systemkomponenten, semantische Farben, native Navigation und sparsam eingesetzte Materialien haben Vorrang vor individuell nachgebauten Steuerelementen. Liquid Glass gehört vor allem zur Navigation und zu Aktionen, nicht auf jeden Inhaltsbereich.

| Bereich | Überprüfung und Anpassung |
|---|---|
| Suche | Native SwiftUI-Suche mit Sidebar-Platzierung und systemeigenem Search-Toolbar-Element unten. Keine nachgebaute Suchleiste. Kompakte Fenster verwenden die native Suche im Werkzeugbereich. |
| Navigation | iPad Split View beibehalten; im kompakten Tab wird ein Werkzeug in einem NavigationStack geöffnet statt als modales Sheet. System-Zurück und Einstellungen bleiben verfügbar. |
| Ordner | Native DisclosureGroup, systemeigene Kontextmenüs, Transferable Drag & Drop und EditMode. Direkte Aktionen sowie Menü-Alternativen für Geräte ohne Drag-Geste. Filter öffnen Ordner temporär, ohne den gespeicherten Zustand zu verändern. |
| Installation | Zwischenstände behalten Fortschrittsanzeige, Abschluss zeigt lediglich Ergebnis, Text und Fertig. Der überflüssige grüne Fortschrittsbalken entfällt. |
| Wiki | Eigenständige, lokal gezeichnete SF-Symbol-Illustrationen mit auslaufender Material-/Farbfläche; klare Kapitel, native Navigation und Suche, lesbare Artikel, kopierbare Beispiele. Keine reproduzierten Apple-Screenshots. |
| Werkzeuge | Bestehende native Forms, Picker, System-Importer, ShareLink, lokale Fehlerbehandlung und Sensory Feedback beibehalten. Keine unnötigen Veränderungen an QR, Stoppuhr oder Berechnungslogik. |
| Barrierefreiheit | Semantische Schriftgrößen/Colors, alternative Kontextaktionen, dekorative Illustrationen vor VoiceOver verborgen. Wiki-Karten wechseln bei Accessibility-Schriftgrößen auf breitere Darstellung. |
| Datenschutz | Keine neuen Netzwerkaufrufe, Accounts, Tracking, externen Abhängigkeiten oder Hintergrunddienste. |

## Grenzen
Die SwiftUI-Komponenten und APIs werden im iOS-26-Compiler geprüft, die Ordner- und Skill-Modelle in Laufzeittests. Die tatsächlich vom OS gewählte Suchposition, Drag-Gesten, Reorder-Handles, Animationen, VoiceOver-Reihenfolge und visuelle Ergebnisse brauchen einen Test in Swift Playgrounds auf einem iPad. Bestehende Werkzeuge wurden auf Interaktionsmuster durchgesehen, nicht als vollständiger manueller End-to-End-Test ausgeführt. Siehe [Testplan](TESTPLAN.md).

## Referenzen
- [Apple HIG – Search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields)
- [SwiftUI – searchable](https://developer.apple.com/documentation/swiftui/view/searchable(text:placement:prompt:)-18a8f)
- [DefaultToolbarItem](https://developer.apple.com/documentation/swiftui/defaulttoolbaritem)
