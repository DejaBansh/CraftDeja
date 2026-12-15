# CraftDeja 4.x · Phase 5.10 · Installation und Abnahme

**1.0.0-phase5.10** ist ein separates Testaddon für Forever 1.60.1, Build 71427, Interface 16001. Der Build ist offline geprüft. Die Live-Abnahme steht aus. Keine automatische Herstellung, kein Kauf, kein Verkauf, keine Übergabe an Produktivpreise.

- Build bf93451acb8efd1f93575f3bcfa3d260e81a1013 auf feature/native-auction-house. Basis 5d89ee742b6ee62f7100eb0552164e40fa1c6a7e, Phase 5.9 f55e58d688a218553740ed9eb88b1601c9da86cc.
- ZIP CraftDejaForeverAHPhaseFive-1.0.0-phase5.10.zip, SHA256 0255B159154788342476B8507B02F3036D719FF37E280A5518A4C768713DEB43. [Manifest mit 21 Quellblobs und 14 Dateien](evidence/forever-phase5-10.json).
- Lokal liegen ZIP, Manifest, vollständiger Diff und HANDOVER.json unter reports/tests/forever-phase5-10/package. Dieser Ordner bleibt privat. Der vollständige Übergabecommit steht im lokalen HANDOVER.json.
- Reproduktion aus dem zugeordneten Git-Stand im Repository-Stamm mit PowerShell 7 und Git. Auf dem separaten GitHub-Sicherungsbranch dessen eigenen Commit angeben. Ein erster frischer Windows-Klon erzeugte neun zusätzliche CR-Zeichen ausschließlich im eingebetteten Economy.lua-Text. Die lokale .gitattributes-Regel erzwingt deshalb LF für Build-Phase2.ps1. Sie ändert keine Paketdatei. Der Builder verwendet die Git-Blobs. Die ZIP-Datei ist vom lokalen Pfad unabhängig.

```powershell
$d = 'tools/forever-ah-phase2'
& "$d/Build-Phase2.ps1" -Phase5 -Commit (git rev-parse HEAD) -OutputDirectory reports/tests/rebuild510
Expand-Archive reports/tests/rebuild510/CraftDejaForeverAHPhaseFive-1.0.0-phase5.10.zip reports/tests/rebuild510/exact
lua51 "$d/Verify.lua" reports/tests/rebuild510/exact/CraftDejaForeverAHPhaseFive phase5 reports/tests/rebuild510/test.lua none watch
```

## Abnahme von 5.9

Nur die Rohabschnitte 1797313585 und 1797313845 aus CraftDeja-Testbericht-20261215-065507-360.txt, SHA256 7AF028A3D6AE1D20429FC6AF1559A138A174D96050BEA4C52DDE9B7425ACB6BA. Der lokale Abgleich von Laufpaar, Rückbau, allen 18 Bedarfszeilen und 154 externen AH-Preiszeilen ist in replay59.log festgehalten. Replay59.txt enthält allein Item-ID, Kupfer und Menge in Originalreihenfolge. Keine Auktions- oder Spieler-IDs.

- Vollscan 242927/242927, eine Anfrage, 70,689 s einschließlich 15,039 s Antwort. 55,650 s danach, 22,908 s je 100000 Lose, 3940 Blöcke, Spitze 6,685 ms, zwei über 2 ms. 132 FPS-Stichproben mit 73,7 im Mittel und 68,6 als Minimum. 771 Commodity-Übersichten, davon 283 teilweise.
- Persönlich 3/3 erlernt eingeplant und berechnet, fünf vollständige Commodity-Abfragen, zwei geteilte Ziele, kein Archivtreffer, 7,881 s. Auswahl 2,86 ms, Profit 1,04 ms. Netto nach bisheriger Wiederbeschaffung für 7183, 1245250, 1245246 jeweils −70, +15, +118 Kupfer. Neun Bedienaktionen bei unverändert fünf Sendungen. Beide Läufe complete und 59/59 entfernt.
- 7183 → 5997. Bedarf je ein Stück 765, 2447, 3371. Tasche 26/16/4, Geld 320 Kupfer. Der Test liest die originalen Marktstaffeln und berechnet die Zahlung neu.

| Vorgänge | Fehlmengen in dieser Reihenfolge | Zahlung in Kupfer | Beleg |
|---:|---|---:|---|
|1|0/0/0|0|live + Replay|
|4|0/0/0|0|live + Replay|
|5|0/0/1|17|live + Replay|
|17|0/1/13|95|live + Replay|
|20|0/4/16|244|Replay|
|21|0/5/17|288|Replay|
|22|0/6/18|332|Replay|
|27|1/11/23|586|live + Replay|
|100|74/84/96|5294|live + Replay|

Die Bestandsanrechnung ist für diesen Charakterfall bestätigt. Es gibt keinen Beleg für einen Verkauf, die Rundung auf dem Server, die tatsächliche Gebindeverfügbarkeit oder eine garantierte Herstellbarkeit.

## Lernstand und Berechnung

Zwei Aufnahmen von Beruf 171 mit GetAllRecipeIDs, nicht mit dem gefilterten Ersatzpfad. Jeweils 195 im Katalog, 194 gelistet, 3 positiv, 191 explizit negativ, eine offene Zuordnung. In 5.9 kann ein negativer Zustand nur bei gelisteter, identischer Rezept-ID mit learned=false entstehen. Ohne die 194 gelisteten IDs lässt sich aus den Summen weder eine konkrete fehlende ID noch der Grund bestimmen. Auch eine positive Auskunft außerhalb der Liste ist möglich. Der alte Export protokolliert nur die positiven Treffer und Summen. Kein Rang-, Varianten-, Filter- oder Entfernungsgrund wird unterstellt.

5.10 schreibt je offener ID eine Lernlücke mit der tatsächlich beobachteten Ursache. Ungefilterte Liste zuerst, gefilterte Liste als Ersatz, Abgleich individueller Rezept-ID und positiver Zauberbelege im eigenen Fenster. Bei fremdem Fenster, widersprüchlicher Identität oder fehlendem Beleg bleibt der Zustand offen. Gespeichert werden nur positive IDs und Provenienz pro Charakter und Beruf, Schema 1, Build, Zeitpunkt, maximal 32 Charaktere. Das Archiv liefert höchstens 24 Stunden einen Hinweis bei passendem Build. Die aktive Auswahl erfordert die aktuelle eigene Sitzung. Keine Übernahme eines fremden oder veralteten Profils als Herstellfreigabe. Ein positiver Lernstand sagt nichts über Werkzeuge oder Station aus.

Für 3371 verwendet die Testlinie die bestehende Händlerreferenz aus src/Data/VendorReagents.lua und ProfitTest.lua. Horde 3,4 pro Stück ergibt 17/5, Allianz 4 ergibt 20/5. Das ist eine hinterlegte Annahme mit unbegrenztem Bestand. Der produktive Händlerpfad in src/Client.lua kann beobachtete Packungen berücksichtigen. Keine aktuelle Händlermessung, keine Annahme eines weiteren Rabatts. Die bestehende Einkaufsoptimierung vergleicht ganze Packungen und tatsächlich verfügbare AH-Staffeln für die jeweilige Menge.

Die Zahlungsrechnung zieht zuerst Taschenbestand ab. Die vollständige Wiederbeschaffung bewertet alle Zutaten unabhängig vom Besitz. Der wirtschaftliche Wert zieht nur den nutzbaren Rest der dabei gewählten Wiederbeschaffung zum proportionalen Referenzwert ab. Ganze Kupfer für Zahlungen, ganze Fünftel für Bewertungsbeträge. Der Rest des tatsächlichen Einkaufs wird separat gezeigt. Bei fünf Herstellungen kauft der Spieler eine Packung, verbraucht eine zusätzliche Phiole und behält vier im Modellwert von 13,6 Kupfer. Die Wiederbeschaffung für fünf nutzt die ganze Packung. Bei einem Elixier sinkt der Bewertungsaufwand von 78 auf 64,4, das wirtschaftliche Netto ist −56,4. Die bisherige Rangliste bleibt vergleichbar. Marge = wirtschaftliches Netto / Bruttoerlös, ROI = wirtschaftliches Netto / Verbrauch. Fehlende Werte und Nullnenner bleiben offen.

Maximal bezahlbar verwendet die monotone Zahlungskurve der festen Zutaten und eine binäre Suche bis zur Eingabegrenze (Standard 100). Bei endender Preistiefe meldet die Ansicht eine Untergrenze. Preistiefe wie 13173 meint Gesamtbedarf ohne Geldlimit. Weder diese Zahl noch die 21 bezahlbaren Vorgänge sind eine Gewinnempfehlung.

AH-Gebühr weiterhin eine Schätzung von 5 %, abgerundet je hergestelltem Commodity-Los bzw. vergleichbarer Einzelauktion. Hundert getrennte Lose zu 8 ergeben so 0, eine einzige Abrechnung über 800 ergäbe 40. Getrennte Ausführungen können andere Summen ergeben. Die geprüfte Forever-Mailanzeige liest die tatsächliche Provision aus der Rechnung. Die lokale API liefert daraus keine universelle Vorhersage der serverseitigen Teilausführungen. Kein belegter Verkauf im Test. multi_price_unknown bleibt gesperrt.

## Marktbeobachtung und Speicherung

Watch.lua und WatchView.lua greifen nur im Testaddon auf CraftDejaForeverAHObservations zu. Accountweite IDs, Vollkeys für Commodities oder vollständige item:-Nutzdaten für exakte Einzelvarianten. Namen und Symbole dienen der Anzeige. Die mit 71427 archivierten Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionData.lua und Camelot/Blizzard_AuctionData.lua erzeugen AuctionCategories mit geerbten Filtermengen. Der Treiber liest zur Laufzeit die lokalisierten Knoten und die Klassen-, Unterklassen- und Inventartyp-Filter. Signaturen aus sortierten numerischen Tupeln und Elternpfad schützen gegen sprachabhängige Sortierung. Bei Kollision oder geändertem Filter keine stillschweigende Neuzuordnung. Spezielle Suchdienste wie der Tokenmarkt erhalten keinen eigenen Transport. Keine Änderung an Blizzard-Favoriten.

Maximal 2048 Favoriten und 64 Gruppen. Ein Klassenindex plus Memoisierung je Item-ID im ersten Vollscanpass. Auch außerhalb des Rezeptkatalogs gefundene Ziele gehen in den vorhandenen Prüfpass. Bis 8192 Kategorieziele plus ausdrücklich gespeicherte IDs, bis 32 unterschiedliche Links je Ziel als Varianteninventar. Fehlende Metadaten und Überläufe werden gezählt. ID-Auswahl zeigt Varianten, bewertet aber nur die nach den bestehenden Regeln vergleichbare Basis. Modifizierte Varianten werden sichtbar, ohne ihnen den Basispreis zuzuweisen. Bis zur eigenen Bestätigung keine Bewertung abweichender Suffixe, Haustiere oder unklarer Mehrstückangebote.

Ein persönlicher Auftrag belegt zuerst vollständige Rezeptpakete einschließlich des gewählten Ziels. Übrige Plätze werden mit den aktiven Beobachtungen gefüllt. watchscan reserviert das Budget ausschließlich dafür. Reihenfolge nach bisheriger Berücksichtigung im selben Marktstand, ältester Detailbeobachtung, Einzelpin und ID. Gemeinsame IDs belegen einen Platz. Bei Mehrfachzuordnung gilt die engste Preisgrenze. Ein Filter prüft den Übersichtshinweis, er ist keine Kauforder. Keine neue Queue, keine Folgebatches. Maximal 29 neue Anfragen, Zusatzpause 0,50 s, Ready/Bids, 128 Detailzeilen, Vollkey, Nachlauf, Fremdverkehr, kontrollierte Teilabschlüsse und accountweite Vollscanpause bleiben erhalten.

Die Übersicht ist nur ein Auswahlhinweis. Die Historie erhält ausschließlich neu validierte, gespeicherte lokale Details aus done oder kontrolliertem partial bei konsistenten Abschlusszahlen und vollständigem Rückbau. Einzelangebote brauchen identische geprüfte Referenz und belegten Einzelbezug. Fehlende, mehrdeutige, unvollständige, bekannte eigene oder zuletzt fehlgeschlagene Daten liefern keinen Messwert. Kein Nullpreis. recent_observation beschreibt das Alter des lokalen Abrufs, attribution und freshness bleiben unverified. Ein lokaler Zeitstempel beweist weder Antwortidentität noch Cachefrische. Keine neuen Werte aus erneutem Anzeigen oder Archivwiederverwendung.

Schema 1 trennt Markt, Vollkey, Preisbasis und für Einzelauktionen die Referenz. Je UTC-Tag letzter geeigneter Mindestpreis, mengenbezogener unterer Median, verfügbare Menge und Zahl vergleichbarer Zeilen (bei Commodity keine behauptete Anzahl einzelner Verkäufer), Scanbezug, Tagesbereich und Stichprobenzahl. Ein Tageswert pro Tag für spätere Vergleiche. 512 Serien à 35 Tage, bei Kapazität älteste Serie verdrängt. Bei 29 immer neuen Zielen reichen 512 Plätze für 17 vollständige Läufe, bei wiederkehrenden Favoriten bis zu 35 Tage. Älteres sofort ausgeblendet und je Detailabschluss bis zu 32 Serien bereinigt, kein Hintergrunddienst. Fremde Schemata werden ohne Überschreiben gesperrt. Die 5.9-Daten bleiben separat. Die Testjournalrotation betrifft ausschließlich die jüngsten sechs Versuche der neuen Version. Desktop-CMD liest weiterhin CDJ5-Zeilen. Unveränderte erneute Exporte verwenden die jüngste identische TXT.

Phase 5.11 kann echte Tageswerte nach 7/30 Tagen, Ausreißern und Datenqualität bewerten. Angebotspreise und verschwundene Lose belegen keine Nachfrage. Keine Absatzprognose oder Wiederverkaufsempfehlung.
## Prüfung und Grenzen

Windows WoWLua 0.13.14 im Release-Profil mit SkipBuild, Versionsstand des Spieleraddons 4.0.0-alpha.18, unveränderte Basis 5d89ee7. 805/805 in 331 Dateien einschließlich NativeAHSuite. Der Spielerstand wurde nicht neu gebaut. Zusätzlich 545 Queue-, 165 Adapter-, 6 Scanplan-, 14 Profit- und 15 Auftragsfälle. Der Spieler-Nachweisindex bleibt getrennt vom Testaddon.

Die Modellläufe am entpackten Test-ZIP verwenden gemeinsame Basistests und werden daher nicht addiert. Standard 38, Ablauf 5.8 mit persönlichen Modellen 43, 5.7 und 5.6.4.1 je 40, Preise 41, Budget 43, Paar 50, Lose 39, Zeilenlimit 44 und Schlüssel 39. Darin Vollkey-Kaltstart, Nachlauf, 128/129, Fremdverkehr, Teilergebnis, Preisbezug, DE/EN, gemischte Scans, Taschenbestand und Lernstatus. Der ältere Ablaufparser kennt das Zeitpaar aus 5.9 nicht. VerifyWatch prüft dafür die oben genannten fünf ID-Staffeln mit den drei echten Katalogrezepten. Kein synthetischer Nachweis für eine nicht exportierte negative Rezeptliste.

Die neuen Prüfungen beinhalten die anonyme 5.9-Rechnung, Lücken in der Preistiefe, Varianten, Märkte, fremdes Schema, Tagesgrenzen, Deduplizierung, Gruppen und Kategorievererbung, Restbudget sowie eine katalogfremde Modell-ID 999999 über Vollscan, Detailabruf und Cache. Einmal gesendet, Cachelauf null, vollständiger Rückbau. 100 Ansichtsaufrufe ohne Transport oder OnUpdate. Keine Behauptung über die tatsächliche grafische Darstellung vor dem Live-Test.

### Performance

| Stand | Echte Lose | Nach Antwort je 100000 | Blocksumme je 100000 | FPS Mittel | Modell Prüfpass 48000 |
|---|---:|---:|---:|---:|---:|
|5.8|332905|19,744 s|2694 ms|93,1|174 ms|
|5.9|242927|22,908 s|2442 ms|73,7|175 ms|
|5.10|offen|offen|offen|offen|174 ms|

Modell lua51, gleicher 48000-Lose-Datensatz, sechs gewertete Läufe nach Aufwärmen. os.clock unter Windows dient dem Laufzeitvergleich, keine isolierte CPU-Zeit. Nulltimer auf 30 bzw. 120 simulierte Bilder/s gelegt. Letzter Zeilenabruf bei 14,517 bzw. 4,567 s in allen drei Ständen. Keine echte Serverwartezeit modelliert. Die Differenz von 1 ms im Prüfpass ist kein Leistungsnachweis.

| Auswahl | Index mit 242927 Prüfungen | Neuer Aufbau | Gruppen-/Filterwechsel |
|---|---:|---:|---:|
|keine|2 ms|<1 ms|<1 ms|
|5|11 ms|<1 ms|<1 ms|
|100|12 ms|1 ms|0,2 ms|
|1000|11 ms|2 ms|2,7 ms|
|8192 breite Kategorie|14 ms|27 ms|23,7 ms|

Synthetische Getter. Zwei überlappende Gruppen, zehn Wechsel, 500 Zugriffe auf dasselbe Modell unter der Messauflösung. Große Listen werden nur seitenweise gezeichnet. Der breite Erstaufbau kann einen Frame überschreiten und bleibt live zu messen. Bei 8192 Treffern etwa 10,46 MiB einschließlich synthetischer Eingaben und Index. Voll belegte Historie nach GC ca. 4261 KiB statt 12861 KiB vor Verdichtung, 1526570 Byte Testserialisierung. Schreiben in eine Lua-Zeichenfolge 88 ms und Laden 39 ms im Modell. Kein WoW-Login-/Logout-Messwert. 600 zusätzliche Verdrängungen, danach 16 begrenzte Bereinigungen bis leer. Die Speichergrenze zählt Serien und Tage, keinen garantierten Bytebetrag. Längere echte Referenzlinks, getrennte Märkte und die native Serialisierung verändern die Größe.

## Live-Anleitung für Tim

Nur nach separater Freigabe. Kein Start beim Login. Bei Fehlermeldung, unerwartetem Verkehr oder falschem Markt `/cdj-ahphasefive stop`, Bericht erhalten, nicht automatisch erneut starten.

1. Frische UI mit Blizzard und CraftDejaForeverAHPhaseFive allein. Build 71427 prüfen. Am leeren AH `/cdj-ahphasefive watch`. Gruppe benennen und anlegen. ID 765 und eine handelsübliche ID außerhalb der eigenen Rezepte speichern. Für eine Kategorie das Eingabefeld leeren, gewünschten Knoten wählen und **Merken** drücken. Zweite Gruppe anlegen und über **Gruppe +/-** überlappend zuordnen. Eine kleine Gruppe aktivieren. Noch keine Anfrage.
2. Nach Ablauf der accountweiten Sperre von mehr als 15 Minuten einmal `/cdj-ahphasefive replicate 15` im leeren AH. Keine andere AH-Aktion. Abschluss und Rückbau abwarten, dann regulärer Neustart.
3. Innerhalb von 15 Minuten nach der Übersicht im eigenen, ungefilterten Alchimiefenster `/cdj-ahphasefive profile`, dann `/cdj-ahphasefive pick 7183`. Im leeren AH einmal `/cdj-ahphasefive personal`. Persönliche Ziele zuerst, dazu freie Plätze für die aktive Auswahl. Höchstens 29 neue Anfragen. Kein zusätzlicher Detailstart für diese Sitzung.
4. Nach Abschluss `/cdj-ahphasefive view`. Bestand, 1/5/20/21/22 und **Max. bezahlbar** vergleichen. Die 21 gelten nur bei exakt den Referenzpreisen und Beständen. Wirtschaftliche Werte, verbleibende Packung, tatsächliches Einkaufsgeld und Lernlücke prüfen. In **Markt** Kategorie, Gruppen, Grenzwert, Datum, Qualität und Tageswerte vergleichen. Sprache, kleine Fenster, Scrollen und fehlerfreie Zeichen prüfen.
5. WoW regulär beenden. Desktop **CraftDeja Testbericht exportieren**. Beim nächsten Login `/cdj-ahphasefive watch` öffnen und Persistenz ohne weiteren Abruf prüfen. Ggf. separat freigegeben statt Schritt 3 in eigener Sitzung mit frischer Übersicht `/cdj-ahphasefive watchscan` für das alleinige Favoritenbudget. Keine automatische Reihe.

Offen bleiben insbesondere reale Kategorienabdeckung, Varianten, Callbackzeiten, tatsächliche Händlergebinde und Auktionsabrechnungen, Laufzeit bei breiten Gruppen, native Speicherung, Tageswechsel und belastbare Beobachtungen über mehrere Tage. Keine Verkaufsableitung, keine Phase-6-Prognosen und kein Master-Audit.

## Git und Sicherung

Der getrennte 4.x-Worktree stammt vom gemeinsamen Commit 374d3b20d80903b3668db7a6499f7a26e2ef76a3. Vor Arbeitsbeginn 182 eigene Commits und ein separater GitHub-Dokumentationscommit 7f6675cb65e11944462a1239f825d95ded9c4467 mit fünf Projektdateien. Ein direkter Fast-Forward war unmöglich. Die beschlossenen Planinhalte bleiben erhalten, die historische Installationssperre wird nur für diesen ausdrücklich freigegebenen isolierten Test ersetzt. Kein Merge, kein Force-Push. Der zusätzliche Sicherungsbranch codex/craftdeja-4x-phase510 enthält die Quellblobs und freigabefähigen Belege ohne private Vorgeschichte. Das vollständige lokale Git-Bundle und die separat kopierten Arbeitsdateien bleiben privat. Veröffentlichung und Produktivpreisfreigabe sind ausgeschlossen.

## Installation und Rückkehr

Forever 1.60.1.71427 war vollständig geschlossen. Aktualisiert wurde ausschließlich Interface/AddOns/CraftDejaForeverAHPhaseFive. Die Sicherung enthält alle zwölf geprüften Vorgängerdateien von 5.9 und die beiden geprüften Test-SavedVariables einschließlich .bak. 14 installierte Dateien stimmen mit dem neuen Paket überein. Alle 93 Spielerdateien entsprechen dem früheren Alpha.10-Installationsnachweis. Die Prüfsummen von 543 SavedVariables-Dateien und Addonlisten stimmen vor und nach der Installation überein. Unter 66828 weiteren Dateien änderte sich nur TradeSkillMaster_AppHelper/AppData.lua. Zeitstempel 07:33:30 während der ersten Inventur, vor der zweiten Prozessprüfung um 07:34:40 und vor der Installation. TradeSkillMaster lief parallel. Der erste Gesamtdigest war dadurch unterschiedlich. Erhaltene Einzellisten und nachträgliche symmetrische Differenz weisen die einzige Abweichung aus. Keine Bearbeitung dieser Datei. Drei Prüfungen aller Prozesse ohne WoW. Kein Spielstart durch Codex.

Unter reports/install/forever-phase5-10/ liegen INSTALLATION.json, BACKUP.json, RECHECK.json und backup/. Für eine Rückkehr erst WoW regulär beenden und die neuen Ergebnisse separat sichern. Den Testordner außerhalb von AddOns aufheben und den vollständigen Vorgängerordner aus backup/CraftDejaForeverAHPhaseFive einsetzen. Beide gesicherten Testdateien aus backup/WTF an den ursprünglichen Relativpfaden wiederherstellen und mit BACKUP.json vergleichen. Kein anderer Addonordner gehört zu dieser Wiederherstellung.
