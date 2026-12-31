# 100 zusätzliche Skills

Alle Definitionen sind lokal ausführbare Skill-Workflows. Im Repository liegen sie in zehn direkt importierbaren Ordnern. Die App bietet einen durchsuchbaren Katalog.


## 01 Alltag & Mathematik

- [Prozentwert](01/kit_percent.json) — Berechnet einen prozentualen Anteil.
- [Prozentuale Veränderung](01/kit_percentage_change.json) — Veränderung relativ zum Ausgangswert.
- [Brutto aus Netto](01/kit_gross_from_net.json) — Frei eingegebenen Steuersatz auf Netto anwenden.
- [Netto aus Brutto](01/kit_net_from_gross.json) — Brutto anhand des eingegebenen Satzes zurückrechnen.
- [Dreisatz](01/kit_rule_three.json) — Proportionalen Wert bestimmen.
- [Durchschnitt von drei Werten](01/kit_average.json) — Arithmetisches Mittel.
- [Spannweite](01/kit_range.json) — Differenz zwischen größtem und kleinstem Wert.
- [Kostendeckende Stückzahl](01/kit_break_even.json) — Rechnerisches Minimum aus Fixkosten und positivem Stücküberschuss.
- [Maßstabsfaktor](01/kit_scale.json) — Länge mit einem Faktor skalieren.
- [Budgetrest](01/kit_budget_remaining.json) — Abzüge vom eingegebenen Budget.

## 02 Einkauf & Haushalt

- [Stückpreis](02/kit_unit_price.json) — Preis pro Stück.
- [Preis pro 100 Gramm](02/kit_price_100g.json) — Packungspreis auf 100 g umrechnen.
- [Packungen vergleichen](02/kit_pack_compare.json) — Zwei Mengenpreise auf eine Einheit beziehen.
- [Doppelrabatt](02/kit_discount_stack.json) — Zwei nacheinander angewandte Rabatte.
- [Wechselgeld](02/kit_change.json) — Gezahlt minus zu zahlenden Betrag.
- [Trinkgeldbetrag](02/kit_tip.json) — Trinkgeld aus Prozent und Rechnung.
- [Versand je Artikel](02/kit_shipping_unit.json) — Versandkosten auf identische Artikel verteilen.
- [Kosten pro Nutzung](02/kit_cost_use.json) — Anschaffungspreis durch geplante Nutzungen.
- [Abo pro Jahr](02/kit_annual_subscription.json) — Monatlichen Betrag hochrechnen.
- [Raten-Gesamtsumme](02/kit_payment_total.json) — Einfacher Gesamtpreis ohne Zinsberechnung.

## 03 Datum & Zeit

- [Minuten in Dezimalstunden](03/kit_minutes_hours.json) — Zeit für Stundenzettel umrechnen.
- [Dezimalstunden in Stunden und Minuten](03/kit_hours_minutes.json) — Dezimaldauer auf ganze Minuten runden.
- [Sekunden in Min:Sek](03/kit_seconds_duration.json) — Sekundenzahl auf ganze Sekunden runden und in Minuten und Sekunden aufteilen.
- [Schichtdauer](03/kit_shift.json) — Differenz zweier Dezimalzeiten am selben Tag, abzüglich Pause.
- [Wochenstunden](03/kit_weekly_hours.json) — Gleich lange Arbeitstage hochrechnen.
- [Feierabend rechnerisch](03/kit_finish_hour.json) — Beginn plus Dauer und Pause (Dezimalstunden).
- [Fokusblock-Zeit](03/kit_focus_blocks.json) — Anzahl Blöcke mal Dauer.
- [Pomodoro Gesamtzeit](03/kit_pomodoro_plan.json) — Fokus plus Pause zwischen den Blöcken.
- [Zeit mit Puffer](03/kit_time_buffer.json) — Geplante Dauer um Freipuffer ergänzen.
- [Tage in Stunden](03/kit_days_hours.json) — Dauer in Tagen ohne Kalender- oder DST-Bezug.

## 04 Text & Schreiben

- [Wörter zählen](04/kit_wordcount.json) — Durch Leerraum getrennte Wörter zählen.
- [Zeichen zählen](04/kit_charcount.json) — Swift-Zeichen (Graphemcluster) zählen.
- [Zeilen zählen](04/kit_linecount.json) — Zeilen eines Texts zählen.
- [Doppelte Zeilen entfernen](04/kit_unique_lines.json) — Erste Vorkommen in ihrer Reihenfolge behalten.
- [Zeilen sortieren](04/kit_sort_lines.json) — Zeilen lexikografisch sortieren.
- [Leere Zeilen entfernen](04/kit_empty_lines.json) — Nur Zeilen mit Inhalt behalten.
- [Leerraum vereinheitlichen](04/kit_normalize_space.json) — Leerraumfolgen durch ein Leerzeichen ersetzen.
- [URL-Kurzname erzeugen](04/kit_slug.json) — ASCII-Slug aus einer Überschrift bilden.
- [Suchen und ersetzen](04/kit_replace_text.json) — Wörtlichen Suchtext ersetzen.
- [Textbausteine zusammenführen](04/kit_two_texts.json) — Zwei Texte mit einem eigenen Trenner verbinden.

## 05 Studium & Lernen

- [Leseplan](05/kit_reading_plan.json) — Seiten pro Lerntag aufrunden.
- [Wortbudget pro Abschnitt](05/kit_word_sections.json) — Zielumfang gleichmäßig verteilen.
- [Lernplan](05/kit_study_schedule.json) — Erstellt einen dreiteiligen Lernplan.
- [Quellennotiz](05/kit_source_notes.json) — Notiz mit Quelle und eigenen Gedanken.
- [Cornell-Notizen](05/kit_cornell.json) — Schlüsselbegriffe, Notizen und Zusammenfassung.
- [Lernkarte als CSV](05/kit_flashcard.json) — Frage und Antwort zum Weiterverwenden.
- [Glossareintrag](05/kit_glossary.json) — Begriff und Definition als CSV.
- [Rechercheprotokoll](05/kit_research_log.json) — Dokumentiert Suchbegriff, Quelle und Ergebnis.
- [Seminarvorbereitung](05/kit_seminar_prep.json) — Vorwissen, Fragen und Ziele strukturieren.
- [Abgabe-Checkliste](05/kit_assignment_check.json) — Eigene Schritte einer Abgabe dokumentieren.

## 06 Entwicklung & Daten

- [Base64-Encoder](06/kit_base64_encode.json) — UTF-8-Text nach Base64 kodieren.
- [Base64-Decoder](06/kit_base64_decode.json) — Base64 wieder als UTF-8 lesen.
- [URL-Parameter kodieren](06/kit_url_encode.json) — Einzelnen URL-Parameter prozentkodieren.
- [URL-Parameter dekodieren](06/kit_url_decode.json) — Prozentkodierten Text lesen.
- [SHA-256 Prüfsumme](06/kit_sha256.json) — Lokalen SHA-256-Textdigest berechnen.
- [JSON formatieren](06/kit_json_format.json) — JSON lokal validieren und lesbar einrücken.
- [JSON kompakt](06/kit_json_minify.json) — JSON lokal validieren und komprimieren.
- [CSV-Schlüsselwert](06/kit_csv_keyvalue.json) — Zwei CSV-Zellen sicher quotieren.
- [URL-Query erstellen](06/kit_query_string.json) — Zwei Schlüssel und Werte sicher kodieren.
- [JSON-String escapen](06/kit_json_string.json) — Text als korrekt quotierten JSON-String ausgeben.

## 07 Reisen & Mobilität

- [Kraftstoffkosten](07/kit_fuel_cost.json) — Strecke, Verbrauch und Preis kalkulieren.
- [Verbrauch pro 100 km](07/kit_fuel_consumption.json) — Verbrauch aus Strecke und Litern.
- [Durchschnittsgeschwindigkeit](07/kit_travel_speed.json) — Strecke durch Fahrzeit.
- [Fahrzeit grob](07/kit_travel_duration.json) — Strecke durch angenommene Geschwindigkeit.
- [Reisebudget pro Tag](07/kit_daily_travel_budget.json) — Gesamtbudget auf Reisetage verteilen.
- [Reise-Packliste](07/kit_trip_packing.json) — Ergänzbare Packliste für eine Reise.
- [Währungsumrechnung manuell](07/kit_manual_exchange.json) — Mit einem selbst eingegebenen Kurs, ohne Live-Daten.
- [Pendelstrecke im Monat](07/kit_commute_month.json) — Hin- und Rückfahrt mal Anzahl Tage.
- [Reise-Tagesplan](07/kit_travel_itinerary.json) — Drei Stationen mit Zeitangabe dokumentieren.
- [Gehstrecke schätzen](07/kit_walking_distance.json) — Tempo mit Dauer multiplizieren.

## 08 Wohnen & DIY

- [Wandfläche netto](08/kit_wall_area.json) — Rechteckige Wandfläche minus Öffnungen.
- [Farbmenge schätzen](08/kit_paint_liters.json) — Fläche mal Anstriche geteilt durch Ergiebigkeit.
- [Rechteckige Bodenfläche](08/kit_floor_area.json) — Länge mal Breite.
- [Tapetenrollen grob](08/kit_wallpaper_rolls.json) — Fläche durch nutzbare Fläche je Rolle, aufgerundet; Rapport separat einplanen.
- [Fliesenbedarf](08/kit_tile_count.json) — Fläche pro Fliese plus Verschnitt und Aufrundung.
- [Volumen eines Quaders](08/kit_box_volume.json) — Innenmaße in cm nach Liter umrechnen.
- [Stromverbrauch](08/kit_electric_energy.json) — Leistung in Watt mal Nutzungsstunden, in kWh.
- [Stromkosten](08/kit_electric_cost.json) — Verbrauch mal selbst eingegebenem Tarif.
- [Wasserverbrauch](08/kit_water_volume.json) — Durchfluss mal Zeit.
- [Erde fürs Hochbeet](08/kit_soil_liters.json) — Rechteckiges Volumen in Metern nach Liter.

## 09 Kreativ & Medien

- [Seitenverhältnis dezimal](09/kit_aspect_decimal.json) — Breite geteilt durch Höhe.
- [Proportionale Bildbreite](09/kit_resize_width.json) — Neue Breite bei gewünschter Höhe.
- [Proportionale Bildhöhe](09/kit_resize_height.json) — Neue Höhe bei gewünschter Breite.
- [Druckgröße in cm](09/kit_print_width.json) — Pixel und DPI in Zentimeter umrechnen.
- [Unkomprimierte Bildgröße](09/kit_raw_image_size.json) — Pixel mal Bytes pro Pixel; dezimale MB.
- [Videodateigröße schätzen](09/kit_video_size.json) — Konstante Bitrate und Dauer, ohne Container-Overhead.
- [Video-Frames](09/kit_video_frames.json) — Bildrate mal Dauer.
- [Typografie-Skalierung](09/kit_font_scale.json) — Schriftgröße mit Skalierungsfaktor.
- [Design-Briefing](09/kit_design_brief.json) — Zielgruppe, Stil, Deliverable und Anforderungen.
- [Foto-Shotlist](09/kit_photo_shotlist.json) — Drei geplante Motive strukturieren.

## 10 Organisation & Kommunikation

- [Besprechungsprotokoll](10/kit_meeting_minutes.json) — Agenda, Entscheidungen und Aufgaben dokumentieren.
- [Agenda vorbereiten](10/kit_meeting_agenda.json) — Besprechung mit drei Agenda-Punkten.
- [Einkaufsliste nach Bereichen](10/kit_shopping_list.json) — Lebensmittel, Haushalt und Sonstiges.
- [Veranstaltungsablauf](10/kit_event_plan.json) — Drei Phasen einer Veranstaltung dokumentieren.
- [Aufgabenbriefing](10/kit_task_brief.json) — Verantwortung, Ergebnis und Frist.
- [Übergabenotiz](10/kit_handover.json) — Status, offene Punkte und nächste Schritte.
- [Fehlerbericht](10/kit_bugreport.json) — Reproduktion und erwartetes/tatsächliches Verhalten.
- [Gewichtete Bewertung](10/kit_weighted_score.json) — Zwei Bewertungen mit Gewichten mitteln.
- [Inventar-Eintrag](10/kit_inventory.json) — Gegenstand und Anzahl als CSV-Zeile.
- [Wochenrückblick](10/kit_weekly_review.json) — Erfolge, Herausforderungen und nächste Priorität.
