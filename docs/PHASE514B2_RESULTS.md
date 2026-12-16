# 5.14B.2 · Vollständige Wege bei konkurrierenden Freischaltungen

Lokale Offline-Übergabe am 17.12.2026 für Forever 1.60.1 / 71427 / 16001. Basis 65f26e879c517942196d2f2424b467a632e5d76c, development 9bfc9c065871e1b4e552eb19753d5e51c8198175, kein Zusammenführen. Kein neuer Live-Befund für B.2.

## Live-Beleg und Grenzen der Rekonstruktion

Alle 278 Zeilen der privaten letzten B.1-Sitzung wurden lokal eingelesen. Sechs abgeschlossene Berechnungen, 52 Ereignisse, null Sendungen, null ausgelassene Details. Zwei manuelle Starts und vier Besuchswechsel. Vor dem Lehrer zweimal 85 mit 34 Kupfer Schätzwert, beim Lehrer 83 mit 67 Kupfer, nach dem Schließen wieder 85 mit 34. Beim Händler 85 mit 40, danach weiterhin 85 mit sechs ungedeckten Phiolen. Die letzte bekannte Teilsumme null ist kein Preis für die fehlenden Phiolen.

Yelmak lieferte 17 aufgelöste Angebote, sieben verfügbar und zehn gesperrt. Der Bericht weist drei Farbkonflikte insgesamt aus, aber keine Einzel-IDs für diese Ausschlüsse und keinen vollständigen Suchbaum. Die Blockwerte für den Fehlerlauf sind 121,2884 ms aktiv, 89 Blöcke, P50 1,3318, P95 1,4461 und Maximum 2,8174 ms. Dies sind Clientwerte aus B.1.

Verify514B2.lua nutzt die B.1-API-Fixture, den echten 195er-Alchimiekatalog, die 17 beobachteten Produkt-IDs, Gebühren und Anforderungen sowie alle sechs Händlerzeilen. Stufe 10, Skill 75/150, Ziel 85, 99.720 Kupfer, 26/16/2/4/0 Stück der IDs 765/2447/2449/3371/785. Keine aktuellen AH-Preise. Modellierte Farbkonflikte bei 2332 und 2334 ergeben die beobachtete Fehlerfolge mit den vier aktiven Rezepten 2329, 2331, 3170, 7183. Diese konkrete Farbauswahl und die folgenden Stufenzähler sind **Rekonstruktionen**, keine nachträglich festgestellten Clientdaten. Ohne Konfliktfilter ergeben sich sechs aktive Rezepte. Das alte Modell endet dann schon bei 81, B.2 erreicht auch hier 85 mit 430 Expansionen und 36 vollständigen Kandidaten.

## Warum B.1 bei 83 stehen blieb

Die Bedingung über sechs Rezepte oder mehr als zwölf Punkte war falsch für vier Rezepte und zehn Schritte. Damit entfielen Stufenquoten und Breitenbegrenzung. Die Buchführung unterschied korrekt verschiedene Freischaltungen, Restmengen, Gebühren und Farbrisiken. Gleiche Handwerkszahlen mit anderer Farbfolge ergeben nicht zwingend denselben Zustand. Besonders ab 80 wuchs deshalb die Zahl unterschiedlicher Zustände. Die rezeptweise Expansion verbrauchte das gesamte Restbudget innerhalb einer einzigen Stufe. Die Suchreihenfolge ließ nur einen Teilweg übrig. Es fehlten keine zwei Ausbildungsstufen.

B.1 mit vier Kandidaten und zwei optionalen Lehrerrezepten je Stufe. Die Spalte Lernen zählt durchlaufene neue Erwerbszweige. Jeder erzeugte Zustand kostete hier genau eine Expansion. Es gab in dieser Rekonstruktion keine zusätzlichen Zwischenproduktzweige.

| Skill vor Schritt | Eingänge | Rezeptversuche / erzeugt | Lernen | Gleich vereinigt | Übrig | Budget kumuliert |
|---:|---:|---:|---:|---:|---:|---:|
|75|1|4|2|0|4|4|
|76|4|16|6|6|10|20|
|77|10|40|12|20|20|60|
|78|20|80|20|45|35|140|
|79|35|140|30|84|56|280|
|80|56|224|42|85|139|504|
|81|139|556|76|301|255|1060|
|82|255|540|95|204|336|1600|

Bei 82 wären 255 × 4 = 1.020 Prüfungen nötig gewesen. Nur 540 waren noch möglich. Die 336 Zustände wurden nicht weiter expandiert. Null Endauswertungen. Reproduzierter Teilweg 1 × 2329, 6 × 7183, 1 × 2329 mit 50 Lerngebühr plus 17 Schätzwert. Der alte Test ohne Lehrer erreicht 85 nach 110 Expansionen und 20 Endauswertungen.

## Neuer Ablauf

1. SkillPaths projiziert Katalog, aktuelle Belege, Preise, Reservierungen und bestätigte Ränge einmal. Der Referenzlauf überdeckt den Skillbereich mit erlernten Rezeptintervallen. Er wählt die größte Reichweite und berücksichtigt bei Gleichstand die voraussichtliche Zahlung. Die direkte Beschaffung ist ein struktureller Zweig, auch wenn seine Preise noch offen sind. Ein Intervall kann kein späteres erlerntes Intervall sperren. Dieser Ansatz sichert das strukturelle Ziel, garantiert aber weder Finanzierbarkeit noch optimale Nutzung von Zwischenprodukten.
2. Jeder Referenzschritt läuft über dieselbe Material-, Bestands-, Rang- und Gebührenrechnung. Getrennte Zustände verhindern eine zweite Buchung. Jede Planung baut den Beleg neu auf. Keine Übernahme über einen Eingabewechsel hinweg. Der vollständige Kandidat bleibt außerhalb der Breitenkürzung erhalten. Seine erneute Auswertung wird nicht doppelt als Endkandidat gezählt.
3. Die gemeinsame Suche beginnt mit unverbrauchtem Inventar. Pro Stufe deckelt das verbleibende Budget geteilt durch Restdistanz den Aufwand einschließlich rekursiver Herstellung. Kandidaten, zugängliche Quellen, mögliche Zwischenprodukte und tatsächliches Wachstum bestimmen, wann die Suche auf sechs bevorzugte Zustände wechselt. Erlernte und freigeschaltete Wege behalten bei Kürzungen eigene Plätze. Es gibt keine gesonderte Suche je Angebot.
4. Exakt vereinigt werden nur gleiche Zukunftszustände derselben Stufe einschließlich Gebühren, Risiko, Aktionen, Verbrauch, Resten, Vorlagen und Angebotsbindungen. Fixe Reservierungen und Preisbasis gehören zur gemeinsamen Eingabe. Keine Kostenschranke aus unbekannten Preisen. Breiten-, Tiefen-, Zeit- und Budgetkürzungen schließen den Optimalitätsanspruch aus. Bei gleichem Ergebnis werden weniger Freischaltungen bevorzugt.
5. Vollständige Wege, längster Teilweg und belegbar finanzierbarer Abschnitt werden getrennt gehalten. Die Vergleichsgrenzen verwenden nur gleich weit reichende Endkandidaten. Bei Geldmangel bleibt der Fehlbetrag sichtbar. Modus, Ranggrenze, offene Preise und Suchgrenze bleiben unterscheidbar. Die Anzeige beschreibt geplante Käufe, Gebühren und Reste.
6. 1.600 Expansionen insgesamt, 128 Resumes je Block, 600 Blöcke, 0,7 s aktive Zeit, 1,3 ms weiches Ziel. Bei 490 Blöcken oder 0,55 s wird an Stufengrenzen Zeit für den Abschluss reserviert. Preisvergleiche verbrauchen aktive Zeit im gleichen Job, werden separat gezählt und bei Zeitdruck verworfen. Ein harter Zeitabbruch oder ungültiger Eingabestand gibt weiterhin kein veraltetes Ergebnis aus. Keine zusätzlichen AH-Abfragen oder Hintergrundtimer.

B.2 sichert nach zehn Expansionen 10 × 7183, Zahlung 34 geschätzt. Die übrige Suche verbraucht 600. Vier Kandidaten, davon zwei optionale Rezepte je Stufe. Der letzte Schritt erzeugt Endkandidaten statt eines neuen Suchfeldes.

| Skill | Eingänge | Versuche / erzeugt | Lernen | Vereinigt | Breite entfernt | Übrig | Quote |
|---:|---:|---:|---:|---:|---:|---:|---:|
|75|1|4|2|0|0|4|159|
|76|4|16|6|6|0|10|176|
|77|10|40|12|20|0|20|196|
|78|20|80|20|45|0|35|218|
|79|35|140|30|84|0|56|241|
|80|56|224|42|85|133|6|262|
|81|6|24|8|7|11|6|271|
|82|6|24|8|7|11|6|354|
|83|6|24|8|7|11|6|519|
|84|6|24|8|0|0|0|1014|

24 vollständige Kandidaten einschließlich Referenz nach Deduplizierung. Ohne Lehrer 120 statt 110 Expansionen einschließlich Referenz. Bei Kor'geld weiterhin 40 Kupfer für zwei Fünfergebinde. Nach Schließen bleibt nur ein historischer Beleg. Kein bestätigtes Kostenminimum bei fehlenden Kräuterpreisen.

## Qualität und Gegenproben

VerifyQuality514B2.lua nutzt Park-Miller mit Multiplikator 16807 und Seeds 1 bis 500. 1–400 sind kleine Modelle mit zwei bis sechs Rezepten und vollständiger unabhängiger Aufzählung aller zulässigen Folgen und Anbieter. 401–500 haben drei bis zehn Rezepte, sieben bis zwölf Schritte und bis zu vier Anbieter je Erwerb. Referenz ist dort der bessere Vergleichslauf mit 3.200/12 und 6.400/24 Expansionen/Breite, ausschließlich offline. Eine durchgängige erlernte Alternative ist konstruktiv vorhanden. Die Vergleichskosten basieren hier auf ganzen Kupferbeträgen, einem Material je Rezept und festen einmaligen Anbieterpreisen. Komplexere Preisstaffeln, Ränge, Gebinde und Zwischenprodukte decken die separaten Regressionen ab.

| Modell | Ziel | gleiche Kosten | mittlere absolute / relative Abweichung | Maximum | zusätzliche Freischaltungen bei Kostengleichheit | verlorene Ziele | 1600 erreicht | erkannte falsche Optimalitätsaussagen |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
|B.1 klein|400|400|0 / 0 %|0|1|0|0|0|
|B.2 klein|400|400|0 / 0 %|0|0|0|0|0|
|B.1 mittel|84|81|3,55 / 1,11 %|162|0|16|25|0|
|B.2 mittel|100|100|0 / 0 %|0|0|0|0|0|

Abweichungen nur bei vollständigen Ergebnissen, jeweils gegen die Referenz derselben Implementierung. 80 mittlere B.2-Suchen blieben begrenzt. Übereinstimmung ist hier kein Optimalitätsbeweis. Umgekehrte Reihenfolgen wurden mitgeprüft. Ein im ersten Lauf verbliebener unnötiger Gleichstands-Erwerb wurde beseitigt. Die zwölf bisherigen breiteren Modelle bleiben bei 12/12 Zielen und 11 gleichen Kosten, im Mittel 1,33 und maximal 16 Kupfer absoluter Unterschied. Weitere Tests prüfen 35 Anbieter, erzwungenes Budget 15, vier Modi, späten Wechsel, echte Lücke, zwei gemeinsam lohnende Freischaltungen, fehlendes Geld, Reservierung, volle Preise und abgelaufene Angebote.

## Ressourcen und Laufzeiten

Windows Lua 5.1, os.clock mit 1 ms Auflösung. Je 15 Läufe derselben vier Kandidaten, Median der Einzelmessungen. Die Offline-Zeiten sind nicht mit Client-FPS gleichzusetzen.

| Yelmak | B.1 | B.2 |
|---|---:|---:|
|Aktive Zeit in ms, Median / Maximum|39 / 45|15 / 17|
|Blöcke, Median|20|8|
|Median der Block-P50 / P95 / Maxima in ms|2 / 2 / 2|2 / 2 / 2|
|Größter Einzelblock in ms|3|3|
|Heap vorher / danach vor GC in KiB|5254 / 18162|5261 / 12357|
|Zusätzlich gehalten nach GC in KiB|314|333|

Der Heapwert vor GC ist eine Momentaufnahme. Der erste vollständige Weg liegt oft innerhalb derselben Millisekunde wie der Start. Die Expansionsnummer 10 ist aussagekräftiger. Drei Modellserien mit je 100 UI-Plänen ergaben im Median 3,65 ms ohne zusätzliche Diagnosetexte und 3,63 ms mit ihnen. Das liegt innerhalb der Messstreuung. Die Gegenprobe entfernt nur das Schreiben der zusätzlichen Suchzeilen in einer temporären Kopie. Die Erfassung der Suchstatistiken selbst bleibt enthalten.

| Beruf 50 bis 125 | B.1 / B.2 ms inkl. Projektion | B.1 / B.2 gehaltene KiB | B.2 P50 / P95 / Maximum ms |
|---|---:|---:|---:|
|171|41 / 39|563 / 707|2 / 3 / 3|
|164|35 / 36|1101 / 1262|2 / 2 / 3|
|165|43 / 44|1346 / 1555|2 / 2 / 3|
|197|39 / 36|1047 / 1290|2 / 2 / 2|
|202|47 / 52|633 / 840|2 / 2 / 3|

Große Suchen erreichen weiter die 1.600er-Grenze. Das Halten zusätzlicher Kandidaten, ihrer Material- und Bestandsdaten und der Stufendiagnose kostet Speicher. Keine allgemeine Beschleunigung oder harte Einhaltung von 1,3 ms behauptet.

## Prüfung und Nachbau

- Windows-WoWLua über tools/Test-CraftDeja.ps1 -Profile release -SkipBuild, 805 bestanden, null fehlgeschlagen oder übersprungen in 331 Dateien, 241,18 s. Bestehende Spielersuite getrennt vom Testaddon.
- Queue 545, Forever-Adapter 165, Scanplanung 6, Profit 14, Aufträge 15 bestanden. VerifySkillData, VerifySkillPlan mit historischem 5.13-Replay (484/34 und 904/574), Verify514, Verify514B, Verify514B1 DE/EN, Verify514B2 und VerifyQuality514B2 bestanden. Unterbrechung, Lerngebühren, Zwischenprodukte, Rangkosten, A/B/C, Nachlauf, Teilabschluss und UI-Ereignisfilter erhalten.
- Exaktes ZIP unter Verify.lua. standard 38, key 39, limit 44, lots 39, pair 50, budget 43, prices 41, workflow 40, prior 40, recent 43 und Watch bestanden. Überlappungen nicht addiert. Die vorhandenen privaten Referenzdaten bleiben lokal.
- Modelljournal je Sprache 10.223 Ereignisse, 116 Starts, 113 fertig, drei abgebrochen, null fehlgeschlagen, null eigene Sendungen. 5.207 Detailauslassungen im Lastlauf ausgewiesen. reference enthält Reichweite, Zahlung, Verbrauch in Fünfteln soweit belegt, Zielschutz und Zahlungsdifferenz. strategy enthält Modus der Suche, Rezeptzahl, Kandidatenmaximum, gewählte Freischaltungen, Referenz- und Suchaufwand, erste vollständige Expansion und aktive ms, Endkandidaten, Zusammenführungen, Breitenverluste und Preisvergleiche. stage enthält Skill, Eingänge, Rezepte, verfügbare Angebotszweige, erzeugte und vereinigte Zustände, verbleibende Zustände, Verbrauch, Quote, Kürzung, Rezeptversuche und Erwerbszweige. Höchstens erste zwölf und letzte Stufe je Auszug. cut erklärt die Begrenzung.
- Export unter Windows PowerShell 5.1 einschließlich Rotation, Archiv, Altformat und identischer Wiederholung bestanden. Die Desktop-CMD verweist auf den aktuellen technischen Worktree. Dokumente/CraftDeja-Testberichte wird über MyDocuments ermittelt. OutputDirectory bleibt möglich. Manueller Doppelklick fordert Explorer-Markierung an. Automatisierter Aufruf mit CDJ_EXPORT_NOPAUSE=1 ohne Explorer verifizierte den vollständigen Dateipfad und denselben bytegleichen Export der vorliegenden B.1-Sitzung bei zwei Aufrufen. Die echte Explorer-Markierung bleibt visuell offen.
- Build 71484e8564553a82d41cf9f0a956d9e7ee2ee385, [Manifest](evidence/forever-phase5-14b2.json). Zwei bytegleiche Builds. 303.845 Bytes, 24/24 Dateien verifiziert, TOC bis auf Version identisch mit B.1. Interface 16001, Modulreihenfolge und getrennte Testvariablen unverändert. SHA256 des ZIP 64B15095DFFC6809757A19F0B21D13F1BFC7EF9F6D456C86324D96E142D3D3A5. SHA256 des erzeugten PACKAGE.json F0F19DAE51577F61DF29503169A43C3CEF3CB2CFEEC8CE1F4D05999F182C08AD.

Im Übergabestand mit Lua 5.1 im Pfad ausführen. Für die rote Gegenprobe die entpackte B.1-Version mit zusätzlichem Argument trace an Verify514B2.lua übergeben. legacy und bench vergleichen jeweils 15 Läufe der alten und der neuen Version.

~~~powershell
$d='tools/forever-ah-phase2'
$p='reports/tests/local-514b2'
& "$d/Build-Phase2.ps1" -Phase5 -Commit 71484e8564553a82d41cf9f0a956d9e7ee2ee385 -OutputDirectory $p
Expand-Archive "$p/CraftDejaForeverAHPhaseFive-1.0.0-phase5.14B.2.zip" "$p/exact"
$dir="$p/exact/CraftDejaForeverAHPhaseFive"
lua51 "$d/Verify514B2.lua" $dir
lua51 "$d/VerifyQuality514B2.lua" $dir
~~~

## Ein gemeinsamer Lesetest nach separater Freigabe

Eigenes Alchimiefenster 75/150 öffnen. Über `/cdj-ahphasefive` Beruf skillen, Ziel 85, Verbrauch günstig. Bei unveränderten Taschen und abgelaufenen Preisen Plan vor, während und nach Yelmak prüfen. Der Weg soll 85 erreichen. 34 Kupfer sind nur bei anwendbarer statischer Referenz zu erwarten. Frühere Händlerdaten können diese Annahme bereits sperren. Bei Kor'geld unter den ursprünglichen Bedingungen 40 Kupfer für zehn geplante Phiolen, danach fehlende aktuelle Bezugsquelle erwarten. Leseposition erhalten. WoW regulär schließen, Desktop-Export öffnen, Sitzung und neue Suchzeilen prüfen. Kein AH, Lernen, Kaufen oder Herstellen. Installation, Push und Live-Abnahme offen.
