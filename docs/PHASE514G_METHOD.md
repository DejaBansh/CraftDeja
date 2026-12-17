# Phase 5.14G · Methode und Grenzen

Stand 17.12.2026 · Nur isoliertes Testaddon. [Ergebnisse und Entscheidung](PHASE514G_RESULTS.md) · [Abnahmematrix](PHASE514G_MATRIX.tsv).

## Vergleichsbasis

Technischer F-Stand 9985fc06fd1504391c9ff3454b02636b56c5d90f, dessen Build e2be2fc0a90fecc8a5310d8f68060db72c57b67f, ZIP C729ACA5D8B53129FC3F956C2BD6B39EB24D418347D2524E68EFC5ABF4979B03. development 9bfc9c065871e1b4e552eb19753d5e51c8198175 als organisatorische Referenz, keine Integration. Reale Daten ausschließlich als Text mit geprüftem Digest. Nachstellung in Lua 5.1 mit synthetischen Eingaben. Die Logs der Nachstellung belegen weder echte Clientereignisse noch die Ursache einer historischen Zeitspitze.

## G.1 · Rezeptidentität und Farben

Forever 1.60.1.71427, 16001. Lokaler Blizzard-Export unter Interface/AddOns.

- Blizzard_APIDocumentationGenerated/TradeSkillUITypesDocumentation.lua, Z. 84, 91–94 und um 394. relativeDifficulty kann fehlen. Optimal=0, Medium=1, Easy=2, Trivial=3. Grün entspricht Easy. Null ist ein valider Index. false und fehlend liefern keine Farbe. learned, canSkillUp und numSkillUps sind eigenständige Angaben.
- Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua, Z. 253–318. Anzeige abhängig von Listenzeile bzw. höchstem erlerntem Rang, Verfügbarkeit und canSkillUp. Die Zuordnung von Easy/Medium/Optimal zu den sichtbaren Stufen belegt keine künftigen Grenzen. Insbesondere fehlt der Beweis, dass die Vorschau eines ungelernten Rezepts die Farbe nach Erwerb bindend vorhersagt.
- F-Export und Logger in SkillView mit SkillData abgeglichen. Reihenfolge aktuelle Farbe, Katalogfarbe. Eigener Beruf 171, 78/150, Bonus 0, effektiv 78. Aktuelle Zeile über GetAllRecipeIDs/GetRecipeInfo, Abgleich mit Lernprofil und Rezept-ID. Bei diesen drei Rezepten keine unabhängig bestätigte Live-Produktzuordnung aus einem Schema. Produkt-IDs sind Referenzen. Je 16 wiedergegebene Befunde können dieselbe Profilbeobachtung verwenden. Keine unabhängigen Messreihen und kein Beweis gegen einen veralteten Clientcache.
- src/Data/Catalog.lua, abgeleitete Testdaten und DATA_SOURCES.md Z. 116–133. Schwellen ab der Grenze inklusive. Rohtripel mit erstem Wert 1 verwendet den dritten als Gelb und einen abgeleiteten Grünwert. Bei passender Mittelpunktsregel kann der erste Wert Gelb sein. Die drei Konflikte haben als Rohtripel die letzten drei Werte der angegebenen Folge, rangeVerified ist nicht bestätigt. Kein zusätzlich versionierter Ursprungsgenerator gefunden, der diese Intervalle für 71427 verifiziert. Projektvarianten liefern keine unabhängige Bestätigung.

|Spell → Produkt|Anforderung / gelb / grün / grau|Client / Katalog bei 78|Befund|
|---|---|---|---|
|2332 → 2456|40 / 55 / 70 / 110|1 gelb / grün|Grün ab 70 widerspricht der aktuellen Vorschau.|
|2334 → 2458|50 / 65 / 80 / 120|0 orange / gelb|Gelb ab 65 widerspricht Optimal.|
|2335 → 2459|60 / 75 / 90 / 130|0 orange / gelb|Gelb ab 75 widerspricht Optimal. Vorlage 2555 ist kein Besitznachweis.|
|7183 → 5997|1 / 55 / 75 / 95|grün / grün|Kontrolle, Rohwerte 28 / 55 / 95. Keine feste Chance.|

Bei allen drei Abweichungen learned=false, canSkillUp=true, ein Punkt angegeben. Weder Vertauschung noch Bonus, eine einzelne Grenzinklusion oder verlorener Enumwert 0 erklären das Muster. Ursache der Abweichung zwischen Vorschau und Intervallen offen. Kein Verschieben von Katalogwerten. Ein raw_match an einem Punkt erlaubte bislang einen Bereichswechsel. G belässt die Markierung als Indiz, sperrt aber jede Projektion aus dem Widerspruch. Begrenztes color_evidence-Protokoll zur passiven Nachprüfung von Stufe, Bonus, Rohdaten, Quelle, Produkt und Erfassungsstand. Bei neuem Skill oder Profil erneut prüfen. Keine universelle Prozentableitung.

Verify514G verwendet denselben Aufnahmeweg für beide Pakete. Drei IDs × fünf Lern-/Angebotslagen × fünf Strategien × zwei Farbsituationen je Paket. Nur die Testattrappe stellt im zweiten Durchgang Übereinstimmung her. Auch das aktive Lehrerangebot für 2335 ist künstlich. Konflikt sperrt in allen Modi. Bei Übereinstimmung sind gelernt und gültiges Angebot zugelassen. Gesperrt bleibt unavailable, ohne Angebot und bei Historie 2332/2334 unlearned, 2335 market. In allen 300 Läufen bleibt der gewählte Pfad siebenmal 7183. Ein allgemeiner Nulleffekt ist daraus nicht ableitbar. COLORS.tsv enthält die Einzelentscheidungen.

## G.2 bis G.4 · Ein Plan und zwei Zeitbezüge

Guide übergibt den sichtbaren Bereich an SkillView. Übersicht und fünf Seiten greifen auf dieselbe Berechnung zu. V.current prüft Generation, bestätigtes Ziel, Modus, Beruf, eigenes Fenster, Profil inkl. Rezeptzustand und Skill, Zugangs- und Preisgültigkeit, Geld, Bestand und Clientstatus. Modell und Änderungen invalidieren über die Generation. Unfertige Erfassung und laufender Scan sperren die Übernahme. Explizites Neuberechnen bleibt möglich. Kein zweiter Solver, kein Leerlaufpolling. Eingaben im Entwurf sind keine Bestätigung. Verlust der unmittelbaren Clientfreigabe erlaubt höchstens eine Aussage zur Materialdeckung. Scanfehler, Fremdverkehr und laufende Aufträge haben Vorrang.

value vergleicht Verbrauch, cash Auszahlungen, reliable die Farbbewertung ohne Garantie, few die Anzahl der Herstellungsaktionen, profit den bewertbaren Nettoaufwand. Bei unvollständiger Bewertung nennen die Texte den Rückfall auf Deckung und Lücken. Ein gleiches Ergebnis ist keine Ersparnis. Der in Blizzard markierte Manatrank belegt weder einen vergleichbaren Angebotspreis noch niedrigere Gesamtkosten. Nur gleiche Ziele, Quellen und belegbare Zahlungen vergleichen.

SkillAccess bewahrt im bestehenden Speicher zusätzlich skillHints Version 1, begrenzt auf sechs Besuchsstände mit je höchstens 512 Zeilen. Nur passender Charakter, Build, Markt, Fraktion und Angebot. Alteinträge ohne hinreichenden Kontext begründen keinen Preis. Unbekannte Schemas liefern keine neuen Zusagen. Das jüngste passende Angebot dient nach Besuchsende nur zur Orientierung mit Zeitpunkt. Auch ein zweiter Anbieter, ausverkaufte Ware oder eine lückenhafte Liste darf keine frühere Zahlung reaktivieren. Trainerhinweise, Berufsskill, Rang und Gebühren getrennt prüfen. Kein Export der privaten Besitzerkennung. Kein neuer SavedVariables-Name.

Je Material zwei zusammenhängende Zeilen, Summen getrennt, Seitenindex begrenzt. Ausstehende und fehlende Preisbelege sind keine Fehlstücke. Bedingter NPC-Ankauf ist getrennt von Materialeinkauf, AH-Wert und Buchung. Im Modell 146 K bestehender Verbrauchswert (70 + 70 + 6), 20 K Kauf, möglicher Erlös 35 K, 4 K Rest. Zahlungsstrom nur aus neuem Verkauf und Einkauf +15 K. Gegen Direktverkauf der verbrauchten Zutaten und mit Verwertung des Rests 146 + 20 − 35 − 4 = 127 K Nachteil. Altbestand 16 × 5 = 80 K separat. Vor Beginn 20 K nötig, Lücke 0 K. Ohne geöffneten Händler und sonstigen gültigen Beleg sind Zahlung und Kapital unbekannt. Keine Buchung oder Marktgewinnzusage.

## G.5 · Messdefinition

Journal akkumuliert beendete gemessene Planungsblöcke vor Rotation. Bereits gemessene Blöcke bleiben bei späterem Fehler oder Abbruch erhalten. Ohne beendete Messung kein künstlicher Nullblock. Dauer auf ganze ns gerundet, keine Behauptung einer ns-Uhr. Summe, Anzahl, >8 ms und ≥16 ms, bei Gleichstand erster Höchstwert mit Version, Beruf, Abstand, Anlass, Modus und letzter bekannter Phase. Phase ist kein Verursachungsnachweis. Anzeige und Protokollierung separat. Maximal 16 Detailpläne und 48 kompakte Einträge. Zusammenlegung, verlorene Läufe und ausgelassene Zeilen getrennt. Alte Sitzungen haben kein rekonstruierbares Gesamtmaximum.

Measure514G misst beide exakten ZIPs mit demselben synthetischen Lasttreiber, verwirft für den Lastvergleich den wiederverwendbaren Plan. Eine Aufwärmung je Gruppe, dann drei Stichproben je Beruf/Abstand/Modus. Fokus 333, +25, value mit 120 Wiederholungen. Kaltstart separat im neuen Prozess ohne Vorlauf. Windows Lua 5.1 os.clock, beobachtete 1-ms-Stufen, verstrichene Modellzeit mit Messaufwand. Perzentile als aufgerundeter Rang aller Einzelblöcke. Nachlauf, Mock-API, Projektion, Policy und Journal sind Teilmessungen mit möglicher Überlappung. Heap inklusive Harness, Spitzen nur Stichproben, GC nur im Test. Keine Aussage zu Client-FPS, reiner CPU-Zeit oder verursachender Einzeloperation. Kein Eingriff in die Client-GC. Breite 6, 1600 gemeinsame Expansionen, 128 Fortsetzungen je Block, 600 Blöcke, 0,7 s aktive Zeit, Abschlussreserve und kooperatives Ziel 1,3 ms bleiben erhalten.
