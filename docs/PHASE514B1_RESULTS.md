# Phase 5.14B.1 · Lokale Korrektur nach dem ersten Besuchstest

16.12.2026 · Forever 1.60.1 / 71427 / Interface 16001 · isoliertes Testaddon. Alle zehn Punkte sind im Modell bearbeitet. Die gemeinsame Live-Abnahme steht aus. Keine Installation, keine Preisfreigabe, keine Charakteraktion. Die Ersteinrichtung und das Spieleraddon blieben unverändert.

## Was aus 5.14B tatsächlich bekannt ist

Der private TXT-Export hat 17.012.104 Bytes und 287.080 Zeilen. Nur vollständige Blöcke mit nicht eingerücktem START der exakten Version 1.0.0-phase5.14B zählen. Die vorangestellte letzte Messung wurde ausgeschlossen. Es bleiben fünf Pläne und ein Händlerbesuch. Generationen 112, 114, 116, 117 und 119 benötigten 6,1673 / 6,3159 / 10,8962 / 6,3779 / 7,8183 ms, jeweils 110 von 1600 Expansionen. Größter Block 1,5838 ms. Aus Generationen und Lücken lässt sich keine Gesamtzahl von Berechnungen rekonstruieren.

Die getrennten Besuchsdaten enthalten auch den Lehrer mit 17 Namen, Gebühren und Skillanforderungen, davon sieben verfügbar und zehn gesperrt. Die alten Besuchsdaten belegen nicht alle Link-IDs und dritten Skillrückgaben. Für den Adaptertest wurden die beobachteten API-Formen und die Zuordnungen der Projektleitung nachgebildet. Die Händleraufnahme enthielt zuvor nur die zwei Vorlagen. Private Daten und das Originalarchiv bleiben lokal.

## Befunde und Nachweise

| ID | Ursache in 5.14B | Änderung und Prüfung in 5.14B.1 |
|---|---|---|
| B1-01 | Nur spell und enchant lieferten Zauber-IDs. item bezeichnet hier das Produkt. | SkillAccess indiziert die Ausgaben einmal rückwärts. Beruf, Katalog, verfügbare Identitätsmerkmale und lokalisierte Namen grenzen Kandidaten ein. Fehlender Link, Mehrdeutigkeit oder Widerspruch bleiben offen. Rang und Vorlage bleiben getrennt. 17/17 im DE- und EN-Modell. |
| B1-02 | Ohne Zuordnung fehlte der Erwerbsweg. Die Katalogschwelle allein bildet eine konkrete Lehreranforderung nicht ab. | Der Adapter kombiniert aktuellen Besuch, Beruf, Charakter, Status, Voraussetzungen, expliziten Lernstand und GetTrainerServiceCost. SkillReq mit negativem Erfüllungsmerkmal sperrt. Die Gebühren bleiben auch bei Materiallücken sichtbar. Ein fehlender Listeneintrag ist kein negatives Lernzeugnis. |
| B1-03 | Der Vorlagenfilter verwarf vier Verbrauchsgüter vor der Preisaufnahme. | Zutatenindex neben dem Vorlagenindex. Aktuelles Angebot hat Vorrang vor der Referenz. Preis, Gebinde, Bestand und Zusatzkosten bleiben getrennt. 6/6 erfasst. |
| B1-04 | Das Leeren der Berechnung setzte auch den Reiter zurück. | Bedienzustand getrennt, Ergebnis während Aktualisierung als veraltet markiert. Geld, Inventar, NPC-Wechsel, manuelles Planen und Abbruch im UI-Modell geprüft. |
| B1-05 | Eine gemeinsame Seitenposition ging bei jeder Aktualisierung verloren. | Pro Reiter merken und auf vorhandene Seiten begrenzen. Material 2, Vergleich 2/3/4 und Preisbedarf stabil. Neue Zieleingabe bleibt bei alter Berechnung erhalten. |
| B1-06 | Die Ereignismeldung selbst löste Invalidierung aus. | Relevante Werte vergleichen, Ereignisse über 0,24 s bündeln, unveränderte Besuche erkennen, überholte Arbeit abbrechen. Keine Neuberechnung bei identischem Inventar oder fachfremdem Zauber. |
| B1-07 | Sechs gemeinsame Einträge verdrängten Besuche. | Kopf, Summen, NPCs, Fehler und Pläne getrennt. Lasttest hält beide Besuchsarten und vollständige Zähler trotz Detailrotation. |
| B1-08 | Der Skillpfeil war im Clientfont nicht zuverlässig darstellbar. | ASCII-Bereich 75 - 85 in DE/EN. Sichtkontrolle im echten Client offen. |
| B1-09 | Der bekannte Teilbetrag eines Weges mit Preislücken konnte wie dessen Endpreis wirken. | Vollständig bezifferbare Auszahlung vor offener Zahlung, dann Fehlmenge und Modusvergleich. Keine Nullbewertung fehlender Zutaten. Die vier Modi bleiben erhalten. |
| B1-10 | Versionsübergreifender Gesamtexport einschließlich wiederholter Zusammenfassung und Desktopziel im alten Arbeitsordner. | Letzte abgeschlossene Sitzung als Standard, unvollständige Sitzung kenntlich, Archivmodus separat. Alte skillVisits im Archiv verfügbar. CMD und direkte PowerShell-Ausgabe bytegleich an derselben Modellprobe. |

### Lehrer Yelmak, NPC 3347

Produkt und Rezeptzauber in Reihenfolge der beobachteten Liste. Die Zuordnungen sind Prüferwartungen in Verify514B1.lua. Der Laufzeitcode enthält keine entsprechende NPC-Sondertabelle.

| Position | Produkt | Zauber | Position | Produkt | Zauber |
|---:|---:|---:|---:|---:|---:|
|1|2454|2329|10|3383|3171|
|2|3382|3170|11|6372|7841|
|3|279956|1230564|12|3385|3173|
|4|249409|1249630|13|249430|1249631|
|5|2456|2332|14|3388|3176|
|6|249410|1249633|15|6371|7837|
|7|2458|2334|16|3389|3177|
|8|6370|7836|17|6373|7845|
|9|5996|7179| | | |

Beim ersten Eintrag gilt am Lehrer die beobachtete Schwelle 15 trotz Katalogwert 1. Mit 75/150, passendem Profil und explizit nicht gelerntem Rezept gehen 50 Kupfer genau einmal in zehn Nutzungen ein. 134836 ist das Icon. Der Test durchläuft API-Modell, Zugangsadapter und Planer. Gegenkontrollen sperren unavailable, unbekannten Lernstand und widersprüchliche Belege. Ein zulässiger Weg muss nicht gewinnen.

### Kor'geld, NPC 3348

| Item | Art | Menge je Zahlung | Kupfer |
|---:|---|---:|---:|
|3371|Material|5|20|
|3372|Material|5|200|
|8925|Material|5|2500|
|18256|Material|5|30000|
|5642|Vorlage 6624|1|1800|
|13478|Vorlage 17554|1|13000|

Beide Vorlagen sind gelistet, unbegrenzt, Bindungscode 0. Das belegt keine erlernten Rezepte. Bei begrenztem Bestand nur ganze gedeckte Gebinde ansetzen. Die genaue Einheit des endlichen Bestands ist noch live zu prüfen. Ausverkauft, unbekannte Verfügbarkeit und ungeklärte Zusatzwährungen erlauben keinen gesicherten Erwerb. Nach Schließen ist der Besuch historisch.

**Zahlungsnachweis** für zehn Nutzungen mit vier eigenen Phiolen und keiner Reservierung. Sechs fehlen, zwei Fünfergebinde liefern zehn Stück, die Auszahlung beträgt 2 × 20 = 40 Kupfer und vier bleiben übrig. Kein zweiter Einkauf für denselben Bedarf. Geprüfte Mengen 0, 1, 4, 5, 6, 9, 10, 11 und 100 sowie ein Gebinde zu 20 plus ein AH-Stück zu 3. Die frühere Referenz 17 pro Gebinde ergibt im historischen Modell weiterhin 34.

Bei Alchimie 75/150 bis 85, 99.720 Kupfer, abgelaufener Marktübersicht, 26 Silberblatt gemäß Vorreferenz, 16 Friedensblume, keinem Maguskönigskraut und vier Phiolen zeigte B zuerst 2331 mit zehn fehlenden Kräutern und 34 Kupfer Teilbetrag. Bei identischen Eingaben und offenem Händler zeigt B.1 zuerst 7183 mit 40 Kupfer belegbarer Zahlung. Der wirtschaftliche Wert der vorhandenen Kräuter bleibt offen. Daraus folgt weder eine Garantie für zehn Skillpunkte noch ein Kostenoptimum.

## Ereignisse, Bericht und Restgrenzen

Guide und SkillView vergleichen die fachlichen Eingaben. Geld, relevante Taschenbestände, Beruf, Rang, Lernprofil und Quellen gehen in die Entscheidung ein. Ein eigener Herstellzauber ohne Skillanstieg veranlasst den Ressourcenvergleich. Ein unveränderter relevanter Zustand löst keine weitere Planung aus. Während laufender Arbeit bleiben Änderungen vorgemerkt. Ein veraltetes Ergebnis darf die Eingabe nicht ersetzen. Lange Besuche werden zeitlich aufgeteilt und nach Schließen oder Wechsel verworfen.

Im Modell führten 100 gleiche Taschenmeldungen, 100 fachfremde Zauber und eine irrelevante Bestandsänderung zu null zusätzlichen Plänen. Eine zusammenhängende relevante Änderung führte zu einem Plan. Skillanstieg, Neuberechnung, Eingabe während der Suche, Abbruch, aktiver Scan, unveränderte NPC-Daten und Leerlauf wurden separat geprüft. Es bleibt kein periodischer Arbeitstimer.

Das Sitzungsjournal verwendet Zeit und fortlaufende Seriennummer, Versions- und Buildkennung, Sequenz und Abschluss beim Logout. Vier Sitzungen bleiben verfügbar. Je Sitzung höchstens 16 Planblöcke, je fünf Lehrer- und Händlerblöcke, 64 Angebotszeilen je Besuchsauszug, zwei historische Blöcke, 32 Fehler-, 64 Aktions- und 16 Scanblöcke. Der geschützte Kopf und die Zähler bleiben bei Detailrotation erhalten. Das Archiv kann nur noch gespeicherte Daten exportieren. Frühere Verdrängung lässt sich nicht rückgängig machen.

**Lastlauf je Sprache** mit 10.223 Ereignissen, darunter 10.102 Taschenmeldungen, 102 erfolgreiche Zauberereignisse, fünf Geldmeldungen, eine Skilländerung und 13 NPC-Ereignisse. 10.001 gebündelt und 10.209 irrelevant überschneiden sich. 116 gestartete Pläne = 113 abgeschlossene + 3 abgebrochene + 0 fehlgeschlagene. Eine separate Ablehnung während eines Scans, ein veralteter NPC-Lauf, je zwei erhaltene Lehrer- und Händleraufnahmen. 3.946 ausgelassene Details = 1.061 Aktionen + 886 Angebotsdetails + 1.999 Planzeilen. Null eigene Sendungen. Simulation mit absichtlicher Überlastung, keine gemessene reale Sitzung.

Windows PowerShell 5.1 und Verify-Export514B1.ps1 prüften alte Berichte, mehrere Sitzungen, Rotation, fehlenden Abschluss, Archivauswahl und identische Wiederholung. Die lokale Desktop-Verknüpfung wurde nach Sicherung auf die CMD im technischen Worktree umgestellt. Die Modellprobe über diese CMD ergab dieselben 55.260 Bytes wie der direkte Export. Die Größe ist kein Kompressionsvergleich mit der alten Gesamthistorie. Der bisherige Privatbestand ließ sich im Archivmodus mit Besuchsdaten lesen.

## Leistung und Speicher

Windows Lua 5.1, os.clock mit beobachteter Zeitauflösung 1 ms. Kurze Werte sind Mittel aus Schleifen. DE-Modell mit identischen Eingaben für B und B.1, ohne Server oder echte Bildrate.

| Vorgang | Wiederholungen | B in ms | B.1 in ms |
|---|---:|---:|---:|
| SkillAccess laden einschließlich Index |10|0,80|2,90|
| Lehrer 17 |100|0,03|0,07|
| Händler 6 |100|0,01|0,01|
| Lehrer 510, reine Verarbeitung |10|0,90|1,70|
| Händler 504, reine Verarbeitung |10|0,50|1,00|
| Zwei-Rezept-Plan |60|3,133|3,250|

Der Aufbau einschließlich Modulcode bindet nach GC ca. 629 statt 276 KiB, also rund 353 KiB zusätzlich. Der Vergleich isoliert nicht allein die Indextabelle. Der Mehraufwand für große Listen rechtfertigt verteilte Aufnahme und Vergleich. Bei Modelluhr mit 0,2 ms je Uhrlesung 85 bzw. 84 Arbeitsblöcke, keine reale Frameprognose. Der NPC-Pfad prüft das Zeitbudget um 1 ms. Gleichbleibende kleine Besuche lösen keine Folgeplanung aus.

100 manuelle UI-Pläne im neuen Modell kosten im Mittel 3,38 ms je Plan. Gesamtheap 6.843 KiB vorher, 16.165 KiB vor der anschließenden Mess-GC und 6.851 KiB danach. Differenz nach GC +8 KiB. 100 Gruppen zu je 100 identischen Taschenereignissen im Mittel 0,05 ms pro Gruppe. 1.000 kleine Journalzugriffe im Mittel 0,001 ms je Zugriff. Keine erzwungene GC im Spiel.

| Modell Skill 50 bis 125 | B / B.1 inkl. Projektion ms | Maximum B / B.1 ms | B.1 gehaltene KiB |
|---|---:|---:|---:|
|171|42 / 40|2 / 2|563|
|164|39 / 34|3 / 2|1101|
|165|44 / 43|2 / 3|1346|
|197|37 / 35|2 / 2|1047|
|202|45 / 44|2 / 2|633|

P50 und P95 der Blöcke je 2 ms in diesen fünf großen Modellen beider Versionen. Das weiche Ziel von 1,3 ms kann überschritten werden. Keine belastbare Aussage über FPS oder einen allgemeinen Geschwindigkeitsgewinn. Alle fünf erreichen 1.600 Expansionen. Suchbreite 6, 128 Resumes je Block, 600 Blöcke und 0,7 s aktive Zeit bleiben bestehen. Gegen größere Vergleichssuche 12/12 Ziele erreicht, 11/12 kostengleich, absolut im Mittel 1,33 und höchstens 16 Kupfer Abweichung. Keine Optimalitätsgarantie.

## Prüfumfang und reproduzierbares Paket

- Technische Basis 93831593ab85ad13a42c4e5b379e4ab6f4798797, Korrektur 1c1a59b1c8c9601a7f0fdb0eb57eaefc95d84d4f, Paketstand e94d95b0597b8e59adc94485c7d8f3a8f6126dbd. development 9bfc9c065871e1b4e552eb19753d5e51c8198175 blieb separat.
- Windows-WoWLua 0.13.14 über tools/Test-CraftDeja.ps1 -Profile release -SkipBuild für den unveränderten Spielerstand. 805 bestanden, 0 Fehler, 0 übersprungen in 331 Dateien, 282,47 s, neun Warnungen. Queue 545, Forever-Adapter 165, Scanplanung 6, Profit 14 und Aufträge 15 bestanden.
- Aus dem exakten ZIP VerifySkillData, VerifySkillPlan, Verify514 (32 feste Vergleichsfälle), Verify514B (16 Anbietermodelle), Verify514B1 in DE und EN. Historischer 5.13-Vergleich Verbrauch/Zahlung 484/34 und 904/574 erhalten. Guide, Watch und View einschließlich 200 Öffnungen bestanden.
- Überlappende Verify-Profile einzeln bestanden. standard 38, recent 43, prior 40, workflow 40, prices 41, budget 43, pair 50, lots 39, limit 44, key 39. Der Index zählt nur recent. Für historische Wiederholungen waren die passenden Ausgangsdaten vor dem Scan erforderlich. Mit falschem Nachzustand scheiterten beide Versionen. Keine Lockerung der Prüfkriterien.
- Zwei unabhängige Ausgaben desselben Buildcommits stimmen bytegenau überein. 302.404 Bytes. ZIP-SHA256 **3811B3BD98A22E7480B08879D491683222AD16158D44B1C551512022CDA0B9C9**. [Manifest mit 36 Git-Eingaben und 24 Dateihashes](evidence/forever-phase5-14b1.json). 24/24 Dateien einschließlich 21 Lua-Modulen verifiziert. TOC bis auf Version identisch, Ladereihenfolge und getrennte Testvariablen für Preise, Tests und Beobachtungen unverändert.
- Unveränderte AH-Grenzen von 29 Detailanfragen, 0,50 Sekunden Zusatzpause und 128 Detailzeilen. Vollscan-Sperre, Bindung, Fremdverkehr, kontrollierte Teilabschlüsse und Rückbau bleiben geschützt.

Nachbau aus dem technischen Worktree in einen freien lokalen Ausgabeordner und Modellprüfung nach Entpacken, mit Lua 5.1 im Pfad.

~~~powershell
$tools = 'tools/forever-ah-phase2'
$dest = 'reports/tests/514b1-local-check'
& "$tools/Build-Phase2.ps1" -Phase5 -Commit e94d95b0597b8e59adc94485c7d8f3a8f6126dbd -OutputDirectory $dest
Expand-Archive -LiteralPath "$dest/CraftDejaForeverAHPhaseFive-1.0.0-phase5.14B.1.zip" -DestinationPath "$dest/exact"
foreach ($locale in 'deDE','enUS') {
    lua51 "$tools/Verify514B1.lua" "$dest/exact/CraftDejaForeverAHPhaseFive" "$dest/model-$locale.lua" $locale
    if ($LASTEXITCODE) { throw 'Modellfehler' }
}
& "$tools/Verify-Export514B1.ps1" -Fixture "$dest/model-deDE.lua" -OutputDirectory "$dest/exports"
~~~

## Ein gebündelter Live-Test erst nach Freigabe

1. Nach separat freigegebener Installation eigenes Alchimiefenster 75/150 öffnen. Über `/cdj-ahphasefive` den Bereich „Beruf skillen“ wählen, Ziel 85. Taschenbestand und Geld ablesen. Kein AH-Einsatz.
2. Material, Vergleich und Preisbedarf aufrufen. Wenn verfügbar, auf eine Folgeseite wechseln. Auf Schriftbild, Fokus, Seitenposition und Kennzeichnung veralteter Ergebnisse achten.
3. Yelmak normal öffnen. Produktzuordnungen, Verfügbarkeit und das erste Angebot mit 50 Kupfer und Skill 15 prüfen. Schließen. Kor'geld öffnen und bei aktivem Besuch neu planen. Für Bedarf zehn, vier freie Phiolen und den bestätigten Preis 20 für fünf müssen zwei Gebinde, 40 Kupfer und vier Rest erscheinen. Bei anderen Eingaben die tatsächlichen Werte festhalten. Kein Lernen, Kaufen oder Herstellen.
4. Händler schließen, prüfen, dass das frühere Angebot nicht mehr als aktuell gilt. Regulär WoW beenden. Desktop-Export einmal starten. Im letzten Sitzungsbericht getrennte Besuche, Seiten, Auslöser, Zähler, Auslassungen und null Sendungen abgleichen. Nur bei Bedarf `.\CraftDeja-Testbericht-exportieren.cmd --archive` im technischen Worktree ausführen.

Offen bleiben insbesondere die tatsächlichen Ereignisfolgen und Rückgaben im neuen Build, die endliche Bestandssemantik, die echte Bildschirmanzeige, die Blockzeiten im Spiel und das erste reguläre Sitzungsende mit Export. Bis dahin bleibt B.1 eine lokale Offline-Übergabe.
