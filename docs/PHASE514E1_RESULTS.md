# Phase 5.14E.1 · Prüfung des Händlerankaufs

17.12.2026 · Lokaler isolierter Testbuild für Forever 1.60.1.71427 / Interface 16001. Keine Installation oder Live-Ausführung. [Methode und Datenvertrag](PHASE514E1_METHOD.md)

## Herkunft und Referenz

- Basis und direkt gelesener technischer GitHub-Stand `b295aac68d8e89eb78d6412563f117694a8209c1`. Build E `20c3bdcaf7ddcefd57c06a6004fa95846a8bd154`. Dokumentationszweig development `9bfc9c065871e1b4e552eb19753d5e51c8198175`. Keine Integration.
- Build E.1 `92aaafa872fe4db3e77eb6c7f228ccd9437e6fc6`. Zwei separate Ausgaben aus diesem Commit ergaben identische ZIP- und Manifestbytes. [Manifest mit 29 Datei-SHA256 und 41 Git-Eingaben](evidence/forever-phase5-14e1.json).
- ZIP `4E9793C494B5F6F696A7A4120A96C405E6786C62C0F57342C66BFEC1A3AB94D0`. Manifest `F871230841E995FD3ABACA0312B08587760FE925D115FB448830E91692F9429A`.
- Paket unter `reports/tests/forever-phase5-14e1/final/`. 26 Lua-Dateien mit Lua 5.1 kompiliert. TOC bis auf die Version identisch mit E. Gleiche Modulreihenfolge und drei unveränderte SavedVariables-Namen. Keine Migration. Lokale Nachweise enthalten den vollständigen Diff, Zahlenreihen, Modellprotokolle und Rückbauhinweise. Keine privaten Rohberichte im Repository.

## Was bereits live belegt ist

Der ausschließlich lesend geprüfte E-Export umfasst 1.091 Zeilen. 21 abgeschlossene Berechnungen, 80 Blöcke, 93.397 µs aktive Zeit, 1.323 Expansionen, 189 Ereignisse, davon 184 irrelevant. Keine Fehler, Abbrüche oder nativen Sendungen. 16 erhaltene Pläne mit 1.017 Detailzeilen und 303 ausgelassene Zeilen. Alle 16 zeigen sieben Aktionen mit 7183 im +1-Modell von 78/150 bis 85. Zwölf verwenden die Gewinnstrategie, die übrigen Wert, Zahlung, Gewinn und Wert. Zwei zeigen das aktive Gebinde für 20 Kupfer, die übrigen 14 keine aktuelle Händlerzahlung. Der Ankauf blieb in allen vier betroffenen Positionen offen. Der alte Bericht belegt keinen individuellen API-Rohwert. Die getrennte manuelle Abfrage und der Tooltip bestätigen 5 Kupfer pro Elixier. Die einzelne frühere Beobachtung 0/1 ist keine Erfolgswahrscheinlichkeit.

## Referenzrechnung im Modell

|Position|Ergebnis|
|---|---|
|Bestand 18 Silberblatt, 8 Friedensblumen, 6 Leere Phiolen|Sechs sofort möglich. Für sieben Aktionen fehlt eine Phiole.|
|Kor'geld, ein Fünfergebinde|20 Kupfer Zahlung und Startkapital. Vier Restphiolen. Kein Fehlbetrag bei 99.680 Kupfer.|
|Bereits 16 Elixiere|80 Kupfer separater theoretischer Händlerwert. Keine Weggutschrift.|
|Sieben geplante Elixiere|35 Kupfer möglicher Zufluss. Zusammen 115 Kupfer ausschließlich als Vergleichswert im Bericht.|
|Verkauf aller sieben zum Händlerwert nach Zukauf|+15 Kupfer mögliche Geldflussdifferenz. Kein belegter Gewinn, kein verbuchter Eingang.|
|Rohstoffwerte|Je 1 Kupfer im UI-Modell bzw. 2 Kupfer im separaten Basistest sind synthetisch. Ohne ausreichende Preistiefe bleibt der genaue Verbrauch und damit der Gewinn offen.|

## Erneut getestete Funktionen

Alle fachlichen Paketprüfungen liefen offline an der entpackten ZIP. Die separaten Werkzeug- und Windows-Tests benutzen ihre eigenen Eingaben. Gruppen überschneiden sich, es gibt keine addierte Gesamttestzahl.

|Neue Fälle|Nachweis|
|---|---|
|A, B|A am alten E rot mit `nil`, an E.1 grün mit 5. Leerstring weiterhin akzeptiert.|
|C–J|Ausrüstung, unbekannter und fehlender Platz, Cache, API-Ausnahme, Preis null gegenüber fehlend, ungültige Zahlen, ID, Link, Variante, Bindung, Kontextwechsel, Zeitgrenze, Besuchsende und Wiederöffnung.|
|K–P|Persönliches Modell, Rohstoffuntergrenze, vollständige Ersatzwerte, Weiterverwendung und Reservierung. Von 7 erzeugten, 2 verarbeiteten und 2 reservierten Einheiten bleiben nur 3 für 15 Kupfer. Keine AH-Übersicht erforderlich.|
|Q–S|Begrenzte Absatzstufen und Händleralternative im bestehenden E-Orakel, keine Finanzierung durch Erlöse. Zusätzlicher Zwei-Rezept-Test mit Kosten 100 und 150 sowie Händlerwerten 35 und 100. Ohne Zugang bleibt die günstigere Auszahlung maßgeblich. Mit Händler und 200 Kapital gewinnt der zweite Weg mit Aufwand 50. Bei Budget 100 bleibt der erste Weg mit Aufwand 65. Ein fremder Markt hebt die Gutschrift auf.|
|T|21 von 21 Berechnungen bei Strategiewechsel, 50/75/Aus, Händleröffnung, Aktualisierung und Schließen nachvollziehbar. Im Kaltlauf 21 Kurzstände, 16 Details, 5 rotierte Blöcke und 252 entfernte Zeilen. Die Modellabfolge ist keine Rekonstruktion der fünf verlorenen E-Pläne.|
|U|320 weitere manuelle Berechnungen und Strategiewechsel. 341 Abschlüsse, 48 Kurzstände für 62 noch dargestellte Berechnungen. 279 frühere Berechnungen explizit als verdrängt gezählt. 82 Zusammenfassungen insgesamt. Keine hängenden Timer, Fehler oder AH-Sendungen.|
|V|DE und EN, je 184 unterschiedliche Text-/Positionspaare. 640×480, 1024×768, 1920×1080. Windows-Ersatzmessung Arial 12 px ohne Größenwarnung. Die neue Planzeile blieb unter 334 von 744 px. Tatsächliche Client-Schrift offen.|
|W|Vollständiger API-Stub mit 18 Positionen einschließlich Leerstellen durch Preisleser, Routenplanung, Bilanz, echte UI-Logik mit Modellwidgets, Sitzungsjournal und PowerShell-TXT. Ein kaltes Produkt, eine Anforderung, 50 gleiche Meldungen, genau eine wirksame Aktualisierung. Ohne Verkauf oder Änderung des realen Clientzustands.|

`VerifyVendor514E1.lua` prüft Typen und Kosten. `VerifyVendorReplay514E1.lua` verwendet die vorhandenen Clientdoubles aus `Verify514B1.lua`. Ausführbare zusätzliche Routenprobe lokal in `Route.lua`.

### Regressionen

- Ursprüngliche E-Pflichtfälle A–W über Verify514E, VerifySales514E, drei getrennte Prozesse 0 → 950 → 950, Verify514B1 und VerifyGuide514E. 600 synthetische Verkaufsabläufe. Keine Buchung allein aus Geld oder Taschen. Die alte W-Zusatzprobe verwendet absichtlich einen anderen Modellwert von 35 je Einheit. Die neue Probe W verwendet 5.
- D mit 2.000 Modellen, 1.461 gelöst und übereinstimmend, 539 ohne erreichbare Lösung im Modell. C.1 mit 1.000 Ereignisszenarien, davon 603 Einzel-, 200 Serien-, 95 offene und 102 abgebrochene Fälle. Verify514C mit 500 Vergleichen. Zielpersistenz, Händler- und Lehrerdaten, Zugang, Rang, Reserven, alle fünf Strategien, Simulation, Abbruch, Profilwechsel und begrenzte Historie erneut geprüft.
- 35 Berufs- und 30 Szenariowechsel, 66 von 66 abgeschlossene Läufe. Im Belastungstest mit 117 Starts gab es 114 Abschlüsse und drei beabsichtigte Abbrüche. 1.000 Geld- plus 1.000 Taschenereignisse im Bündel führten zu fünf Bestandslesungen und null neuen Planungen. Kein zusätzlicher AH-Versand.
- Windows PowerShell 5.1.26100.9711 mit synthetischen E- und E.1-Sitzungen. Letzter abgeschlossener Lauf, Fehler, Archiv, unveränderter Wiederholungsexport, neue NPC-Diagnosen und kompakte Historie geprüft. Bereits vorhandene Berichte wurden nicht überschrieben.
- Native Paketprüfungen mit 38 Standardfällen und separatem Watch-Profil inklusive 128/129, partial, Bestandswechsel, Fremdverkehr und Rückbau. Grenzen 29, 0,50 s, 128 und 1.600 Expansionen unverändert. Separate Werkzeuge mit 545 Queue-, 165 Adapter-, 6 Scanplan-, 14 Profit- und 15 Auftragsfällen.
- Unverändertes Spielerpaket über `tools/Test-CraftDeja.ps1 -Profile release -SkipBuild`. WoWLua 0.13.14, 805 bestanden, 0 fehlgeschlagen, 0 übersprungen in 278,39 s, 331 Dateien. Kein Spieler-Neubau.

### Wirtschaftliche Modelle

`Verify514E.lua` wurde mit beiden gespeicherten E-Eingabereihen und der unveränderten D-Vergleichsroute ausgeführt. `Economic514E.py` rechnete unabhängig nach. Je Seed waren die neue Wegdatei und die nachgerechnete Referenz bytegleich zu E. Die Modellreihen speisen explizite Preise ein. Die korrekte API-Anbindung belegen die zusätzlichen Tests A und W.

|Kennzahl|5141705|5141807|
|---|---:|---:|
|Modelle / davon offen|3.200 / 500|3.200 / 500|
|Exakt aufgezählte / begrenzte Vergleichsfälle|2.500 / 200|2.500 / 200|
|Treffer unter 2.700 bewertbaren Wegen|2.695|2.696|
|Mittlere / größte Abweichung in Kupfer|0,1143 / 110,5|0,0859 / 131|
|Übersehene Finanzierbarkeit|0|0|
|Modelllauf einschließlich Ausgabe in s|5,296|5,238|
|Block P50 / P95 / Maximum in ms|1 / 2 / 3|1 / 2 / 3|

Keine falsche numerische Bewertung oder Optimalitätszusage im geprüften Umfang. Hauptfall 3193 bleibt offen. Der Weg 5455554 kostet −479,5 bei Kapital 165. Der alternative Weg 5555555 kostet −590 bei Kapital 135. Die begrenzte Suche verliert hier 110,5 Kupfer. Zehn anspruchsvolle D-Läufe über 100 Punkte und 20 dichte E-Modelle erreichen das Suchbudget kontrolliert. Keine Änderung der Suche.

### Aufwand und Grenzen

Windows Lua 5.1, `os.clock` mit etwa 1 ms Auflösung. Je Variante drei Läufe mit identischem warmem API-Stub, gleicher Preisfolge und 320 Zusatzberechnungen nach 21 Einstiegsplänen. Die Messung schließt Modellbedienung und Prüfungen ein. E verwirft den API-Wert, E.1 führt die zusätzliche Bewertung und Diagnose aus. Die künstlichen 200-µs-Uhrticks des UI-Modells dienen ausschließlich dem deterministischen Ablauf.

|Messung|E|E.1|
|---|---:|---:|
|Mittlere Zeit je Zusatzberechnung, Median dreier Läufe|2,6063 ms|2,7094 ms|
|Summierte gemessene Planerschritte, Median|457 ms|467 ms|
|Schritte / längster gemessener Schritt|3.840 / 2 ms|3.840 / 2 ms|
|Cacheprüfungen und Treffer in den 320 Zusatzplänen|1.600 / 1.600|1.600 / 1.600|
|Lua-Gesamtheap vor / nach Zusatzlauf und GC, Median|6.610 / 6.611 KiB|6.667 / 6.681 KiB|
|Modell-SavedVariables / TXT nach 21 warmen Plänen|97.744 / 88.407 B|120.079 / 109.675 B|
|Modell-SavedVariables / TXT nach 341 warmen Plänen|95.730 / 86.501 B|127.361 / 116.729 B|

Fünf Itemprüfungen pro Plan im offenen Katalogmodell. Das auf 7183 beschränkte Modell überprüfte genau vier verschiedene IDs einmal. Zusätzliche isolierte Testabfragen außerhalb der 320 Pläne sind in der Gesamtausgabe der Testskripte separat zu berücksichtigen. Die neue kompakte Spur belegt nach 341 Plänen 15.231 Byte Zeilentext ohne Lua-Tabellen. Der Gesamtunterschied enthält auch erweiterte Einzelbelege. Der Median der Bedienzeit stieg um rund 4 %. Die Messung belegt weder eine Beschleunigung noch eine Auswirkung auf reale FPS.

## Wiederholung und gemeinsamer nächster Test

Für den Nachbau im technischen Worktree `tools/forever-ah-phase2/Build-Phase2.ps1 -Phase5 -Commit 92aaafa872fe4db3e77eb6c7f228ccd9437e6fc6 -OutputDirectory <neuer Ordner>` ausführen. Nach Entpacken mit Lua 5.1 `VerifyVendor514E1.lua <Addonordner>` sowie `VerifyVendorReplay514E1.lua <Addonordner> <synthetische Datei.lua> deDE cold 0` ausführen. Für die Vergleichsmessung `deDE compare 320` verwenden. Der Exporter erhält explizit die synthetische Datei und einen getrennten Ausgabeordner.

Nach gesonderter Freigabe und Installation einmal passiv prüfen. Eigene Alchimie öffnen, `/cdj-ahphasefive` → „Beruf skillen“ → 85 → „Gewinnbringend“ → „Verkauf & Bilanz“. Bei geschlossenem Händler darf kein aktiver Ankauf zählen. Kor'geld öffnen, ggf. den Ladehinweis abwarten, einmal manuell neu rechnen. Bei unveränderten Beständen 5 pro Einheit, 35 geplant, 80 getrennt, 20 Zukauf und vier Restphiolen prüfen. Nach Schließen muss die aktive Gutschrift entfallen. Kein Lernen, Kaufen, Verkaufen, Herstellen oder AH-Scan. Regulär beenden und den bestehenden TXT-Exporter verwenden. Rohfelder für alle vier Items, Kurzverlauf und fehlende Sendungen kontrollieren.
