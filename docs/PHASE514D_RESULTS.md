# CraftDeja 4.x · Phase 5.14D

17.12.2026 · Lokaler geprüfter Teststand für Forever 1.60.1.71427, Interface 16001. Ausschließlich CraftDejaForeverAHPhaseFive. Keine Installation oder Spielaktion, kein Push. Die persönliche Ersteinrichtung und das produktive Spielerpaket blieben unverändert.

## Was der Spieler jetzt sieht

Nach Erfassung des eigenen Berufs genügt das Öffnen von **Beruf skillen** mit einem bestätigten persönlichen Ziel. Die Planung zeigt den nächsten Schritt, den Vorrat für dieses Rezept, den Zukauf über den gesamten Weg, die gewählte Strategie und den Sitzungsvergleich. Sie hält während einer Herstellung oder Serie die Bestandsanzeige zurück. Die stabile Abschlussmeldung führt zu einer neuen Planung mit aktualisiertem Skill und Taschenstand. Reiter und verfügbare Unterseite bleiben erhalten. Ein gerade bearbeitetes Ziel wird durch eine spätere Initialisierung nicht ersetzt. Nur manuelles Berechnen bestätigt ein neues Ziel.

**Was wäre wenn?** wechselt zwischen aus, 50 und 75 Prozent für +1 pro Versuch. Unter **Vergleich** stehen Modellentscheidung, Alternative, mögliche Wechsel, einmalige Kosten, Deckung und Reserven, soweit finanzielle und fachliche Belege reichen. Die Wahl Minimum, Mittelwert, 80, 90 oder 95 Prozent verändert lediglich die Ausgabe der vorhandenen Rechnung. Keine dieser Modellwahlen sendet eine AH-Anfrage. Ein fehlender Preis lässt gegebenenfalls nur eine theoretische Versuchszahl bei unbegrenzter Versorgung zu. Das Materialblatt bleibt die getrennte Ein-Punkt-Rechnung.

Die vier Strategien bleiben gespeichert. Die persönliche Bilanz gilt für dasselbe Ziel im laufenden Sitzungszusammenhang. Eine bestätigte Differenz liefert Materialverbrauch. Weder eine Differenz im Geldbestand noch ein geöffnetes Angebot beweist die Zahlung. Ohne eigenen zuordenbaren Erwerbsbeleg bleiben die realen bisherigen Ausgaben offen. Der gespeicherte Verlauf und der TXT-Export enthalten weiterhin die Einzel- und Serienbelege. Der Exporter versteht die zusätzlichen begrenzten Skill-Zeilen bereits. Der Desktop-Aufruf wurde nicht verändert.

## Reale Referenz und offene Wahrheit

Die [Methoden- und Quellenbeschreibung](PHASE514D_METHOD.md) enthält den Live-Abschluss von C und C.1, die Farbprüfung, den Quellenvergleich und die Architekturentscheidung. Die fünf privaten Originale wurden direkt gegen 16 Planstände und je drei Farbkonflikte geprüft. Ihre SHA256-Werte blieben bei der Auswertung unverändert. Die Chronologie der Modellereignisse ist eine Rekonstruktion.

- Alchimie 78/150, Ziel 85, 99.680 Kupfer. Silberblatt 18, Friedensblume 8, Leere Phiole 6. Erlerntes Elixier 7183. Ohne AH-Preis bleiben nicht belegte Verbrauchswerte offen.
- Sieben fehlende Punkte, sieben angenommene Einzelaktionen, Material für sechs. Eine Phiole fehlt. Ein geöffnetes passendes Angebot von Kor'geld deckt sie mit fünf Stück für 20 Kupfer. Nach sieben angenommenen Aktionen blieben 11 Silberblatt, 1 Friedensblume und 4 Phiolen. Ohne aktuelles Angebot und mit vorhandener Historie bleibt die Zahlung offen.
- C.1 ist für die Dreierserie 77→78 und den Einzelversuch 78→78 live bestätigt. Beim Nullgewinn wird die siebte Phiole zusätzlich nötig. 0/1 an Skill 78 ist rein beschreibend. Kein Modell erhält 3/8, eine Farbe oder die Zahl der möglichen Punkte als Spielwahrscheinlichkeit.
- 2332/2334/2335 bleiben ungeklärt. Die beobachtete Farbe erscheint im Vergleich für die genaue Stufe. Die Zusatzdiagnose erfasst unter anderem Datenquelle, originale Schwellen, Lernstand, Farbe und gegebenenfalls eine gemeldete Anforderung. Die aktuellen Konflikte betreffen ungelernte Rezepte. Eine bloße Farbangabe rechtfertigt keine sichere Einzelaktion. Kein Eingriff in Katalog oder Erwerbssperren.

## Wirtschaftliche Entscheidung

C.1 wählt zuerst den deterministischen Weg und kann ausgewählte feste Folgen nachbewerten. D durchsucht bei gültiger Modellquelle auch abweichende Entscheidungen. Der neue Graph berücksichtigt die künftigen Konsequenzen eines Fehlversuchs, bevor das Rezept gewählt wird. Die Entscheidung nach einem Fehlversuch darf von derjenigen nach einem Punktgewinn abweichen. Gleichstände werden stabil aufgelöst. Die Modellrechnung verwendet dieselben geprüften Erwerbs- und Materialdaten. Keine zweite Marktanbindung.

Auch ohne eigene Stichprobe stehen die erlernte Referenzroute, Zugangssperren, Kosten- und Geldvergleich, die aktuelle Rezeptfarbe und gegebenenfalls eine ausdrücklich hypothetische Kostenschwelle zur Verfügung. Die Grenzen A/B/C für Freischaltungen bleiben getrennt. Das Modell bietet einen zusätzlichen konditionalen Vergleich zweier sofortiger Anbieter. Ein schon erreichter oder bezahlter Rang verursacht keine zweite Zahlung.

Der reale Betrieb hat zurzeit keine verifizierte Forever-Formel und keine für die Prognose qualifizierte Stichprobe. Getestete A- und B-Anbieter sind ausschließlich Prüfdoubles. Das 50/75-Prozent-Szenario ist isoliert. Ein vollständiger Grundweg bleibt erhalten, wenn Daten, Preisstaffeln, Zeit oder Expansionen nicht reichen. Eine nachweislich unbezahlbare erste Aktion wird nicht zur adaptiven Spielerempfehlung.

## Mathematische und fachliche Prüfung

|Fälle|Unabhängiger Sollwert und geprüfter Befund|
|---|---|
|A, B|100 vor 120 bzw. 80 vor 100. Bei sicherem A zu 100 und B zu 60 ist B erst über 60 % günstiger.|
|C|Bei fünf Punkten 500 statt 600, bei zehn 900 statt 1.000. Schnitt 7,5, Wechsel ab acht.|
|D|Fünfmal 50, danach fünfmal 90. Summe 700.|
|E|Zehn Erfolge mit p=0,5. Ø 20, minimale Quantile 24/26/28 inklusive Vorgängerprüfung.|
|F, G|+2 auf Ziel 3 benötigt zwei Aktionen. Bei 1, 0,5 und 0,25 ergeben sich sieben erwartete Aktionen.|
|H, I|Bedarf 5 oder 6 mit je 0,5 führt zu 30 erwartetem Nachkauf und 40 Vorratsgeld bei 90 %. Zweimal drei verbraucht zwei Gebinde mit vier Rest. Drei plus zwei nur eines.|
|J, K|Reiner Nullgewinn blockiert Fortschritt. Fehlende oder ungültige Wahrscheinlichkeiten bleiben offen.|
|L|Zehn Einheiten zu fünfmal 10 und fünfmal 30 kosten 200. Bei fünf oder sechs je zur Hälfte sind es im Mittel 65.|
|M|Erster günstiger Versuch A, bei Verbrauch ohne Punkt Wechsel auf vorhandenes B. Ø 22,5 Wert und 0 Zahlung.|
|N|Gemeinsame Deckung für (6,12) beträgt 57/64. Zwei einzeln zu 95 % gedeckte Materialien können zusammen nur 90 % erreichen. Die gemeinsame Hülle erreicht im Gegenbeispiel 100 %.|
|O|300 Gebühr auf der Hälfte der Wege, Ø 150, Gesamtzahlung Ø 167,5, sofort 10.|
|P|Aktuelle Alchimie wie oben, inklusive historischem und geöffnetem Händler, automatischem Start, Sprachwechsel im Testmodell, Reitern und Editierschutz.|

Die mathematischen Pflichtfälle A bis O wurden gegen hergeleitete Sollwerte geprüft. Fall P überprüft den realen Startbestand im Clientmodell. Zusätzlich vergleicht Verify514D.lua einen unabhängig formulierten rekursiven Löser mit der iterativen Produktivimplementierung. Seed 5141701. Die Referenz verwendet einen endlichen Entnahmezähler, Lernstatus, synthetische Ränge und analytische Wiederholungen. Sie baut weder die Zustandsknoten noch die Einkaufsrechnung des Addons nach. Die Quantile werden über verbleibende Masse kontrolliert. Eingaben aus dem Generator und Sollwerte sind über models.txt reproduzierbar.

Von 2.000 Modellen haben 1.461 im bekannten Teilraum eine vollständig fortsetzbare Regel. 1.461 richtige erste Entscheidungen, Zielwerte, Zahlungs-, Verbrauchs- und Aktionserwartungen sowie 4.383 passende minimale Quantile. 484 offene Versorgungen, 44 unbekannte Chancen und 11 blockierte Modelle. 153 Modelle enthalten eine unbekannte Eingabe, teils neben verfügbaren Alternativen. Null verlorene vollständige Wege, keine falsche Optimalitätszusage, keine Budgetabbrüche in dieser kleinen Stichprobe. Maximale offene Pfadmasse unter 1e-12. Maximale absolute Abweichung der Zielfunktion 5,69e-14, mittlere 2,19e-16 als numerische Diagnose. Die Werte der vier Modi haben unterschiedliche Einheiten.

Ein separater Lauf der unveränderten C.1-Module auf denselben Eingaben bestimmt die stufenweise feste Vergleichsfolge. Bei Null wird dasselbe Rezept wiederholt, bei Sprüngen an der erreichten Stufe weitergelesen. Unter identischen Zufalls- und Vorratsbedingungen sind 381 Paare durchgängig bewertbar. D erreicht 235 gleichwertige und 146 günstigere Zielfunktionen, keine schlechtere. In 85 Paaren ändert sich bereits die erste Wahl. 1.080 weitere C.1-Folgen lassen sich nicht durchgehend bewerten und zählen nicht als Verbesserung. Kein Nachweis realer Goldersparnis.

## Laufzeit und Grenzen

Windows Lua 5.1, os.clock mit beobachteter Millisekundenauflösung. Aktive Zeiten beinhalten Messaufwand. Keine neuen FPS-, Server- oder Ingame-Messungen. Sieben Berufskataloge (171, 164, 165, 197, 202, 185, 333), Stufe 50, synthetisch erlernt, identische Preisregel und fünf Wiederholungen je Ziel. Median der sieben Berufsmediane in Millisekunden.

|Zusätzliche Punkte|C.1|D|D gesamt für 35|D Ziel erreicht|1.600 erreicht|
|---:|---:|---:|---:|---:|---:|
|10|24|23|672|35|5|
|25|28|27|949|35|20|
|50|31|30|1.099|35|35|
|100|39|39|1.321|35|35|

- Die 140 Grundplanungen benötigten 4.097 gegenüber 4.041 ms, rund −1,37 % in der Schlussmessung. Im vorangehenden Lauf vor der letzten Textkorrektur waren es 4.028 gegenüber 4.042 ms. Die Richtung kehrt sich bei der Wiederholung um. Daraus folgt kein belastbarer Geschwindigkeitsvorteil. Je 199.975 Expansionen, 104.250 verworfene und 43.220 zusammengelegte Kandidaten. Höchster Gruppen-P95 und Blockmaximum jeweils 3 ms, das kooperative 1,3-ms-Ziel ist keine harte Obergrenze. Höchster abgelesener Lua-Heap vor erzwungener Test-GC 17.736 gegenüber 16.121 KiB, danach 5.857 gegenüber 5.910 KiB. Keine Messung einer exakten Allokationsspitze.
- Alchimie 78→85 mit 50 Wiederholungen je Zustand. D 57 bzw. 71 ms aktive Summe, Median 1 ms, P95 mit Historie 3 und bei geöffnetem Händler 2 ms, Blockmaximum 3 bzw. 2 ms. Einschließlich Profilerfassung und Testhülle 2,20/2,26 ms im Mittel gegenüber 2,20/2,24 ms in C.1.
- Die 2.000 kleinen D-Modelle bildeten 29.218 Zustände, 54.609 Wiederverwendungen, 9.654 verworfene Alternativen und 64.633 zusätzliche Expansionen. Block-P50/P95/Maximum 2/2/3 ms. Der Prozess hält dabei auch die C.1-Referenz und die Messwerte.
- Zehn große synthetische Packungsmodelle je Länge. Aktive Jobmediane bei +10/+25/+50 Punkten 13/41/87 ms. Bei +100 greift zehnmal das gemeinsame Budget. Die Zusatzrechnung bleibt offen, alle zehn Grundwege bleiben erhalten. Blockmaximum jeweils 3 ms. Diese Fälle sind ausdrücklich außerhalb des vollständig gelösten Kleinmodellvergleichs.
- 35 Berufswechsel mit D im Mittel 22,60 ms (C.1 25,34), 30 Modellwechsel 12,17 ms. 66 von 66 D-Plänen fertig, null Timer und Sendungen danach. Der UI-Simulator verwendet für Reihenfolgetests eine kontrollierte Uhr. Seine internen Zeitwerte sind keine Leistungswerte.
- Serien zu 1/3/10/100, je 50 Durchläufe. Bei 100 Aktionen in beiden Versionen Median 5 ms, P95 in C.1 8 und in D 7 ms für den ganzen Testablauf, bei D maximal 3 ms für einen einzelnen Callback. 100 Bündel à 1.000 irrelevante Taschenereignisse, 600 Kontextwechsel bis zur Rotation der 512 Stichproben, 1.000 Schließen/Öffnen-Paare. Keine zurückbleibenden Timer. Serialisiertes Serienmodell 155.187 → 156.723 Bytes. Kompakter UI-Testexport 114.878 → 137.068 Bytes. Der Mehraufwand der Diagnose ist messbar und durch die vorhandene Rotation begrenzt.

## Regression und Korrekturen

Die erste Implementierung verwendete dasselbe Feld für die Aktionsliste und ihre Erwartung. Die numerische Gegenprobe fand den Typkonflikt. Die Felder sind getrennt. Die vollständige UI-Regression fand eine Mehrdeutigkeit zwischen Vergleichsreiter und Szenarioschalter. Der Schalter hat jetzt einen eigenen Namen. Das ursprüngliche Watch-Szenario besteht unverändert. Die Prüfung umfasst außerdem die Vorrangregel bei unzureichendem Sofortgeld, die gemeinsame Reserve bei gegensätzlichen Bedarfen und den kontrollierten Rückfall bei einem fehlerhaften Modellanbieter.

- Windows-Spielerprofil über tools/Test-CraftDeja.ps1 -Profile release -SkipBuild, 805 bestanden, null Fehler, null übersprungen in 331 Dateien. Kein Spielerpaket erzeugt.
- 545 Queue, 165 Adapter, 6 Scanplanung, 14 Profit, 15 gemeinsame Aufträge. Kandidatenprofile überlappen. Das Profil recent umfasst 43 Fälle. Standard, Watch, Limit, Vollkey, Einzelauktion, Paare, Budget, Preise und Arbeitsabläufe separat erfolgreich.
- 500 ältere Suchqualitätsmodelle, 500 C-Modelle mit 1.500 Quantilvergleichen, 1.000 C.1-Ereignisfolgen, alte rote C-Kontrolle, Schemamigration in separaten Prozessen, DE/EN, Yelmak, Kor'geld, passive Gebühren, reservierte Vorlagen, Rangketten und Abbruch. A/B/C-Preisgrenzen 399/299/250 im bisherigen Beispiel. Der 5.13-Replay 75→85 bleibt 484/34 und 904/574 für Wert/Zahlung.
- Der PowerShell-5.1-Exporter liest die synthetischen Testjournale von C, C.1 und D, einschließlich älterer Formate, Rotation, Archiv und identischem Wiederholungsexport. Keine Änderung der Desktop-Verknüpfung. Keine echten SavedVariables beschrieben.

- Die letzte Gegenprobe meldete bei sieben verfügbaren Phiolen noch „Kosten offen“. Die Überschrift trennt nun Nullzahlung, offenen Verbrauchswert und eine konkret fehlende Zutat. Der Stand 78/150 wurde mit sieben und anschließend sechs vorhandenen Phiolen in beiden Sprachen nachgespielt. Bei fehlender Phiole und bekanntem Angebot stehen eine fehlende Einheit und 20 Kupfer Zukauf nebeneinander.
- VerifyLayout514D.lua lädt die Guide-Bedienelemente mit simulierten Frames, wechselt Reiter und blättert durch die Seiten. Geometrie in DE und EN bei 640×480, 1024×768 und 1920×1080 geprüft. Der zusätzliche Windows-Vergleich mit Arial 12 px fand im Alchimiefall je Sprache bei 158 Position/Text-Paaren keine zu hohen Beschriftungen. Das ist eine Ersatzschrift. Der echte Umbruch in Forever, ungewöhnlich lange Namen und abweichende UI-Schriften bleiben visuell zu kontrollieren.

## Paket und Reproduktion

|Merkmal|Wert|
|---|---|
|Technische Basis|fadef6a7dc5aa4d3f8e375d92c9bbb9e3e5d9385|
|Dokumentationslinie development|9bfc9c065871e1b4e552eb19753d5e51c8198175|
|Suche, Sitzung und Modelltest|773a9dc6da3946c6940f4a8a8407f0b564539566|
|Sofortgeld, Bericht und Schalter|eff174994384a6ade75da9c459cd8f66c3747bc8|
|Geprüfter Build einschließlich Bedarfsanzeige|17d9fa8ef14b9901cc32abc1e033bbd6797a0f1b|
|ZIP|CraftDejaForeverAHPhaseFive-1.0.0-phase5.14D.zip, 328.760 Bytes|
|SHA256 ZIP|8FFA3F4FE277BD0D3760D30B56F3FF670E052105064DD73443F25415A0928117|
|SHA256 [Manifest](evidence/forever-phase5-14d.json)|526048C91D259C5845A2EA365C3E33BF00E22739420088DB35B5D79705429350|

Zwei Builds in getrennten leeren Ausgabeverzeichnissen aus den fest gepinnten Git-Eingaben ergaben bytegleiche Archive und Manifeste. 27 Einträge einzeln geprüft. Die TOC lädt die 24 syntaktisch geprüften Lua-Dateien, darunter SkillPolicy nach SkillAttempts und vor SkillPlan. Die vorhandenen MIT-Hinweise für AllTheThings und ProfessionDB sind enthalten. Keine neuen fremden Laufzeitdaten. Gleiche isolierte Preis-, Test- und Beobachtungsvariablen, Schema 2 mit ergänzten Serienangaben. Diagnosegrenzen und ursprüngliche Folge der Herstellereignisse bleiben erhalten.

Die nachfolgenden Befehle setzen den technischen Übergabestand, PowerShell 7 unter Windows, Lua 5.1 und eine lokal entpackte C.1-Referenz aus Build 5f7737aef869e263560bedf9a54ab1d2a2cecd97 voraus. Die ursprüngliche Builddatei von C.1 gehört zu diesem früheren Stand. Der aktuelle Builder lässt andere Blob-IDs nicht zu. Die Windows-Spielerprüfung verwendet weiter das vorhandene Release-Testprofil.

```powershell
$d = 'tools/forever-ah-phase2'
$lua = 'lua51.exe'
$run = 'reports/tests/forever-phase5-14d/rebuild-' + [guid]::NewGuid().ToString('N')
$build = '17d9fa8ef14b9901cc32abc1e033bbd6797a0f1b'
& "$d/Build-Phase2.ps1" -Phase5 -Commit $build -OutputDirectory $run
$m = Get-Content "$run/PACKAGE.json" -Raw | ConvertFrom-Json
if ((Get-FileHash "$run/$($m.package)").Hash -ne $m.sha256) { throw 'ZIP' }
if ((Get-FileHash "$run/PACKAGE.json").Hash -ne (Get-FileHash 'docs/evidence/forever-phase5-14d.json').Hash) { throw 'Manifest' }
Expand-Archive "$run/$($m.package)" "$run/exact"
foreach ($entry in $m.files.PSObject.Properties) {
    if ((Get-FileHash "$run/exact/$($entry.Name)").Hash -ne $entry.Value) { throw $entry.Name }
}
$new = "$run/exact/CraftDejaForeverAHPhaseFive"
$c1 = 'reports/tests/forever-phase5-14c1/final/exact/CraftDejaForeverAHPhaseFive'
& $lua "$d/Verify514D.lua" $new $c1 "$run/models.txt"
if ($LASTEXITCODE) { throw 'Modelle' }
foreach ($language in 'deDE','enUS') {
    & $lua "$d/Verify514B1.lua" $new - $language phaseD
    if ($LASTEXITCODE) { throw 'Replay' }
    & $lua "$d/VerifyLayout514D.lua" $new - $language
    if ($LASTEXITCODE) { throw 'Layout' }
}
& $lua "$d/VerifySwitch514D.lua" $new -
if ($LASTEXITCODE) { throw 'Wechsel' }
```

Der optionale private Lesetest VerifyReports514D.lua erhält die fünf TXT-Pfade in chronologischer Reihenfolge. Die öffentliche Modellprüfung benötigt diese Dateien nicht. Unter `reports/tests/forever-phase5-14d/final/` liegen die Testauszüge, Leistungswerte, kleinste Quantile, Modellreferenzen, der vollständige Binärdiff ab der technischen Basis, die lokale Übergabeidentität und die Prüfsummenliste. Die Paketidentität bezieht sich auf den Buildcommit. Die spätere Dokumentationsrevision ändert keine Build-Eingaben.

## Installationsreife und einziger gemeinsamer Testvorschlag

**Lokal bereit für eine gesondert freizugebende isolierte Testinstallation.** D ist weder installiert noch live abgenommen. Die Spielchance ist offen. Der Gesamtweg ist eine bedingte Planung. Für eine Installation zuerst den tatsächlichen Forever-Build prüfen, WoW vollständig schließen und die Prozessliste prüfen. C.1 einschließlich aller zugehörigen Testdaten und .bak-Dateien separat mit Hashprüfung sichern. Nur den isolierten Testordner durch den geprüften ZIP-Inhalt ersetzen und sämtliche Hashes gegen das Manifest prüfen. Beim Rückbau zuerst D samt neuen Testdaten sichern und den geprüften C.1-Ordner vollständig wieder einsetzen. Testdaten nur bei Bedarf und mit eigener Freigabe zurückspielen.

Erst nach Freigabe und Installation in einer Sitzung durchführen.

1. Eigenes Alchimiefenster öffnen. Mit `/cdj-ahphasefive home` **Beruf skillen** wählen. Das gespeicherte Ziel 85 soll genau eine Anfangsplanung auslösen. Fehlt ein bestätigtes Ziel, 85 einmal mit **Berechnen** bestätigen. Den Unterschied im Bericht festhalten.
2. **Skillweg** und **Material** prüfen. 78/150, 18/8/6, sieben Punkte bis zum Ziel, sechs Versuche aus den Taschen und eine fehlende Phiole für den +1-Weg. Die echte Chance und die Reserve bleiben unbekannt. Die aktuelle Farbe von 2332/2334/2335 ohne Lernen vergleichen.
3. **Was wäre wenn?** auf 50 %, 75 % und wieder Aus stellen. Unter **Vergleich** die Reservestufe wechseln. Bei fehlender Markttiefe darf nur eine theoretische Versuchsanzahl erscheinen. Keine geänderte echte Einkaufsliste. Reiter und Seiten bei Neuberechnung sowie eine begonnene, unbestätigte Zieleingabe bei erneuter Erfassung prüfen.
4. Bei Bedarf Kor'geld nur öffnen. Falls das Angebot noch 20 Kupfer für fünf lautet, beträgt der Zukauf 20, der geplante Überschuss vier. Schließen und die Trennung von Historie und aktueller Verfügbarkeit prüfen. Keine Ware kaufen, kein Lernen, keine Herstellung, keine AH-Suche. Bei abweichendem Stand den Befund sichern und das Modell nicht durch Handlungen passend machen.
5. WoW regulär beenden und wie bisher den Desktop-Export starten. Alternativ aus dem technischen Worktree `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\forever-ah-phase2\Export-TestReport.ps1`. Ergebnis im Dokumente-Ordner unter CraftDeja-Testberichte. Null eigene Sendungen, Auslöser, Auftragszahl, Anzeige und Rechenzeiten prüfen. Die echte dynamische Reaktion auf weitere Herstellversuche bleibt bis zu einer eigenen späteren Freigabe offen.

Unverändert bleiben der manuelle AH-Start mit maximal 29 Detailanfragen, 0,50 s Pause, 128 Detailzeilen und die native Drosselung. Wiederverkaufsoptimierung und ein grafischer Umbau sind zurückgestellt.
