# Phase 5.14E · Wirtschaftliche Skillwege

## Passiver Live-Nachweis 5.14D

Forever 1.60.1.71427 / Interface 16001. Der nur lesend geprüfte private Sitzungsexport vom 17.12.2026 um 06:33 umfasst sechs Rechnungen in 18 Blöcken, zusammen 21,157 ms aktiv, Spitze 1,341 ms. Keine Fehler, Abbrüche, Auslassungen oder eigenen AH-Sendungen. Alchimie 78/150, gespeichertes Ziel 85, 99.680 Kupfer. Alle sechs Wege verwenden Rezept 7183 für sieben Aktionen unter der +1-Annahme. 18 Silberblatt, 8 Friedensblumen, 6 Leere Phiolen ermöglichen sechs Aktionen aus der Tasche. Eine Phiole fehlt.

|Anlass|Modellversuche im Mittel|80/90/95 %|Zahlung|
|---|---:|---|---|
|Erstes Öffnen|offen|offen|offen|
|50 %|14|17/19/21|offen|
|75 %|9,333333|11/12/13|offen|
|Aus|offen|offen|offen|
|Kor'geld geöffnet|offen|offen|20 Kupfer für 5, Rest 4|
|Geschlossen|offen|offen|offen|

Die beiden Verteilungen beschreiben genau einen Punkt bei Erfolg unter unbegrenzter Versorgung. Beide ließen den realen Bedarf unverändert. Die wiederhergestellte Einzelbeobachtung 0/1 bei 78 und die historische Summe von drei Punkten bei acht Herstellungen seit 75 sind deskriptiv. Daraus folgen weder eine Skillchance noch acht heute vorhandene Elixiere. Keine Herstellung in diesem Lauf. Die stochastische Gesamtwegoptimierung mit qualifizierten echten Wahrscheinlichkeits- und Marktinformationen ist weiterhin nicht live belegt.

## Lokale Übergabe 5.14E

**Stand 17.12.2026** · Technischer Branch `codex/craftdeja-4x-phase514-start`. Getrennte Linien wurden vorab direkt auf GitHub geprüft. Technische Basis `f08a08486a18b9153d34b7f447a71ed72e649306`, development `9bfc9c065871e1b4e552eb19753d5e51c8198175`. Keine Integration der 3.x-Linie. Implementierung `8d0371a138304c87962d6c2a409020c5112a5582`, endgültiger Build **`20c3bdcaf7ddcefd57c06a6004fa95846a8bd154`**. Übergabecommit und vollständiger Diff stehen nach dem Dokumentationscommit lokal in HANDOVER.txt und PHASE514E.diff.

- Testversion `1.0.0-phase5.14E`, isoliertes CraftDejaForeverAHPhaseFive. Keine Installation oder produktive Preisfreigabe. Kein Push. [Methoden, Regelquellen und Reproduktion](PHASE514E_METHOD.md).
- Nur das Paket in `reports/tests/forever-phase5-14e/final/` gilt. Der frühere Suchvergleich im lokalen Vergleichsordner ist kein Installationskandidat.
- ZIP `CraftDejaForeverAHPhaseFive-1.0.0-phase5.14E.zip` · SHA256 `F883A4DF30981CE91984FC2C392333AB0D5430245AFDEC34FA08167719ACBABF`.
- [PACKAGE.json](evidence/forever-phase5-14e.json) · SHA256 `40F974DD8B32B7F7546B5A8084723EECF47A30D0EC8FC7D6B5028F086BA91233`.
- Zwei getrennte Bauten aus dem Buildcommit. ZIPs und Manifeste bytegleich. 41 Git-Eingaben, 29 sichere eindeutige Paketpfade mit verifizierten SHA256, 26 Lua-Dateien kompiliert. TOC 16001 und Ladereihenfolge geprüft. Drei bisherige Test-SavedVariables unverändert benannt.

## Was sich für den Spieler ändert

Über „Meine Spielweise“ oder die Strategiewahl im Skillbereich erreicht man **Möglichst gewinnbringend skillen**. Die Auswahl ist optional und wird wie die anderen vier Modi gespeichert. Überspringen setzt den bisherigen Standard `value`. `profit` stellt den Weg bis zum Ziel über eine spekulative Überproduktion. Eine teurere Herstellung darf bei ausreichend belegtem Erlös den Vorzug erhalten. Ohne Absatzbeleg führt der bloße AH-Mindestpreis zu keiner Gutschrift.

Der fünfte Reiter **Verkauf & Bilanz** zeigt den Ressourceneinsatz, den Zukauf samt Gebühren, das Startkapital, die erzeugten und weiterverwendeten Einheiten, verbleibende Ware, Händler- und AH-Beobachtungen, die Alternative und offene Angaben. Wo vorhanden erscheinen die Vergleichswerte aus dem Angebotsverlauf. Die Anzeige trennt planbare Erlöse, vorzufinanzierende Kosten und beobachtetes Gold. Die persönliche Bilanz übernimmt weder früher produzierte Einheiten als aktuellen Bestand noch eine Kontoveränderung als Gewinn.

Die vorhandene Preisbedarfsplanung berücksichtigt im Gewinnmodus nach den Materialpreisen auch offene Produktpreise der verglichenen Wege. Die manuelle Anforderung bleibt an den bekannten Scanner gebunden. 29 Ziele insgesamt, 0,50 Sekunden Zusatzpause, 128 Detailzeilen, Bereitschaft, Fremdverkehr, Vollkeys und Rückbau bleiben geschützt. Keine zusätzliche Nachricht durch Ansicht, Strategie, Buchführung oder Modellwechsel.

## Befunde und Korrekturen

- Gleiche Rezeptfolge bei unterschiedlicher Verwendung eines Zwischenprodukts wurde als identischer Grundweg erkannt. Die Bezugsentscheidung hat jetzt eine eigene Kennung. Modell mit Kosten 100, Wiederbeschaffung 40 und NPC-Wert 80 ergibt 60 Aufwand bei 140 vorzustreckenden Kupfern. Ohne geeigneten Rückkauf wird weiterverarbeitet.
- Ein Test mit fünf Alternativen deckte vier übersehene finanzierbare Wege auf. Ein Platz für eine liquide Fortsetzung innerhalb der sechs Suchplätze hat diese Lücke in der Hauptreihe geschlossen. Ein weiteres Problem waren preiswerte Präfixe, deren Fortsetzung teuer wurde. Ein vollständig bewerteter wirtschaftlicher Kandidat bleibt ebenfalls erhalten. Beim erneuten Test mit denselben Eingaben sank die maximale Abweichung zur Referenz von 435 auf 110,5 Kupfer im Hauptsatz und von 450,5 auf 131 im zweiten Satz. Keine Erhöhung des Budgets.
- Eine profitable Einstellung darf die Durchführung bei knappem Kapital nicht blockieren. Bei 110 vorhandenen, 100 Herstellung und 30 Kaution wählt das Modell bei belegtem NPC-Wert 20 den direkten Weg mit 100 Kapitaleinsatz und 80 Nettoaufwand.
- Bei positivem Erlösüberschuss im Fehlversuch gibt es keine wiederholte Überschussprämie. Fortschrittsfreie Angebote werden nicht zum künstlichen Gewinnweg. Ein wichtiger Gegenfall ist der Rückgang verfügbarer Nachfrage nach einem Fehlversuch. Dadurch kann sich das nächste Rezept ändern.
- Der neue Skillvergleich zeigt die AH-Schätzung ausdrücklich als hypothetischen Vergleich. Das Verkaufsjournal erfasst Hinweise getrennt von belegten Zahlungsvorgängen. Die Erfassung ist passiv und begrenzt. Es gibt keinen aktivierten Adapter zur automatischen Verbuchung echter Abholungen.

## Mathematische Pflichtfälle

Alle Preis-, Gebühren- und Chancenannahmen in A–V sind synthetisch. W ist ein Wiederholungstest in Lua mit beobachteten persönlichen Eingaben. Angaben in Kupfer.

|Fall|Geprüftes Ergebnis|
|---|---|
|A|100 − 35 = 65 je Aktion, 650 für zehn.|
|B|Eigenbestand im Wert von 100, Einkauf 0, möglicher Zufluss 60, Aufwand 40.|
|C|200 brutto, 10 Abzug, Kaution zurück, 190 netto, 90 Überschuss.|
|D|Erfolgszweig 190, Misserfolg 30, Mittel 110, möglicher Gewinn 10.|
|E|Ein Angebot 500 ohne Absatzquote bewirkt keine Gutschrift. Händlerwert 20, Aufwand 80.|
|F|100 + 15 − 50 = 65.|
|G|Zweiter Versuch nach verlorenen 10, zweite Kaution erstattet, Überschuss 80. Laufzeitüberschreitung gesperrt.|
|H|100 Geld, Einkauf 150, später 250, möglicher Gewinn 100. Vor dem Einkauf fehlen 50.|
|I|10 erzeugt, 6 verwendet, 4 × 25 = 100.|
|J|A 900, B 500. `value` wählt A und `profit` B.|
|K|A 80, B im Mittel zwei Versuche zu 30. B mit 60 bevorzugt.|
|L|3 × 100 + 7 × 20 = 440. Bei zwei schon gebundenen Plätzen nur 280.|
|M|Mit einmalig 300 Lerngebühr kostet B für zehn Punkte 700 gegen 800. Für fünf gewinnt A mit 400 gegen 500.|
|N|150 entgangener Rohstofferlös gegen 120 Produktwert ergibt 30 Nachteil bei Zahlung 0.|
|O|Reiner Nullfortschritt blockiert. Bei 1 % Fortschritt und 20 Überschuss beträgt der risikobegrenzte Entscheidungswert −0,2. Der sichere Weg mit 19 Überschuss hat Vorrang. Kein ausgewiesener Gewinn über den offenen Horizont.|
|P|20 erzeugt, 5 intern, 5 × 100 AH, 10 × 30 NPC. Anrechnung 800.|
|Q|Nach der ersten erfolglosen Skillaktion mit ausgeschöpfter Absatzstufe wechselt die Folgewahl von 2 auf 1. Bewerteter Aufwand 25.|
|R|Gestern 500 ergibt heute keinen belegten Preis. Frühere zugeordnete Eingänge bleiben im begrenzten Buch getrennt.|
|S|1.000 brutto, 50 Abzug. Vor Abholung 950 offen, 0 verfügbar. Danach einmalig 950, auch nach erneutem Laden.|
|T|Fünf Einheiten weniger und gleichzeitiger Goldanstieg erzeugen keine Verkaufsbuchung.|
|U|Erwartungswerte 120 bzw. 160. Die Bewertung der mittleren Menge mit 200 wäre im zweiten Modell falsch.|
|V|AH besser als 80 beim Händler erst oberhalb von 2/9 bzw. 22,222… % unter den vorgegebenen Annahmen.|
|W|78/150 → 85 mit 18/8/6 und 99.680 Kupfern. Sieben Aktionen, sechs sofort möglich, eine Phiole fehlt. Ein Gebinde 20 Kupfer, Rest vier. Ohne aktiven Beleg bleibt die Zahlung offen. Kein erfundener Ertrag.|

## Unabhängige Prüfung und Grenzen der Lösung

Python dient ausschließlich der Offline-Gegenrechnung. Je Reihe 3.200 Eingaben mit derselben Modellverteilung, erzeugt aus separaten Seeds. Keine Addition mit den Regressionen. Bei 500 Fällen ohne belastbare Verwertung je Lauf blieb der Nettoaufwand offen. Je 2.500 bewertbare kleine Fälle ohne Begrenzung entsprachen dem Referenzminimum. Zusätzliche 200 Fälle mit fünf Rezepten und sieben Schritten je Reihe erreichten Suchgrenzen. Die Referenz kennt die vollständigen Kosten aller zulässigen Mengenvektoren innerhalb der festgelegten Kapital- und Verwertungsregeln. Innerhalb der Hauptreihe wurden auch 500 stochastische Entscheidungen und 500 nichtlineare Ausgabemengen rational nachgerechnet.

|Kenngröße|5141705|5141807|
|---|---:|---:|
|Referenzminimum getroffen, von 2.700|2.695|2.696|
|Davon begrenzte Fälle, von 200|195|196|
|Mittlere Abweichung in begrenzten Fällen|1,5425|1,16|
|Mittlere Abweichung in allen bewertbaren Fällen|0,1143|0,0859|
|Schlechteste Abweichung|110,5|131|
|Übersehene finanzierbare Klasse|0|0|
|Gleiche Finanzierbarkeit D und E|2.535|2.526|
|E günstiger / gleich / teurer|673 / 1.861 / 1|663 / 1.863 / 0|
|Mittlere Ersparnis in dieser Gruppe|56,2143|54,7559|
|Nur E finanzierbar / nur D finanzierbar|165 / 0|174 / 0|
|Mittlere Verbesserung der 500 bedingten Skillmodelle|16,156|18,1387|
|Negative Modellkosten / davon vor Verkauf nicht finanzierbar|1.540 / 200|1.550 / 211|

Für die ausgewählten Wege gab es gegenüber der unabhängigen Nachbewertung keine Abweichungen bei den geprüften numerischen Kosten, Erlösen, Kapitalbeträgen oder Deckungszusagen. Vollständige Grundwege blieben erhalten und der Gewinnmodus hat keine globale Optimalität behauptet. Die Aussage gilt für die getesteten Eingaben. Für Hauptfall 3193 ergibt E mit Weg 5455554 einen Aufwand von −479,5 bei Kapital 165. Der D-Weg 5555555 ergibt nach derselben Verwertungsrechnung −590 bei Kapital 135. Die begrenzte Suche hat diese Alternative verloren. Der Einzelbefund ist eine reale Einschränkung des Näherungsverfahrens. Eine allgemeine Fehlerschranke oder Spielgewinnprognose folgt daraus nicht. Rohdaten für die Wiederholung stehen in den lokalen Unterordnern reference und validation.

## Regression und Performance

- 805 Windows-WoWLua-Spielertests, 0 Fehler und 0 übersprungen in 301,93 s, 331 Dateien, Release-Profil mit SkipBuild. Unveränderter produktiver Code. 545 native Queue-, 165 Adapter-, 6 Scanplan-, 14 Profit- und 15 Auftragsfälle. Getrennte Gruppen mit Überschneidungen.
- 38 Standardfälle am entpackten Testpaket, zusätzlicher Watch- und Skillpfad einschließlich 128/129/153 Zeilen, Wechsel des Datenstands, Teilabschluss, Fremdverkehr, unveränderter manueller Start und vollständiger Rückbau. Ältere individuelle private Scannerprotokolle wurden nicht erneut eingelesen.
- SkillData, SkillPlan, 5.14A, B, B.1, B.2 einschließlich 500 Suchqualitätsmodellen, Yelmak, Kor'geld, Erwerbsgrenzen, Rangwechsel, Farben, Reservierungen und Abbruch. Älterer B-Vergleich 11/12 exakt, maximale Abweichung 16. C mit 500 Modellen und 1.500 Quantilvergleichen. C.1 mit 1.000 Ereignisszenarien, beabsichtigt roter alter Kontrolle, neuer grüner Kontrolle und Prozesswechseln. D A–P und 2.000 stochastische Modelle. 1.461 Lösungen, 539 ohne erreichbare Lösung im Modell, 4.383 Quantilvergleiche und maximale numerische Differenz 5,69 × 10⁻¹⁴.
- 600 synthetische Verkaufsabläufe in zehn Familien einschließlich Doppelmeldung, Abbruch, ausstehender Zahlung, Teilverkauf, Rücklauf, Kaution, unbekannter Herkunft und fehlerhafter Datensätze. Drei getrennte Lua-Prozesse für S. Volles synthetisches Buch mit 64 offenen und 128 abgeschlossenen Einträgen, 132 Rotationen, serialisiert 23.031 Byte. Keine Messung privater Spieldaten.
- DE/EN, alle fünf Strategien, Überspringen, vorhandene Wahl, Reiter und Seiten, Szenarien und Reserven. 640×480, 1024×768 und 1920×1080. Je 183 Text-/Positionspaare in der Windows-Ersatzmessung Arial 12 px ohne Größenwarnung. Die tatsächliche Schrift im Client bleibt live zu prüfen.
- Der Modelltest für 1.000 Geld- und 1.000 Taschenereignisse im selben Bündel benötigte fünf Bestandslesungen, null neue Planungen und keine AH-Sendung. Im Belastungslauf 117 Starts, 114 Abschlüsse, drei erwartete Abbrüche. Weitere 35 Berufs- und 30 Szenariowechsel ohne verbliebene Timer oder zusätzliche AH-Sendung. Die 100 manuellen Wiederholungen im deutschen UI-Modell brauchten im Mittel 3,85 ms.
- Export mit Windows PowerShell 5.1.26100.9711, letzter abgeschlossener Lauf, ältere Sitzung, Archiv, Wiederverwendung und Verkaufszeilen. Modell-TXT D 137.068 Byte und E 150.257 Byte. Keine Änderung der Desktop-Verknüpfung oder echter Spielstände.

### Identische Katalogeingaben

Je 140 Berechnungen, sieben Berufe 171, 164, 165, 197, 202, 185, 333 mit vier Zielabständen und fünf Wiederholungen. Vollständige modellierte Lernlisten, identische synthetische Einkaufspreise und partielle NPC-Abdeckung. Alle 140 Grundwege je Variante vollständig. Je 95 Läufe an der Expansionsgrenze. Aktive Zeit in Millisekunden. P50 und P95 der 28 Zellenmediane sind keine Einzelblockquantile.

|Profil|+10 Ø|+25 Ø|+50 Ø|+100 Ø|Mittel|P50 / P95|höchster Block|
|---|---:|---:|---:|---:|---:|---:|---:|
|D value|19,171|26,743|31,286|37,657|28,714|28,5 / 44|3|
|E value|19,486|27,543|31,971|38,314|29,329|29,5 / 45|3|
|E profit|20,600|29,029|34,057|39,971|30,914|31,5 / 46|3|

E verbrauchte im unveränderten Modus rund 2,1 % mehr aktive Rechenzeit als D, im Gewinnmodus rund 7,7 % mehr als D. Höchste beobachtete Heap-Stichproben vor / am Ende / nach GC in KiB waren 5.907 / 15.822 / 5.912 für D, 5.985 / 16.357 / 5.989 für E value und 5.985 / 17.602 / 5.989 für E profit. Die Werte enthalten Lua und Testumgebung. Die Differenz nach GC von 77 KiB ist kein exakter Speicherbedarf im Spiel. Der Aufwand der Prüfumgebung und temporäre Allokationen sind nicht durchgängig isolierbar.

Bei 78→85 mit 50 Wiederholungen je Eingangssituation ergaben sich mittlere aktive Zeiten von 1,34/1,16 ms für D und 1,30/1,32 ms für E mit Händlerhistorie/geöffnetem Händler. Median je 1 ms, P95 und höchster Block 2 ms. Bei ca. 1 ms Messauflösung folgt daraus kein belastbarer Geschwindigkeitsgewinn.

Die Hauptreihe mit 3.200 Modellen benötigte inklusive Testtreiber und Dateiausgabe 5,246 s in E gegen 4,223 s in D. Blockmediane 1 ms, P95 2 ms, Maximum 3 ms. E verzeichnete 195.640 Expansionen, 2.060 stochastische Zustände, 27.801 verworfene Kandidaten und 87.837 Zusammenführungen bzw. Zustandstreffer. Unterschiedliche Zielsetzungen und Sucharbeit begrenzen die Vergleichbarkeit.

Die zehn 100-Punkte-Läufe des anspruchsvollen D-Modells und alle 20 dichten E-Stressfälle mit 128 Preisstaffeln, sieben Rezepten und bis zu acht Absatzstufen erreichten kontrolliert das gemeinsame Budget. Die stochastische Lösung blieb dort offen. Vollständiger Grundweg erhalten, keine Handlungsfreigabe. Messprotokoll in PERFORMANCE.txt. Keine E-Live-FPS gemessen.

## Nächster gemeinsamer Test nach gesonderter Freigabe

1. Nach später genehmigter Installation den unveränderten Charakter bei 78/150 verwenden. Eigenes Alchimiefenster öffnen, `/cdj-ahphasefive` und „BERUF SKILLEN“. Ziel 85, automatische Erstberechnung, normale Einstellung und aktueller Taschenbestand prüfen. Keine alte Produktmenge annehmen.
2. Auf „Gewinnbringend“ wechseln. „Verkauf & Bilanz“ mit „Material“ vergleichen. Bei 18/8/6 bleibt eine Phiole offen. Bei fehlenden Marktdaten oder fehlendem Preisbeleg muss die Anzeige offen bleiben. 50 %, 75 % und Aus einmal durchschalten. Keine Zusatzbestellung aus den Modellmengen.
3. Kor'geld normal öffnen. Bei unverändertem Angebot müssen 20 Kupfer, fünf Phiolen und vier Reststücke erscheinen. Einen gegebenenfalls verfügbaren NPC-Ankaufspreis für 5997 nur mit sichtbarer Referenz vergleichen. Händler schließen und auf Wegfall der aktuellen Kaufzusage achten. Wenn ohnehin eine eigene Auktion oder eine zugestellte Rechnung vorliegt, nur die vorhandene Übersicht ansehen. Keine Transaktion für den Test erzeugen.
4. Ursprüngliche Strategie wieder auswählen. Kein Scan, kein Lernen, kein Kauf, kein Verkauf, keine Herstellung und keine Postentnahme. Bei unerwarteter Aktion oder ungesicherter Gewinn- oder Geldzusage abbrechen. WoW regulär beenden und „CraftDeja Testbericht exportieren“ nutzen. Die Projektleitung prüft die eine aktuelle Sitzung.

**Freigabestand.** Bereit für einen gesondert freizugebenden passiven Test. Native Verkaufssignale, individuelle Bindungs- und Gebührenregeln, Teilabrechnung, reale Postzuordnung, tatsächliche Absatzdaten, echte Skillverteilungen, reale Blockzeiten und Schriftbild sind nicht live bestätigt. Produktiver Einsatz ist nicht abgenommen.
