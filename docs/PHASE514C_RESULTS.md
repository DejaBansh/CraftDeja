# Phase 5.14C · Versuche, Skillchancen und Reserven

17.12.2026 · Isoliertes Testaddon für Forever 1.60.1, Build 71427, Interface 16001. Lokal geprüft. Keine Installation oder Spielaktion. Der Alchimist bleibt bei 75/150.

## Stand und Nachbau

- Technische Basis und origin/codex/craftdeja-4x-phase514-start beim Abruf `4b1a3feac6e1e22ab09b51a9ffacb40938240002`. development `9bfc9c065871e1b4e552eb19753d5e51c8198175`. Fetch ohne Prune, Ausgangsbaum sauber, keine Integration.
- Buildcommit `0d71a35bab473f9ec303a94f7299f39b7c638ad1`. Ergänzende Prüfungen `166122ddf127f2e0196bf87fdb72d0e112cb684e`. Die spätere Dokumentationsübergabe ändert keine Paketeingabe.
- [Manifest mit Quelldateien, Git-Blobs und Dateihashes](evidence/forever-phase5-14c.json). SHA256 des lokalen PACKAGE.json `E49D5072F4E8FDF3B87604510C73783FC769D2075A57C369FC3CB05C1A4F3B7E`.
- Lokal unter `reports/tests/forever-phase5-14c/final/CraftDejaForeverAHPhaseFive-1.0.0-phase5.14C.zip`, SHA256 `EE5426BAB77E2E8B8234FE6E89C60E0B504D623019AA955640D103132492AFB2`. Zwei Builds aus demselben Commit bytegleich, auch das Manifest. Alle 26 Dateien nach Extraktion geprüft, 23 Lua-Dateien unter Lua 5.1 kompiliert. Exakte Reihenfolge der TOC geprüft, SkillChance und SkillAttempts nach SkillPaths und vor SkillPlan, SkillView und Client. Die drei SavedVariables-Namen bleiben unverändert.
- Keine Änderung in src, an Spielerdaten, der Ersteinrichtung, an der AH-Queue, den Preisfreigaben oder dem Suchverfahren. Kein neuer Transport. Keine automatische Herstellung, kein Kauf.

```powershell
$d = 'tools/forever-ah-phase2'
$build = '0d71a35bab473f9ec303a94f7299f39b7c638ad1'
$dest = 'reports/tests/forever-phase5-14c/independent'
& "$d/Build-Phase2.ps1" -Phase5 -Commit $build -OutputDirectory $dest
$m = Get-Content "$dest/PACKAGE.json" -Raw | ConvertFrom-Json
Expand-Archive "$dest/$($m.package)" "$dest/exact"
$dir = "$dest/exact/CraftDejaForeverAHPhaseFive"
lua51 "$d/Verify514C.lua" $dir
lua51 "$d/VerifyAttempts514C.lua" $dir
lua51 "$d/Verify514B2.lua" $dir replay
lua51 "$d/VerifyQuality514B2.lua" $dir
lua51 "$d/Verify514B1.lua" $dir "$dest/model.lua" deDE
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$d/Verify-Export514B1.ps1" -Fixture "$dest/model.lua" -OutputDirectory "$dest/exports"
```

Neues leeres Ziel und Lua 5.1 im PATH verwenden. Optional als zweites Argument an Verify514C den privaten B.2-TXT übergeben. Er bleibt außerhalb von Git. Die Modelle laufen auch ohne diesen Bericht.

## Live-Referenz B.2

Der private TXT vom 17.12., 01:07:33, endet auf 818. Fünf Berechnungen in 181 s, 30 Ereignisse, 21 irrelevant, null Abbrüche, Fehler, eigene AH-Sendungen und Auslassungen. In allen fünf Schritten steht 75 bis 85 über zehn Aktionen 7183. Ziel im Ein-Punkt-Szenario erreicht. Kein Nachweis eines tatsächlichen Anstiegs. Auch drei Spellcast-Erfolgssignale im Sitzungszähler belegen keine zugeordneten Herstellungsversuche.

Horde, Orgrimmar, Level 10, 99.720 Kupfer, Vorrat 26/16/2/4/0 für 765/2447/2449/3371/785. Bei Yelmak 17 Dienste, sieben verfügbar, zehn gesperrt. 610 Expansionen, erster vollständiger Kandidat nach zehn, 24 Endkandidaten, 37,8709 ms aktive Zeit, stärkster Block 1,8190 ms. Keine Lernzahlung. Kor'geld hat sechs Angebote. Sechs fehlende Phiolen erfordern zwei Fünfergebinde zu je 20 Kupfer, vier bleiben übrig. Bei vier anderen Plänen sind Händlerdaten historisch, aktuelle Zahlung offen. Kein Rückgriff auf 34 Kupfer oder null. Beide Versionen reproduzieren das im Modell mit vorheriger Händlerbeobachtung. Der TXT-Test prüft die ursprünglichen Planzeilen zusätzlich. Der Benchmark ohne Händlerhistorie ist ein eigener Vergleich.

B2-01 und B2-02 sind im beobachteten Szenario funktional bestätigt. B2-03 zur Explorer-Markierung bleibt separat offen.

## Quellen und Grenzen

Abruf und lokale Prüfung am 17.12.2026. Nur Aussagen und API-Struktur ausgewertet. Kein fremder Code oder Datensatz übernommen.

| Quelle und Nutzung | Geltung und Befund |
|---|---|
| Lokales Blizzard-UI-Archiv camelot-installed-1.60.1.71427, Blizzard_APIDocumentationGenerated, proprietär, lesend | TradeSkillUIDocumentation, TradeSkillUITypesDocumentation und UnitDocumentation deklarieren ProfessionInfo, Rezeptfarbe, canSkillUp, numSkillUps, Rezeptbeginn, Itemresultat sowie Spielerzauber mit Castkennung und Spell-ID. Die vier Stufen sind qualitativ. Kein dokumentierter Prozentsatz und keine feste Ereignisreihenfolge. Das konkrete Ergebnis enthält Item-ID und Menge, keine gemeinsame Castkennung. |
| Eigene Quellen im Basiscommit, MIT, [Skill-Daten](PHASE512_DATA.md), [B.2](PHASE514B2_RESULTS.md), privater TXT nur lokal | 7183 mit 1/55/75/95 als Referenz. 3.x src/Economy.lua nutzt Orange 1, Grau 0, eine lineare Kurve und bei Lücken 0,75/0,25. RoutePlanner verwendet Schätzungen. Keine Übernahme als Forever-Regel. |
| [Blizzard Legacy](https://worldofwarcraft.blizzard.com/en-us/news/24307383) und [Hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-8-2026), öffentlich, Blizzard, nur Referenz | Forever. Kein im geprüften Material nachvollziehbarer vollständiger Rechenvertrag für 71427. |
| [Wowhead Forever 7183](https://www.wowhead.com/forever/spell%3D7183/elixir-of-minor-defense), proprietäre Datenbank, nur Abgleich | Identität und ältere Kommentare, keine qualifizierte Stichprobe für diesen Build. |
| [Metabot Methodik](https://metabot.gg/en/wow-forever/methodology), öffentliche Beschreibung ohne übernommene Daten | Die Classic-Regel wird als Annahme verwendet. Keine unabhängige Bestätigung für 71427. |
| [Forever Market Tools](https://aidvir.github.io/wow-forever-favor/leveling.html), nur Referenz | 71139. Die angenommene additive Wirkung von Working Overtime wird als ungeprüft beschrieben. Andere Version und unklare Modifikatoren. |
| [SkillUp Forever](https://www.curseforge.com/wow/addons/skillup-forever), [README](https://github.com/BenYtt/wow-forever-addons/blob/main/SkillUpForever/README.md), LGPLv3 laut Projekt | 1.60.1, keine bestätigte 71427-Serverformel. Einfluss von Ausrüstung ausdrücklich offen. Gemeinsame Classic-Annahmen zählen nur einmal. |
| [NIST-Methodenreferenz](https://www.itl.nist.gov/div898/handbook/prc/section2/prc241.htm), öffentlich, eigene mathematische Umsetzung | Binomialintervalle, keine Spielaussage. |

### Drei Farbkonflikte

Bei gleicher Stufe weicht die beobachtete relativeDifficulty von der Katalogprojektion ab, ohne dass die bestehende zulässige Rohreferenz den Konflikt auflöst. Die drei pro Plan gemeldeten Ausschlüsse sind eine Summe. Der alte Export enthält weder deren IDs noch Bonus, Lernbeleg und Rohfarbe pro Konflikt. Die beiden Konflikt-IDs im Yelmak-Modell sind synthetisch. Daraus lassen sich die drei realen IDs nicht rekonstruieren.

Ab C protokolliert Skill | color_conflict je Abweichung ID, Name, Beruf, Grundskill, Maximum, Modifier, Client- und Katalogfarbe, Rohwert, canSkillUp, numSkillUps, erforderlichen Skill, Gelb/Grün/Grau, Lernstatus, Nachweis, Ausschluss und separate Einschränkung. Ein Konflikt sperrt die Hochrechnung. Die aktuelle Farbe gilt nur am beobachteten Punkt. Weder Grau noch ein Lehrerangebot allein entscheidet, ob das Rezept als Zwischenprodukt herstellbar ist. Sperren für unbekannten Lernstatus, fehlende Ausbildung, Voraussetzungen, Spezialisierung, widersprüchliche Ausgabe und Materialwahl bleiben bestehen.

## Passive Erfassung

SkillAttempts registriert beim bestehenden Start einmal geschützte Ereignisse. UNIT_SPELLCAST_START des Spielers mit passender Rezept-ID öffnet einen Versuch. Im eigenen sichtbaren Beruf müssen ein erlerntes Rezept, ein eindeutiges Schema und ein konsistenter Profilstand lesbar sein. Grundskill, Modifier, Maximum, Quelle und Besitzer werden um den Snapshot herum geprüft. Keine fremden Einheitendaten oder Cast-GUIDs werden persistiert. TRADE_SKILL_CRAFT_BEGIN ist eine Zusatzmarke. Ein Beginn ohne Cast bleibt als begin_only im Journal, ohne erfundenen Abschluss.

SUCCEEDED mit derselben Kennung benötigt passende Materialabgänge und Produktzuwachs. Bei eintreffendem ITEM_CRAFTED_RESULT müssen Item und Menge übereinstimmen. Änderungen der Taschen und Skillmeldungen sind zusätzliche Indizien. STOP allein zählt nie als Erfolg. Ein gestoppter Cast lässt eine Sekunde für nachgelagerten Erfolg. Ohne Ende greift ein einzelner 60-s-Wächter. Nach Erfolg erfolgen maximal drei Stichproben nach etwa 0,05, 0,50 und 1,50 Sekunden. Die letzten zwei müssen übereinstimmen. Null Anstieg braucht zusätzlich Taschenereignis oder Ergebnis. Offene Deltas, Abbruch, Fehler, Wechsel von Build, Spieler, Quelle, Rang, Bonus oder Fenster sowie Skill am Maximum gehen nicht in die Quote ein.

Serien werden pro Cast eingegrenzt. An einer schnellen Folgegrenze kann ein schon zweimal passender positiver Stand abgeschlossen werden. Nicht trennbare Schritte werden als series_boundary bzw. overlap gezählt. Keine Division eines Seriengewinns durch die Stückzahl. Kurze Serien können dadurch zu wenig auswertbare Aktionen liefern. Ein späterer Skillwechsel jenseits der Nachprüfungen, unsichtbare Modifikatoren oder zeitgleich passende externe Bestandsänderungen sind nicht sicher ausschließbar. Bei fehlender eindeutiger Startidentität gibt es keine verwertbare Stichprobe. Profession schließen, Welt verlassen oder Logout endet ohne laufende Prüfschleife.

CraftDejaForeverAHPhaseFiveTests.skillTrials, Schema 1, enthält höchstens 512 FIFO-Schlüssel und 64 letzte Detailzeilen sowie Ergebniszähler. Referenzen erfolgen über Katalog-IDs. Histogramm je Build, Beruf, Spell, Grundskill, Cap, Farbe, Bonus und Sitzung. Gewinnhöhe null ist ein eigenes Fach. Sitzungstrennung verhindert stilles Zusammenlegen unterschiedlicher Charaktere und Bonuszustände. Beim Neustart bleibt die Historie lokal, wird nicht automatisch für den neuen Charakterkontext verwendet. Unbekannte Schemas werden nicht ersetzt. Bestehende Sitzungsrotation mit vier Sitzungen und 64 Craft-Blöcken pro Sitzung. Auslassungen werden gezählt. Kein OnUpdate, keine Telemetrie.

Der Export liest zusätzlich craft und die bestehenden Planblöcke einschließlich forecast, reserve, reserve_item und expected_spare. Die bestehende Auswahl der letzten abgeschlossenen Sitzung, Archiv und Ausgabe nach Documents/CraftDeja-Testberichte bleiben erhalten.

## Berechnung und Beschaffung

SkillChance arbeitet unabhängig von Frame und Markt. Bestätigte feste Verteilungen können deterministisch sein, Formeln verlangen Build, Herkunft und passenden Anwendungsbereich. Es ist keine Forever-Formel registriert. Hypothetische Eingaben gibt es nur in ausdrücklich markierten Offline-Modellen. Im echten Client liefert der Beobachter ausschließlich Stichproben oder unbekannt. Die vier bisherigen Strategien bleiben Ein-Punkt-Szenarien.

Für n Aktionen und k positive Zuwächse wird p=k/n angezeigt. Wilson 95 % mit z=1,959964, a=z²/n, Zentrum (p+a/2)/(1+a), Radius z·√((p·(1−p)+a/4)/n)/(1+a). Das ist ein nominelles Intervall für vergleichbare, unabhängige Versuche mit konstanter Chance. Stopp nach dem ersten Anstieg, Auswahl nach Sichtbarkeit und verdeckte Boni können diese Annahme verletzen. Kein Vertrauensversprechen. Der Rechenkern bietet eine empirische Verteilung erst ab 40 Versuchen mit beiden Ausgängen und Intervallbreite höchstens 0,25 an. Dies ist eine lokale Präzisionsschranke, keine allgemeine Mindeststichprobe. Für die Verwendung müssten zusätzlich Modifikatoren, Messfenster und Stichprobenauswahl qualifiziert werden. Auf 71427 ist diese Freigabe gesperrt. Ein Erfolg oder Misserfolg allein belegt weder Sicherheit noch Unmöglichkeit.

Ein Zustand entspricht dem Skill vor einem Versuch. Für Verteilung p(g) und Eintrittswahrscheinlichkeit v beträgt der erwartete Beitrag v/(1−p(0)). Weitergabe an den um g höheren Zustand mit Gewicht v·p(g)/(1−p(0)) für jedes positive g. Ziel und Überschreitung absorbieren. Die Summe ergibt bei Einzelschritten Σ1/p. Mindestanzahl über den kürzesten erreichbaren Weg. Ein erreichbarer Zustand ohne Fortschritt blockiert die unbedingte Prognose. Fehlende Daten, ungültige Verteilungen und numerisch zu kleine positive Fortschrittsmassen liefern offene Werte.

Die Vorwärtsrechnung propagiert nach jeder Aktion die noch nicht absorbierte Masse und ermittelt erstmals erreichte 80/90/95 %. Maximal 2.048 Versuche oder 200.000 Übergänge und vorzeitiger Stopp beim Zeitbudget. Bereits erreichte Quantile bleiben verfügbar. Je Stufe wird das vorgesehene Rezept verwendet. Die Zahl der Ausgabestücke hat keinen Einfluss auf die Versuchszahl. Ein einziger Rezepttyp kann die Gesamtquantile direkt verwenden. Bei mehreren Typen wird für Material der Fehlbetrag 1−Ziel auf alle erreichbaren Stufen verteilt. Geometrische Einzelgrenzen mit diesem Fehlbetrag liefern per Vereinigungsabschätzung eine konservative Reserve. Alternativ reicht die Gesamtversuchsgrenze für jeden Rezepttyp separat. Keine Addition einzelner 95-%-Werte zu einer vorgetäuschten gemeinsamen Deckung.

Die Ansicht wechselt Minimum, aufgerundete mittlere Rezeptmengen sowie 80/90/95 ohne neue Suche. Die ungerundeten Erwartungswerte bleiben separat. Ein Wechsel ändert keinen Kauf. Gesamtbedarf nach Item-ID, Abzug freier Taschen nach Reservierung, einmalige bestehende skillQuote mit Preisstaffeln, Händlergebinden und endlicher Tiefe. Zahlung, tatsächlich erworbene Stücke, Rest, Anfangskapital und Fehlbetrag getrennt. Erwerb, Lernen und Rang genau einmal. Erwarteter Verbrauch bei unbegrenzten linearen Händlerwerten anteilig, bei festen Einzelschritten aus der vorhandenen Kalkulation. Die Zahlungsprognose einer wiederholten Einzelrezeptur mit unbegrenzter Händlerdeckung integriert die vollständigen Einkaufskörbe über die Zielzeitverteilung. Ausgelassener Erwartungsrest in Aktionen mal Kostenobergrenze mit einem ganzen Gebinde je Stück muss unter 0,001 Kupfer liegen. Rundungsrest der Gleitkommarechnung beachten. Nichtlineare Beträge bei fehlender Deckung, unbewiesene Zwischenproduktketten oder durch Sprünge veränderte Lern- und Rangfolgen bleiben offen.

Nur die gewählte Route durchläuft die volle Verteilungsrechnung. Das Modell vergleicht zusätzlich Erwartungswerte kompatibler Endwege mit gleichem Ziel, wenn deren Verbrauch berechenbar ist. Kein Austausch der bewährten Suchrangfolge, keine stochastische Gesamtoptimierung. Cache pro Auswertung und Rezept, Stufe und Farbe. Kooperative Pausen im vorhandenen Job. Grenzen bleiben bei 1.600 Expansionen, 128 Resumes je Block, 600 Blöcken und 0,7 s aktiver Zeit. Die 1,3 ms sind ein Ziel.

## Tests und Messwerte

Windows Lua 5.1.5, os.clock in Millisekundenschritten. Einzelwerte unter 1 ms sind Serienmittel. Speicher über gcinfo in KiB für den gesamten Lua-Prozess, Differenzen vor und nach expliziter GC nur im Modell. Keine FPS- oder Serverzeitmessung mit C.

| Synthetischer Fall | Ergebnis |
|---|---|
| 10 Punkte, p=1 | Mittel 10 und alle Quantile 10 |
| 1 Punkt, p=0,5 | Mittel 2, Quantile 3 / 4 / 5 |
| 10 Punkte, p=0,5 | Mittel 20, Quantile 24 / 26 / 28, zusätzlich gegen ganzzahlige Binomialkoeffizienten |
| 1, 0,5 und 0,25 | Mittel 7 über zwei Rezepte |
| Null oder fehlend | Blockiert bzw. unbekannt, kein falscher Erwartungswert |
| 100 zu 1 gegenüber 60 zu 0,5 | 100 vor 120 Kupfer je Punkt, Gebühr 7 separat genau einmal |
| Zwei Einheiten, Fünferpack 20, Gebühr 7, p=0,5 | Minimum 27 und 3 Rest, 80 % mit 47 und 4 Rest. Mittlere Zahlung rund 32,81, anteiliger Wert 23. |
| Sprünge, Farbwechsel, Reservierung, Tiefe, kleine Stichproben | Geprüft einschließlich Überspringen, fehlender Tiefe, null und ausschließlich positiven Ausgängen |

Verify514C erzeugt mit Park-Miller 16807 und Startwert 51403 genau 500 Folgemodelle mit bis zu 16 Stufen, drei Rezepttypen und Sprüngen 0/1/2. Unabhängige Rückwärtsrekursion vom Ziel für den Mittelwert sowie für jedes verfügbare Zeitbudget. Alle 500 Mittelwerte und alle 1.500 Quantile stimmen. Im ersten Entwurf wurde bei Zielübertritt die Zustandsmasse nicht mitmultipliziert. Der Einpunktfall mit p=0,5 deckte dies auf. Nach Korrektur vollständig wiederholt.

- VerifyAttempts514C prüft Erfolg, unveränderten Skill, Mehrpunktgewinn, Mehrfachausgabe, Verzögerungen, doppelte und invertierte Ereignisse, fehlende Lieferung, Abbruch, Überlappung, Zehnerserie, Rezeptwechsel, Cap, Rang, Besitzer, Build, Bonus, Profilwechsel, Fensterende, fremde Einheiten, irrelevante Ereignisse, Neustart im Modell und beschädigte Speicher. Keine Resttimer. Das ist keine reale Serienabnahme.
- DE und EN einschließlich synthetischer Auswahl aller Reserven und echter Listenerfunktion im UI-Modell. Je 10.223 bisherige Sitzungsereignisse, 116 Starts, 113 fertig, drei kontrolliert abgebrochen, keine Fehler, keine eigene AH-Sendung. Im Rotationstest 5.309 ausgewiesene Auslassungen. PowerShell 5.1 prüft neue Versuchs- und Prognosezeilen, Altdaten, unvollständige Sitzung, Archiv und Wiederholung ohne Duplikat.
- B.2-Qualität 400/400 identisch zur vollständigen Aufzählung und 100/100 identisch zur größeren Offline-Referenz, davon 80 begrenzte Suchen. Keine Optimalitätsgarantie. Separater älterer Zwölfervergleich 11 identisch, einmal 16 Kupfer teurer. 32 kleine Wegmodelle und 16 Anbieterorakel, Erwerbs-, Skilldaten- und Rangprüfungen bestanden. 5.13-Replay für 75–85 weiter 484/34 und 904/574. Abdeckungsprüfung 2.512 Katalogeinträge, kein neuer Datenimport.
- Windows-WoWLua über tools/Test-CraftDeja.ps1 -Profile release -SkipBuild, 805 bestanden, null Fehler, null übersprungen in 331 Dateien, 293,28 s. Unveränderte Spielersuite. Queue 545, Adapter 165, Scanplan 6, Profit 14, Aufträge 15 bestanden.
- Entpacktes ZIP im Modell mit standard 38, watch bestanden, limit 44, key 39, lots 39, pair 50, budget 43, prices 41, workflow 40, prior 40, recent 43. Einschließlich Fremdverkehr, Abbruch, Teilabschluss, Vollkey, Nachlauf, Einzelauktionen und Rückbau. Überlappende Profile werden nicht addiert.

### Gleiche Eingaben unter B.2 und C

Yelmak-Modell jeweils 15 Läufe, 195 Katalogzeilen, vier Kandidatenrezepte, 610 Expansionen, 24 Endwege. Median jeweils 15 ms, Spannweite jeweils 14–16 ms. Median der Block-P50 und Block-P95 jeweils 2 ms, Spitze 3 ms. Heap-Median vor Suche 5.267 → 5.312 KiB, vor GC am Ende 12.363 → 12.409 KiB, verbleibende Differenz nach GC 333 → 334 KiB. Kein Nachweis einer Beschleunigung.

| Beruf, alle erlernt, 50–125 | Zeilen | B.2 / C ms inkl. Projektion | Spitze ms | nach GC zusätzlich KiB |
|---|---:|---:|---:|---:|
| Alchimie | 195 | 38 / 40 | 3 / 3 | 707 / 707 |
| Schmiedekunst | 512 | 37 / 36 | 2 / 2 | 1262 / 1262 |
| Lederverarbeitung | 603 | 45 / 43 | 3 / 2 | 1555 / 1556 |
| Schneiderei | 477 | 35 / 36 | 2 / 3 | 1290 / 1290 |
| Ingenieurskunst | 275 | 45 / 41 | 2 / 3 | 840 / 840 |

Alle fünf großen Modelle erreichen 125 unter der bestehenden Suchgrenze. Einzelmessungen. Rechenkern bei p=0,5 für 10/100/375 Stufen im Mittel 0,008/0,2/0,333 ms für den Erwartungswert und 0,222/7,1/25,67 ms einschließlich Verteilung. 375 Stufen erreichen die Übergangsgrenze, Quantile offen. Diese Messung läuft synchron im Prüfprogramm. Der Planer verteilt Arbeit auf Blöcke und ruft sie bei unbekannter Chance nicht ab.

10.000 simulierte Leerlaufschritte ohne Arbeit im Addon. 100 irrelevante Taschenereignisse im Schnitt 0,011 ms. Versuch 0,052 ms, Serie aus zehn 0,47 ms ohne simulierte Wartezeiten. Gesamt-Heap vor Einzelserie 5.053 KiB, vor GC 11.689, nach GC 5.205. Nach weiteren 1.000 Aktionen 5.206, nach Rotation mit 600 verschiedenen Bonusständen 5.314 KiB. Die rund 261 KiB Differenz enthalten auch Testumgebung und Journal, keine isolierte Messung der Dateigröße.

## Offene Nachweise und ein gemeinsamer Test

C-01 · Nach gesonderter Installations- und Live-Freigabe Alchimie 75/150 öffnen, `/cdj-ahphasefive` → Beruf skillen → Ziel 85 → Verbrauch günstig. Nur lesen. Modellwahl von Minimum bis 95 % durchgehen. Ohne Beleg müssen Reserve und Erwartungswert offen bleiben. Reiter und Unterseite bei Yelmak sowie Kor'geld vor, während und nach dem Öffnen prüfen. Bei unveränderten Eingaben 7183 zehnmal als Szenario, beim Händler 40 Kupfer und vier Rest. Kein AH, Lernen, Kaufen oder Herstellen. WoW regulär beenden, bestehenden TXT-Exporter nutzen, nach color_conflict, forecast, Abbrüchen und null eigenen Sendungen sehen. Die drei alten Konfliktidentitäten bleiben offen, sofern sie nicht wieder auftreten.

C-02 · Einzelaktionen und Serien, Cast-ID-Gleichheit mit dem Rezept, tatsächliche Verzögerungen, unbemerkte Boni und Informationsgehalt von numSkillUps bleiben live ungeprüft. Eigene Freigabe erforderlich. Keine Herstellversuche im obigen Test. C-03 · Ohne qualifizierte Forever-Regel oder belastbare Schicht vergleichbarer Beobachtungen keine reale Chance oder Reserve. Phase 5.14D soll die Auswahl ganzer stochastischer Wege erst bei tragfähigen Eingangsdaten erweitern.
