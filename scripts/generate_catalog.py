#!/usr/bin/env python3
"""Build a curated 100-skill catalog from reproducible, human-authored definitions."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[1]
items=[]
def field(id,label,initial="",type="number"):
    return dict(id=id,label=label,type=type,initial=str(initial))
def txt(id,label,initial="",multi=False):
    return field(id,label,initial,"multiline" if multi else "text")
def step(id,op,*args):
    return dict(id=id,op=op,args=[str(a) for a in args])
def add(cat,id,title,summary,icon,fields,steps,output,expected,filename=None):
    spec=dict(version=1,id="kit_"+id,title=title,summary=summary,icon=icon,fields=fields,steps=steps,output=output)
    if filename: spec["filename"]=filename
    items.append(dict(category=cat,skill=spec,expected=expected))
def calc(id,title,summary,fields,ops,expected,unit="",digits=2):
    # Final named numerical result is rounded for readable portable output.
    add(cat,id,title,summary,icon,fields,ops+[step("result","round","{{"+ops[-1]["id"]+"}}",digits)],title+": {{result}}"+(" "+unit if unit else ""),expected)
def template(id,title,summary,fields,output,expected,filename):
    add(cat,id,title,summary,icon,fields,[],output,expected,filename)
def single(id,title,summary,initial,op,expected,label="Text",unit="",multi=True):
    add(cat,id,title,summary,icon,[txt("source",label,initial,multi)],[step("result",op,"{{source}}")],"{{result}}"+unit,expected)
n=field
s=step
# 01
cat="01 Alltag & Mathematik";icon="calculator"
calc("percent","Prozentwert","Berechnet einen prozentualen Anteil.",[n("base","Grundwert",200),n("percent","Prozent",15)],[s("rate","divide","{{percent}}",100),s("answer","multiply","{{base}}","{{rate}}")],"30.00")
calc("percentage_change","Prozentuale Veränderung","Veränderung relativ zum Ausgangswert.",[n("old","Alter Wert",80),n("new","Neuer Wert",100)],[s("difference","subtract","{{new}}","{{old}}"),s("fraction","divide","{{difference}}","{{old}}"),s("answer","multiply","{{fraction}}",100)],"25.00","%")
calc("gross_from_net","Brutto aus Netto","Frei eingegebenen Steuersatz auf Netto anwenden.",[n("net","Netto",100),n("rate","Satz in %",19)],[s("fraction","divide","{{rate}}",100),s("factor","add",1,"{{fraction}}"),s("answer","multiply","{{net}}","{{factor}}")],"119.00","€")
calc("net_from_gross","Netto aus Brutto","Brutto anhand des eingegebenen Satzes zurückrechnen.",[n("gross","Brutto",119),n("rate","Satz in %",19)],[s("fraction","divide","{{rate}}",100),s("factor","add",1,"{{fraction}}"),s("answer","divide","{{gross}}","{{factor}}")],"100.00","€")
calc("rule_three","Dreisatz","Proportionalen Wert bestimmen.",[n("a","Ausgangsmenge",4),n("b","Ausgangswert",12),n("c","Zielmenge",7)],[s("rate","divide","{{b}}","{{a}}"),s("answer","multiply","{{rate}}","{{c}}")],"21.00")
calc("average","Durchschnitt von drei Werten","Arithmetisches Mittel.",[n("a","Wert 1",5),n("b","Wert 2",7),n("c","Wert 3",9)],[s("sumab","add","{{a}}","{{b}}"),s("sumabc","add","{{sumab}}","{{c}}"),s("answer","divide","{{sumabc}}",3)],"7.00")
calc("range","Spannweite","Differenz zwischen größtem und kleinstem Wert.",[n("a","Wert 1",3),n("b","Wert 2",8),n("c","Wert 3",4)],[s("lo","min","{{a}}","{{b}}"),s("low","min","{{lo}}","{{c}}"),s("hi","max","{{a}}","{{b}}"),s("high","max","{{hi}}","{{c}}"),s("answer","subtract","{{high}}","{{low}}")],"5.00")
calc("break_even","Kostendeckende Stückzahl","Rechnerisches Minimum aus Fixkosten und positivem Stücküberschuss.",[n("fixed","Fixkosten",100),n("margin","Überschuss pro Stück (>0)",12)],[s("raw","divide","{{fixed}}","{{margin}}"),s("answer","ceil","{{raw}}")],"9","Stück",0)
calc("scale","Maßstabsfaktor","Länge mit einem Faktor skalieren.",[n("original","Original",40),n("factor","Faktor",0.5)],[s("answer","multiply","{{original}}","{{factor}}")],"20.00")
calc("budget_remaining","Budgetrest","Abzüge vom eingegebenen Budget.",[n("budget","Budget",250),n("a","Ausgabe A",65),n("b","Ausgabe B",40)],[s("remaining","subtract","{{budget}}","{{a}}"),s("answer","subtract","{{remaining}}","{{b}}")],"145.00","€")
# 02
cat="02 Einkauf & Haushalt";icon="cart"
calc("unit_price","Stückpreis","Preis pro Stück.",[n("total","Gesamtpreis",12),n("count","Stückzahl",8)],[s("answer","divide","{{total}}","{{count}}")],"1.50","€")
calc("price_100g","Preis pro 100 Gramm","Packungspreis auf 100 g umrechnen.",[n("total","Preis",4.5),n("grams","Gramm",250)],[s("unit","divide","{{total}}","{{grams}}"),s("answer","multiply","{{unit}}",100)],"1.80","€")
add(cat,"pack_compare","Packungen vergleichen","Zwei Mengenpreise auf eine Einheit beziehen.",icon,[n("pa","Preis A",6),n("qa","Menge A",3),n("pb","Preis B",7),n("qb","Menge B",4)],[s("aa","divide","{{pa}}","{{qa}}"),s("bb","divide","{{pb}}","{{qb}}"),s("a","round","{{aa}}",2),s("b","round","{{bb}}",2)],"A: {{a}} €/Einheit\nB: {{b}} €/Einheit","B: 1.75")
calc("discount_stack","Doppelrabatt","Zwei nacheinander angewandte Rabatte.",[n("price","Preis",100),n("r1","Rabatt 1 %",10),n("r2","Rabatt 2 %",20)],[s("a","divide","{{r1}}",100),s("b","subtract",1,"{{a}}"),s("c","divide","{{r2}}",100),s("d","subtract",1,"{{c}}"),s("e","multiply","{{price}}","{{b}}"),s("answer","multiply","{{e}}","{{d}}")],"72.00","€")
calc("change","Wechselgeld","Gezahlt minus zu zahlenden Betrag.",[n("paid","Bargeld",50),n("due","Betrag",37.4)],[s("answer","subtract","{{paid}}","{{due}}")],"12.60","€")
calc("tip","Trinkgeldbetrag","Trinkgeld aus Prozent und Rechnung.",[n("bill","Rechnung",50),n("rate","Trinkgeld %",10)],[s("p","divide","{{rate}}",100),s("answer","multiply","{{bill}}","{{p}}")],"5.00","€")
calc("shipping_unit","Versand je Artikel","Versandkosten auf identische Artikel verteilen.",[n("shipping","Versand",9),n("count","Artikel",3)],[s("answer","divide","{{shipping}}","{{count}}")],"3.00","€")
calc("cost_use","Kosten pro Nutzung","Anschaffungspreis durch geplante Nutzungen.",[n("price","Preis",120),n("uses","Nutzungen",30)],[s("answer","divide","{{price}}","{{uses}}")],"4.00","€")
calc("annual_subscription","Abo pro Jahr","Monatlichen Betrag hochrechnen.",[n("month","Monatlicher Preis",8.5)],[s("answer","multiply","{{month}}",12)],"102.00","€/Jahr")
calc("payment_total","Raten-Gesamtsumme","Einfacher Gesamtpreis ohne Zinsberechnung.",[n("down","Anzahlung",50),n("rate","Rate",25),n("count","Raten",8)],[s("total","multiply","{{rate}}","{{count}}"),s("answer","add","{{down}}","{{total}}")],"250.00","€")
# 03
cat="03 Datum & Zeit";icon="clock"
calc("minutes_hours","Minuten in Dezimalstunden","Zeit für Stundenzettel umrechnen.",[n("minutes","Minuten",135)],[s("answer","divide","{{minutes}}",60)],"2.25","h")
add(cat,"hours_minutes","Dezimalstunden in Stunden und Minuten","Dezimaldauer auf ganze Minuten runden.",icon,[n("hours","Stunden",2.75)],[s("raw","multiply","{{hours}}",60),s("total","round","{{raw}}",0),s("ratio","divide","{{total}}",60),s("h","floor","{{ratio}}"),s("m","remainder","{{total}}",60),s("hh","round","{{h}}",0),s("mm","round","{{m}}",0)],"{{hh}} h {{mm}} min","2 h 45 min")
add(cat,"seconds_duration","Sekunden in Min:Sek","Sekundenzahl auf ganze Sekunden runden und in Minuten und Sekunden aufteilen.",icon,[n("seconds","Sekunden",125)],[s("total","round","{{seconds}}",0),s("ratio","divide","{{total}}",60),s("minutes","floor","{{ratio}}"),s("secondsleft","remainder","{{total}}",60),s("m","round","{{minutes}}",0),s("ss","round","{{secondsleft}}",0)],"{{m}} min {{ss}} s","2 min 5 s")
calc("shift","Schichtdauer","Differenz zweier Dezimalzeiten am selben Tag, abzüglich Pause.",[n("start","Beginn (Dezimalstunden)",8),n("end","Ende (Dezimalstunden)",16.5),n("pause","Pause (Min)",30)],[s("span","subtract","{{end}}","{{start}}"),s("p","divide","{{pause}}",60),s("answer","subtract","{{span}}","{{p}}")],"8.00","h")
calc("weekly_hours","Wochenstunden","Gleich lange Arbeitstage hochrechnen.",[n("hours","Stunden/Tag",7.5),n("days","Tage",5)],[s("answer","multiply","{{hours}}","{{days}}")],"37.50","h")
calc("finish_hour","Feierabend rechnerisch","Beginn plus Dauer und Pause (Dezimalstunden).",[n("start","Beginn",8),n("hours","Arbeitsstunden",7.5),n("pause","Pause Minuten",30)],[s("p","divide","{{pause}}",60),s("end","add","{{start}}","{{hours}}"),s("answer","add","{{end}}","{{p}}")],"16.00","h")
calc("focus_blocks","Fokusblock-Zeit","Anzahl Blöcke mal Dauer.",[n("count","Blöcke",4),n("mins","Minuten je Block",25)],[s("answer","multiply","{{count}}","{{mins}}")],"100.00","min")
calc("pomodoro_plan","Pomodoro Gesamtzeit","Fokus plus Pause zwischen den Blöcken.",[n("blocks","Blöcke (mind. 1)",4),n("focus","Fokusminuten",25),n("break","Pausenminuten",5)],[s("gaps","subtract","{{blocks}}",1),s("focusall","multiply","{{blocks}}","{{focus}}"),s("breakall","multiply","{{gaps}}","{{break}}"),s("answer","add","{{focusall}}","{{breakall}}")],"115.00","min")
calc("time_buffer","Zeit mit Puffer","Geplante Dauer um Freipuffer ergänzen.",[n("duration","Dauer Minuten",45),n("buffer","Puffer Minuten",15)],[s("answer","add","{{duration}}","{{buffer}}")],"60.00","min")
calc("days_hours","Tage in Stunden","Dauer in Tagen ohne Kalender- oder DST-Bezug.",[n("days","Tage",2.5)],[s("answer","multiply","{{days}}",24)],"60.00","h")
# 04
cat="04 Text & Schreiben";icon="textformat"
single("wordcount","Wörter zählen","Durch Leerraum getrennte Wörter zählen.","Hallo liebe Welt","wordCount","3")
single("charcount","Zeichen zählen","Swift-Zeichen (Graphemcluster) zählen.","Hallo","length","5")
single("linecount","Zeilen zählen","Zeilen eines Texts zählen.","A\nB\nC","lineCount","3")
single("unique_lines","Doppelte Zeilen entfernen","Erste Vorkommen in ihrer Reihenfolge behalten.","A\nB\nA","uniqueLines","A\nB")
single("sort_lines","Zeilen sortieren","Zeilen lexikografisch sortieren.","C\nA\nB","sortLines","A\nB\nC")
single("empty_lines","Leere Zeilen entfernen","Nur Zeilen mit Inhalt behalten.","A\n\nB","nonemptyLines","A\nB")
single("normalize_space","Leerraum vereinheitlichen","Leerraumfolgen durch ein Leerzeichen ersetzen.","Hallo   Welt","normalizeSpace","Hallo Welt")
single("slug","URL-Kurzname erzeugen","ASCII-Slug aus einer Überschrift bilden.","Hallo Welt!","slug","hallo-welt")
add(cat,"replace_text","Suchen und ersetzen","Wörtlichen Suchtext ersetzen.",icon,[txt("source","Text","Hallo Welt",True),txt("find","Suchen","Welt"),txt("replacement","Ersetzen durch","Kit")],[s("result","replace","{{source}}","{{find}}","{{replacement}}")],"{{result}}","Hallo Kit")
add(cat,"two_texts","Textbausteine zusammenführen","Zwei Texte mit einem eigenen Trenner verbinden.",icon,[txt("a","Text A","Hallo"),txt("b","Text B","Welt"),txt("separator","Trenner"," – ")],[s("result","join","{{separator}}","{{a}}","{{b}}")],"{{result}}","Hallo – Welt")
# 05
cat="05 Studium & Lernen";icon="graduationcap"
calc("reading_plan","Leseplan","Seiten pro Lerntag aufrunden.",[n("pages","Seiten",87),n("days","Tage",5)],[s("daily","divide","{{pages}}","{{days}}"),s("answer","ceil","{{daily}}")],"18","Seiten/Tag",0)
calc("word_sections","Wortbudget pro Abschnitt","Zielumfang gleichmäßig verteilen.",[n("words","Wörter",2000),n("sections","Abschnitte",5)],[s("answer","divide","{{words}}","{{sections}}")],"400","Wörter",0)
template("study_schedule","Lernplan","Erstellt einen dreiteiligen Lernplan.",[txt("topic","Thema","Systemische Beratung"),txt("one","Einheit 1","Lesen"),txt("two","Einheit 2","Üben"),txt("three","Einheit 3","Wiederholen")],"# Lernplan: {{topic}}\n- [ ] {{one}}\n- [ ] {{two}}\n- [ ] {{three}}","[ ] Wiederholen","Lernplan.md")
template("source_notes","Quellennotiz","Notiz mit Quelle und eigenen Gedanken.",[txt("source","Quelle","Autor:in, Jahr"),txt("page","Seite","12"),txt("note","Eigene Notiz","Stichpunkte",True)],"# Quelle: {{source}}\nSeite: {{page}}\n\n{{note}}","Seite: 12","Quellennotiz.md")
template("cornell","Cornell-Notizen","Schlüsselbegriffe, Notizen und Zusammenfassung.",[txt("title","Thema","Seminar"),txt("cues","Schlüsselbegriffe","Begriffe",True),txt("notes","Notizen","Inhalt",True),txt("summary","Zusammenfassung","Fazit",True)],"# {{title}}\n## Schlüsselbegriffe\n{{cues}}\n## Notizen\n{{notes}}\n## Zusammenfassung\n{{summary}}","## Zusammenfassung","Cornell.md")
def csv_pair(id,title,summary,a,al,av,b,bl,bv,filename):
    add(cat,id,title,summary,icon,[txt(a,al,av,True),txt(b,bl,bv,True)],[s("ca","csvEscape","{{"+a+"}}"),s("cb","csvEscape","{{"+b+"}}")],al+","+bl+"\r\n{{ca}},{{cb}}",'"'+av+'"',filename)
csv_pair("flashcard","Lernkarte als CSV","Frage und Antwort zum Weiterverwenden.","q","Frage","Was ist Reflexion?","a","Antwort","Nachdenken über Handeln","Lernkarte.csv")
csv_pair("glossary","Glossareintrag","Begriff und Definition als CSV.","term","Begriff","Partizipation","definition","Definition","Beteiligung","Glossar.csv")
template("research_log","Rechercheprotokoll","Dokumentiert Suchbegriff, Quelle und Ergebnis.",[txt("term","Suchbegriff","Thema"),txt("source","Quelle","Bibliothek"),txt("result","Ergebnis","Notizen",True)],"# Recherche: {{term}}\nQuelle: {{source}}\n## Ergebnis\n{{result}}","Quelle: Bibliothek","Recherche.md")
template("seminar_prep","Seminarvorbereitung","Vorwissen, Fragen und Ziele strukturieren.",[txt("subject","Seminar","Ethik"),txt("prior","Vorwissen","Vorwissen",True),txt("questions","Fragen","Fragen",True),txt("goals","Ziele","Ziele",True)],"# {{subject}}\n## Vorwissen\n{{prior}}\n## Fragen\n{{questions}}\n## Ziele\n{{goals}}","## Fragen","Seminar.md")
template("assignment_check","Abgabe-Checkliste","Eigene Schritte einer Abgabe dokumentieren.",[txt("title","Aufgabe","Hausarbeit"),txt("due","Termin","Datum"),txt("check","Weitere Prüfung","Quellen prüfen")],"# {{title}} – {{due}}\n- [ ] Inhalt prüfen\n- [ ] Format prüfen\n- [ ] {{check}}\n- [ ] Abgeben","Quellen prüfen","Abgabe.md")
# 06
cat="06 Entwicklung & Daten";icon="curlybraces"
single("base64_encode","Base64-Encoder","UTF-8-Text nach Base64 kodieren.","Kit","base64Encode","S2l0")
single("base64_decode","Base64-Decoder","Base64 wieder als UTF-8 lesen.","S2l0","base64Decode","Kit")
single("url_encode","URL-Parameter kodieren","Einzelnen URL-Parameter prozentkodieren.","Hallo Welt","urlEncode","Hallo%20Welt")
single("url_decode","URL-Parameter dekodieren","Prozentkodierten Text lesen.","Hallo%20Welt","urlDecode","Hallo Welt")
single("sha256","SHA-256 Prüfsumme","Lokalen SHA-256-Textdigest berechnen.","abc","sha256","ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
single("json_format","JSON formatieren","JSON lokal validieren und lesbar einrücken.",'{"a":1}',"jsonPretty",'"a"')
single("json_minify","JSON kompakt","JSON lokal validieren und komprimieren.",'{ "a" : 1 }',"jsonCompact",'{"a":1}')
csv_pair("csv_keyvalue","CSV-Schlüsselwert","Zwei CSV-Zellen sicher quotieren.","key","Schlüssel","name","value","Wert","Kit","Daten.csv")
add(cat,"query_string","URL-Query erstellen","Zwei Schlüssel und Werte sicher kodieren.",icon,[txt("keya","Schlüssel 1","q"),txt("valuea","Wert 1","Hallo Welt"),txt("keyb","Schlüssel 2","lang"),txt("valueb","Wert 2","de")],[s("ka","urlEncode","{{keya}}"),s("va","urlEncode","{{valuea}}"),s("kb","urlEncode","{{keyb}}"),s("vb","urlEncode","{{valueb}}")],"?{{ka}}={{va}}&{{kb}}={{vb}}","?q=Hallo%20Welt&lang=de")
add(cat,"json_string","JSON-String escapen","Text als korrekt quotierten JSON-String ausgeben.",icon,[txt("source","Text",'Ein "Zitat"',True)],[s("result","jsonEscape","{{source}}")],"{{result}}","Zitat")
# 07
cat="07 Reisen & Mobilität";icon="airplane"
calc("fuel_cost","Kraftstoffkosten","Strecke, Verbrauch und Preis kalkulieren.",[n("km","Kilometer",300),n("consumption","Liter/100 km",6),n("price","€/Liter",1.8)],[s("ratio","divide","{{km}}",100),s("liters","multiply","{{ratio}}","{{consumption}}"),s("answer","multiply","{{liters}}","{{price}}")],"32.40","€")
calc("fuel_consumption","Verbrauch pro 100 km","Verbrauch aus Strecke und Litern.",[n("liters","Liter",42),n("km","Kilometer",700)],[s("rate","divide","{{liters}}","{{km}}"),s("answer","multiply","{{rate}}",100)],"6.00","l/100 km")
calc("travel_speed","Durchschnittsgeschwindigkeit","Strecke durch Fahrzeit.",[n("distance","Kilometer",120),n("hours","Stunden",2)],[s("answer","divide","{{distance}}","{{hours}}")],"60.00","km/h")
calc("travel_duration","Fahrzeit grob","Strecke durch angenommene Geschwindigkeit.",[n("distance","Kilometer",150),n("speed","km/h",75)],[s("answer","divide","{{distance}}","{{speed}}")],"2.00","h")
calc("daily_travel_budget","Reisebudget pro Tag","Gesamtbudget auf Reisetage verteilen.",[n("budget","Budget",360),n("days","Tage",6)],[s("answer","divide","{{budget}}","{{days}}")],"60.00","€/Tag")
template("trip_packing","Reise-Packliste","Ergänzbare Packliste für eine Reise.",[txt("destination","Ziel","Reiseziel"),txt("item","Zusätzlich","Ladegerät")],"# Packliste: {{destination}}\n- [ ] Dokumente\n- [ ] Kleidung\n- [ ] Hygiene\n- [ ] {{item}}","Ladegerät","Packliste.md")
calc("manual_exchange","Währungsumrechnung manuell","Mit einem selbst eingegebenen Kurs, ohne Live-Daten.",[n("amount","Ausgangsbetrag",100),n("rate","Zielwährung je Einheit",1.1)],[s("answer","multiply","{{amount}}","{{rate}}")],"110.00","Zielwährung")
calc("commute_month","Pendelstrecke im Monat","Hin- und Rückfahrt mal Anzahl Tage.",[n("one","Einzelstrecke km",12),n("days","Tage",18)],[s("roundtrip","multiply","{{one}}",2),s("answer","multiply","{{roundtrip}}","{{days}}")],"432.00","km")
template("travel_itinerary","Reise-Tagesplan","Drei Stationen mit Zeitangabe dokumentieren.",[txt("day","Datum","Tag 1"),txt("am","Vormittag","Anreise"),txt("pm","Nachmittag","Spaziergang"),txt("evening","Abend","Abendessen")],"# {{day}}\n- Vormittag: {{am}}\n- Nachmittag: {{pm}}\n- Abend: {{evening}}","Abendessen","Reiseplan.md")
calc("walking_distance","Gehstrecke schätzen","Tempo mit Dauer multiplizieren.",[n("speed","km/h",4),n("minutes","Minuten",45)],[s("hours","divide","{{minutes}}",60),s("answer","multiply","{{speed}}","{{hours}}")],"3.00","km")
# 08
cat="08 Wohnen & DIY";icon="house"
calc("wall_area","Wandfläche netto","Rechteckige Wandfläche minus Öffnungen.",[n("width","Breite m",5),n("height","Höhe m",2.5),n("openings","Öffnungen m²",2)],[s("gross","multiply","{{width}}","{{height}}"),s("answer","subtract","{{gross}}","{{openings}}")],"10.50","m²")
calc("paint_liters","Farbmenge schätzen","Fläche mal Anstriche geteilt durch Ergiebigkeit.",[n("area","Fläche m²",40),n("coats","Anstriche",2),n("coverage","m²/Liter",10)],[s("total","multiply","{{area}}","{{coats}}"),s("answer","divide","{{total}}","{{coverage}}")],"8.00","l")
calc("floor_area","Rechteckige Bodenfläche","Länge mal Breite.",[n("length","Länge m",4.5),n("width","Breite m",3)],[s("answer","multiply","{{length}}","{{width}}")],"13.50","m²")
calc("wallpaper_rolls","Tapetenrollen grob","Fläche durch nutzbare Fläche je Rolle, aufgerundet; Rapport separat einplanen.",[n("area","Fläche m²",35),n("coverage","Nutzbare m²/Rolle",5)],[s("raw","divide","{{area}}","{{coverage}}"),s("answer","ceil","{{raw}}")],"7","Rollen",0)
calc("tile_count","Fliesenbedarf","Fläche pro Fliese plus Verschnitt und Aufrundung.",[n("area","Fläche m²",9),n("tile","Fliesenfläche m²",0.25),n("waste","Verschnitt %",10)],[s("count","divide","{{area}}","{{tile}}"),s("r","divide","{{waste}}",100),s("factor","add",1,"{{r}}"),s("raw","multiply","{{count}}","{{factor}}"),s("answer","ceil","{{raw}}")],"40","Stück",0)
calc("box_volume","Volumen eines Quaders","Innenmaße in cm nach Liter umrechnen.",[n("l","Länge cm",40),n("w","Breite cm",30),n("h","Höhe cm",20)],[s("base","multiply","{{l}}","{{w}}"),s("cm3","multiply","{{base}}","{{h}}"),s("answer","divide","{{cm3}}",1000)],"24.00","l")
calc("electric_energy","Stromverbrauch","Leistung in Watt mal Nutzungsstunden, in kWh.",[n("watt","Watt",1000),n("hours","Stunden",2.5)],[s("wh","multiply","{{watt}}","{{hours}}"),s("answer","divide","{{wh}}",1000)],"2.50","kWh")
calc("electric_cost","Stromkosten","Verbrauch mal selbst eingegebenem Tarif.",[n("energy","kWh",12),n("price","€/kWh",0.35)],[s("answer","multiply","{{energy}}","{{price}}")],"4.20","€")
calc("water_volume","Wasserverbrauch","Durchfluss mal Zeit.",[n("flow","Liter/Minute",8),n("minutes","Minuten",5)],[s("answer","multiply","{{flow}}","{{minutes}}")],"40.00","l")
calc("soil_liters","Erde fürs Hochbeet","Rechteckiges Volumen in Metern nach Liter.",[n("length","Länge m",1.2),n("width","Breite m",0.8),n("depth","Tiefe m",0.3)],[s("base","multiply","{{length}}","{{width}}"),s("volume","multiply","{{base}}","{{depth}}"),s("answer","multiply","{{volume}}",1000)],"288.00","l")
# 09
cat="09 Kreativ & Medien";icon="camera"
calc("aspect_decimal","Seitenverhältnis dezimal","Breite geteilt durch Höhe.",[n("w","Breite",1920),n("h","Höhe",1080)],[s("answer","divide","{{w}}","{{h}}")],"1.78",":1")
calc("resize_width","Proportionale Bildbreite","Neue Breite bei gewünschter Höhe.",[n("w","Originalbreite",1920),n("h","Originalhöhe",1080),n("target","Zielhöhe",720)],[s("ratio","divide","{{target}}","{{h}}"),s("answer","multiply","{{w}}","{{ratio}}")],"1280","px",0)
calc("resize_height","Proportionale Bildhöhe","Neue Höhe bei gewünschter Breite.",[n("w","Originalbreite",1920),n("h","Originalhöhe",1080),n("target","Zielbreite",960)],[s("ratio","divide","{{target}}","{{w}}"),s("answer","multiply","{{h}}","{{ratio}}")],"540","px",0)
calc("print_width","Druckgröße in cm","Pixel und DPI in Zentimeter umrechnen.",[n("pixels","Pixel",3000),n("dpi","DPI",300)],[s("inch","divide","{{pixels}}","{{dpi}}"),s("answer","multiply","{{inch}}",2.54)],"25.40","cm")
calc("raw_image_size","Unkomprimierte Bildgröße","Pixel mal Bytes pro Pixel; dezimale MB.",[n("w","Breite",1920),n("h","Höhe",1080),n("bpp","Bytes pro Pixel",4)],[s("pixels","multiply","{{w}}","{{h}}"),s("bytes","multiply","{{pixels}}","{{bpp}}"),s("answer","divide","{{bytes}}",1000000)],"8.29","MB")
calc("video_size","Videodateigröße schätzen","Konstante Bitrate und Dauer, ohne Container-Overhead.",[n("rate","Mbit/s",10),n("seconds","Sekunden",60)],[s("bits","multiply","{{rate}}","{{seconds}}"),s("answer","divide","{{bits}}",8)],"75.00","MB")
calc("video_frames","Video-Frames","Bildrate mal Dauer.",[n("fps","Frames/s",24),n("seconds","Sekunden",12)],[s("answer","multiply","{{fps}}","{{seconds}}")],"288","Frames",0)
calc("font_scale","Typografie-Skalierung","Schriftgröße mit Skalierungsfaktor.",[n("size","Ausgangsgröße pt",16),n("factor","Faktor",1.25)],[s("answer","multiply","{{size}}","{{factor}}")],"20.00","pt")
template("design_brief","Design-Briefing","Zielgruppe, Stil, Deliverable und Anforderungen.",[txt("project","Projekt","Kit"),txt("audience","Zielgruppe","iPad-Nutzende"),txt("style","Stil","Minimal"),txt("deliverable","Ergebnis","Entwurf",True)],"# {{project}}\n## Zielgruppe\n{{audience}}\n## Stil\n{{style}}\n## Ergebnis\n{{deliverable}}","## Zielgruppe","Briefing.md")
template("photo_shotlist","Foto-Shotlist","Drei geplante Motive strukturieren.",[txt("project","Projekt","Fotos"),txt("a","Motiv 1","Detail"),txt("b","Motiv 2","Übersicht"),txt("c","Motiv 3","Porträt")],"# {{project}}\n- [ ] {{a}}\n- [ ] {{b}}\n- [ ] {{c}}","[ ] Übersicht","Shotlist.md")
# 10
cat="10 Organisation & Kommunikation";icon="list.clipboard"
template("meeting_minutes","Besprechungsprotokoll","Agenda, Entscheidungen und Aufgaben dokumentieren.",[txt("title","Besprechung","Team"),txt("agenda","Agenda","Themen",True),txt("decisions","Entscheidungen","Beschlüsse",True),txt("todos","Aufgaben","Aufgaben",True)],"# {{title}}\n## Agenda\n{{agenda}}\n## Entscheidungen\n{{decisions}}\n## Aufgaben\n{{todos}}","## Entscheidungen","Protokoll.md")
template("meeting_agenda","Agenda vorbereiten","Besprechung mit drei Agenda-Punkten.",[txt("title","Titel","Meeting"),txt("a","Punkt 1","Check-in"),txt("b","Punkt 2","Diskussion"),txt("c","Punkt 3","Nächste Schritte")],"# {{title}}\n1. {{a}}\n2. {{b}}\n3. {{c}}","3. Nächste Schritte","Agenda.md")
template("shopping_list","Einkaufsliste nach Bereichen","Lebensmittel, Haushalt und Sonstiges.",[txt("food","Lebensmittel","Brot",True),txt("home","Haushalt","Seife",True),txt("other","Sonstiges","Stifte",True)],"# Einkauf\n## Lebensmittel\n{{food}}\n## Haushalt\n{{home}}\n## Sonstiges\n{{other}}","## Haushalt","Einkauf.md")
template("event_plan","Veranstaltungsablauf","Drei Phasen einer Veranstaltung dokumentieren.",[txt("title","Veranstaltung","Treffen"),txt("setup","Aufbau","09:00"),txt("start","Beginn","10:00"),txt("end","Ende","12:00")],"# {{title}}\nAufbau: {{setup}}\nBeginn: {{start}}\nEnde: {{end}}","Beginn: 10:00","Ablauf.md")
template("task_brief","Aufgabenbriefing","Verantwortung, Ergebnis und Frist.",[txt("title","Aufgabe","Projekt"),txt("owner","Verantwortlich","Team"),txt("due","Frist","Freitag"),txt("done","Ergebnis","Fertig",True)],"# {{title}}\nVerantwortlich: {{owner}}\nFrist: {{due}}\n## Ergebnis\n{{done}}","Frist: Freitag","Aufgabe.md")
template("handover","Übergabenotiz","Status, offene Punkte und nächste Schritte.",[txt("title","Thema","Projekt"),txt("status","Status","In Arbeit",True),txt("open","Offen","Offene Punkte",True),txt("next","Nächster Schritt","Prüfen",True)],"# Übergabe: {{title}}\n## Status\n{{status}}\n## Offen\n{{open}}\n## Nächster Schritt\n{{next}}","## Offen","Uebergabe.md")
template("bugreport","Fehlerbericht","Reproduktion und erwartetes/tatsächliches Verhalten.",[txt("title","Titel","Fehler"),txt("steps","Schritte","1. Öffnen",True),txt("expected","Erwartet","Funktioniert",True),txt("actual","Tatsächlich","Fehler",True)],"# {{title}}\n## Schritte\n{{steps}}\n## Erwartet\n{{expected}}\n## Tatsächlich\n{{actual}}","## Tatsächlich","Fehlerbericht.md")
calc("weighted_score","Gewichtete Bewertung","Zwei Bewertungen mit Gewichten mitteln.",[n("a","Bewertung A",8),n("wa","Gewicht A",2),n("b","Bewertung B",5),n("wb","Gewicht B",1)],[s("aw","multiply","{{a}}","{{wa}}"),s("bw","multiply","{{b}}","{{wb}}"),s("total","add","{{aw}}","{{bw}}"),s("weights","add","{{wa}}","{{wb}}"),s("answer","divide","{{total}}","{{weights}}")],"7.00")
csv_pair("inventory","Inventar-Eintrag","Gegenstand und Anzahl als CSV-Zeile.","name","Gegenstand","Kabel","amount","Anzahl","3","Inventar.csv")
template("weekly_review","Wochenrückblick","Erfolge, Herausforderungen und nächste Priorität.",[txt("win","Erfolg","Projekt abgeschlossen",True),txt("challenge","Herausforderung","Zeitplanung",True),txt("next","Priorität","Nächste Woche",True)],"# Wochenrückblick\n## Erfolge\n{{win}}\n## Herausforderungen\n{{challenge}}\n## Priorität\n{{next}}","Projekt abgeschlossen","Wochenrueckblick.md")
assert len(items)==100 and len({i["skill"]["id"] for i in items})==100
from collections import Counter
assert set(Counter(i["category"] for i in items).values())=={10}
def main():
    base=ROOT/"Skill-Katalog"
    base.mkdir(exist_ok=True)
    links=["# 100 zusätzliche Skills","", "Alle Definitionen sind lokal ausführbare Skill-Workflows. Im Repository liegen sie in zehn direkt importierbaren Ordnern. Die App bietet einen durchsuchbaren Katalog.",""]
    category=None
    for item in items:
        cat=item["category"]; spec=item["skill"]
        folder=base/cat.split(" ",1)[0]; folder.mkdir(exist_ok=True)
        f=folder/(spec["id"]+".json")
        f.write_text(json.dumps(spec,ensure_ascii=False,indent=2)+"\n")
        if cat != category: links.extend(["","## "+cat,""]); category=cat
        links.append(f'- [{spec["title"]}]({folder.name}/{f.name}) — {spec["summary"]}')
    (base/"README.md").write_text("\n".join(links)+"\n")
    catalog=[{k:v for k,v in item.items() if k!="expected"} for item in items]
    serialized=json.dumps(catalog,ensure_ascii=False,separators=(",",":"))
    (ROOT/"Kit.swiftpm/Sources/Kit/CatalogData.swift").write_text('// Generated by scripts/generate_catalog.py. Do not edit by hand.\nimport Foundation\nenum CatalogData {\n    static let json = #"""\n'+serialized+'\n"""#\n}\n')
    (base/"reference-fixtures.json").write_text(json.dumps({i["skill"]["id"]:i["expected"] for i in items},ensure_ascii=False,indent=2)+"\n")
if __name__=="__main__": main()
