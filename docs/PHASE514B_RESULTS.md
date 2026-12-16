# Phase 5.14B · Erwerb, Ausbildung und Kaufgrenzen

Lokaler isolierter Teststand vom 16.12.2026 für Forever 1.60.1 / 71427 / 16001. Build `05875c67b2da2fd2ce5e5986e139521732bab520` auf `602bf09dfee92f9c780961e8b85dce0d74fd3002`. development unverändert `9bfc9c065871e1b4e552eb19753d5e51c8198175`, acht technische und 13 eigene Entwicklungslinien-Commits vor Beginn. Kein Einspielen der divergierenden Spielerlinie. Auftrag A und aktuelle Vorgaben aus development, Detailnachweise 5.12, 5.13 und 5.14A aus dem technischen Zweig.

## Bedienung und fachliche Grenzen

Der bisherige Einstieg über **Beruf skillen** bleibt. Bei geöffnetem Lehrer oder Händler kann der Spieler Preise und sichtbare Voraussetzungen passiv erfassen. Unter **Vergleich** stehen gelernter Weg, zusätzlicher Erwerb, Quellen, Kosten und gegebenenfalls offene Punkte. Nur ein angeforderter Weg wird nach Änderungen in der geöffneten Ansicht gebündelt neu bewertet. Eine Eingabe startet keinen Scan. Die Ersteinrichtung ist eingefroren.

Ein ausdrücklich verfügbares Angebot des gerade besuchten Lehrers ist bei eindeutigem verlinktem Zauber und passender Berufs- und Charakterzuordnung verwertbar. Die Verfügbarkeit gilt für den aktuellen Charakter zum Zeitpunkt des Besuchs. Sie gibt keine allgemein gültige Stufen- oder Rufregel her. Unbekannte oder nicht eindeutig verlinkte Leistungen bleiben Hinweise. Ein ausgeblendetes Angebot sagt nichts über den Lernstatus aus. Die reale Verteilung der Links und Rückgabewerte im neuen Beobachter ist offen.

Der Händlerpfad erfasst zuordenbare Vorlagen, Preise, Menge pro Gebinde, Bestand und Zusatzkosten. Er prüft unbegrenzt (−1), positiv limitiert, ausverkauft (0) und unbekannt getrennt. Nur eindeutig kaufbare Einzelvorlagen ohne Zusatzkosten kommen in Betracht. Ein bloßer Händlerbesuch belegt keine Lerngebühr. Bei alten API-Rückgaben ohne nachgewiesene Kaufberechtigung bleibt es beim Hinweis.

Taschenmenge, Reservierung, Bindecode am passenden Itemlink und vorhandene, zulässige Detailpreisstaffeln werden je relevanter Vorlagen-ID betrachtet. Die Tasche allein belegt weder Nutzbarkeit noch wirtschaftlichen Wert. Ein Link allein belegt keine Handelbarkeit. Ungeklärte Einzelauktionen und Varianten bleiben gesperrt. Kein zusätzlicher AH-Transport. Ein vollständiger separater Vorlagenbeleg muss Lerngebühr, Nutzung, Bindung und Zugänglichkeit positiv nachweisen. Diesen Beleg liefert der aktuelle Clientadapter noch nicht automatisch. Die wirtschaftliche Verwendung von eigenen, Händler- und AH-Vorlagen ist daher mit kontrollierten Eingaben getestet, im Spiel derzeit nur als Hinweis bzw. Preisbedarf verfügbar. Drop und Quest sind ohne gesonderten Nachweis ebenfalls keine günstigen Einkaufswege.

## Abdeckung vor der Erweiterung

[CSV mit Anzahl und Prozent je Beruf](evidence/forever-phase5-14b-coverage.csv). Nenner ist jeweils die Anzahl der Katalogzeilen des Berufs, insgesamt 2.512. VerifyCoverage514B lädt die vorhandenen statischen Quellen offline. Spalten zählen Rezeptzeilen mit mindestens einem entsprechenden Merkmal. Mehrfachnennungen sind möglich. Eine eindeutige Katalog-ID belegt keinen separaten Lernzauber für das Benutzen einer Vorlage.

- 2.510 eindeutige Rezept-IDs auf Zeilenebene. Zwei mehrdeutige Zeilen werden nicht als sichere Erwerbszuordnung verwendet.
- 2.093 Quellenhinweise, 419 ohne solchen Hinweis. 496 Zeilen mit Lehrer-ID, 836 mit Händler-ID, 1.250 mit mindestens einem Kartenstandort, 1.855 mit Vorlagen-ID. Diese Hinweise schließen Referenzdaten mit ein. Keine Bestandszusage.
- 410 historische Gebührenzuordnungen, darunter 243 mit unterschiedlichen Kostenwerten. Die Werte können von Zeitpunkt oder Rabatt abhängen. Keine Aktualität unterstellen. Kein build- und charakterbezogener aktueller Erwerbspreis aus diesem Bestand.
- Vier ausdrücklich codierte Spezialisierungskorrekturen. Keine eigenständig bestätigte Rangschwelle, positive Charakterstufe, Rufgrenze, Bindung/Handelbarkeit oder aktuelle Kauf- bzw. Lerngebühr auf Rezeptzeilenebene in diesem Abgleich. Null bedeutet hier fehlenden Beleg. Erforderlicher Berufsskill ist keine Rang-ID. Die separat belegten Rang- und Standortreferenzen zählen nicht als Rezeptvoraussetzungen.
- Statische Quellen sind Catalog, FactionAccess, ForeverRecipeSources, RecipeSourceCorrections, TrainerRecipeMembers, TrainerLocations, ForeverTrainers, VendorLocations und ergänzend OneForAllSources. Die Mitgliedschaftslisten sind gekürzt, teils aus älteren Spielständen, und keine unabhängigen Mehrheitsbelege. OneForAll bleibt reine Offline-Referenz. Im Paket zusätzlich nur die numerische Rangzuordnung aus der bis Build 71139 erfassten Trainerdatei mit Quellenhinweis und die 49 expliziten Fraktionsbeschränkungen. Keine alte Preistabelle im Addon. Die lokalen Datenkorrekturen bleiben erhalten.

## Architektur und Sicherheit

SkillAccess liefert Eingaben an den existierenden SkillPaths-Vertrag. Keine neue Queue. Der Beobachter prüft Funktionsverfügbarkeit und fängt Getterfehler ab. TRAINER_SHOW/UPDATE/SERVICE_INFO_NAME_UPDATE und MERCHANT_SHOW/UPDATE werden je 80 ms zusammengefasst. Schließen und Weltwechsel entwerten die aktive Beobachtung. Die Sitzungsrevision, Besitzer, NPC, Build, Stufe, Fraktion und Alter begrenzen aktuelle Angebote. Die letzten sichtbaren Besuche je Typ bleiben in den separaten Test-SavedVariables nur als historische Hinweise. Ein gespeicherter Besuch ersetzt keine aktuelle Verfügbarkeit. Statische Karten- und Zauberzuordnungen haben keine Preisfrist.

GetTrainerServiceInfo kann Name/Status/Icon oder Name/Rang/Status liefern. Nur bekannte Statuswerte in plausibler Tupelform werden akzeptiert. Gebühr ausschließlich aus GetTrainerServiceCost, Identität über Spell- oder Enchant-Link. Keine Namensheuristik, Filteränderung, Auswahl, Kauf- oder Lernaktion. Sichtbare Skillanforderung, NPC, Zone, Status und Kosten stehen in den Skill-Zeilen. Die UI verwirft veraltete Jobs. Nach Änderungen läuft bei aktiver Ansicht eine einmalige Neuberechnung nach 240 ms mit Generationsprüfung. Keine automatische Preisprüfung, kein Rechnen im Leerlauf.

Ränge sind von Rezeptkosten getrennte Ereignisse. Eine bestätigte Kette kann vor Erreichen der jeweiligen Grenze beginnen. Kosten kumulativ genau einmal pro erreichtem Trainingsschritt. Schon vorhandene Ränge kosten nichts. Nur bei einem Ziel über dem aktuellen Maximum wird ein zusätzlicher Rang eingeplant. Ein unmittelbar sichtbarer Lehrer-Rang setzt zusätzlich passende NPC-, Rang-, Standort- und Fraktionszuordnung voraus. Folgeausbildungen, Bücher und Quests benötigen separate vollständige Belege. Ketten sind im Modell geprüft. Ohne Beleg endet der Weg am letzten bestätigten Cap. 75/150 und 75/75 sind verschieden. 450 und 500 Kupfer für 3101 bleiben historische Beispiele. Keine pauschale Gebühr.

A vergleicht den Weg ohne Rezept mit dem Weg über das ausgewählte Angebot bei variablem Preis null. B vergleicht gegen den günstigsten vollständigen Weg ohne dieses Angebot, auch mit demselben Rezept aus anderer Quelle. C zieht die übrigen Auszahlungen vom Geldbestand ab. Angezeigt werden die größte finanzierbare Grenze über beliebige passende Wege und die Grenze auf dem wirtschaftlich verglichenen Weg. Kein Vermischen zu einer Kaufempfehlung. Beträge in Fünftelkupfern, strikte Grenze ceil(Differenz/5) − 1. Anfangskapital ohne Erlöse. Die wirtschaftliche Grenze beruht im Zukaufmodus auf Zahlungen, sonst auf Verbrauch. Bei Suchkürzungen nur Schätzung.

## Prüfnachweis

- Zehn Schritte zu 100 gegen zehn zu 60 plus 250 oder 300. Vollwege 1.000, 850 und 900 Kupfer. Gleichstand A 400 und B 300, strikt 399 bzw. 299, C bei 850 Geld 250. 299, 300, 301 und 399, abweichende Lerngebühren, kostenlose Quelle, eigene Vorlage, gesperrte Alternativen, anderer Rezeptweg und unvollständige Angebote bestanden.
- Verify514 mit 32 deterministischen Fällen über je 81 Wege in zwei Modi. Zusätzlich Verify514B mit 16 unabhängigen vollständigen Aufzählungen à 81 Folgen und 32 geprüften Anbietergrenzen, identische Optima und Grenzen. Passive API-Modelle einschließlich unbekannter Identität, gefilterter Liste, aktueller und fehlender Gebühr, Nullgebühr, Händlerbestand, Zusatzkosten, Neustart und Mehrfachereignissen. 75/75, 75/150, zwei Ränge, Teilziel und fehlende Stufe. Die Prüfung verwendet synthetische Eingaben, keine Preisvorgaben im Paket.
- Große Anbietermodelle mit sieben bis zehn Rezepten und ein bis drei Anbietern je Freischaltung, zehn Punkte, ansteigende Preise. 12/12 Ziele vollständig, auch bei umgekehrter Eingabereihenfolge. Vergleich gegen nur offline auf Breite 24 und 6.400 Expansionen erweiterten Solver. Identisch 11/12 (91,7 %), mittlere absolute Differenz 1,33 Kupfer, maximal 16 (476 gegen 460). Zuvor 10/12, 4,25 und 48. Die breitere Suche ändert sich mit der Heuristik und ist kein Optimalitätsbeweis. Regulär 385 bis 1.336 Expansionen, Referenz 1.400 bis 5.256. Kostenintensive erste Schritte bleiben grundsätzlich zulässig. Im begrenzten Suchfenster werden bis zu drei unterschiedliche Folgerezepte nach erwarteten Fortsetzungskosten berücksichtigt. Nur der Kontostand bewertet Endwege.
- Der lokale 5.13-Replay für Alchimie 75 bis 85 reproduziert 7183 mit 484/34 Kupfer in Verbrauch, Geld und wenigen Aktionen sowie 2331 mit 904/574 in sicheren Farben. Historische Eingaben, keine neue Live-Beobachtung.
- Windows-Spieler über Test-CraftDeja.ps1 -Profile release -SkipBuild, 805 bestanden, null Fehler und übersprungen, 331 Dateien, 268,14 s auf unveränderter Spielerbasis. Queue 545, Adapter 165, Scanplan 6, Profit 14, Aufträge 15 bestanden. VerifySkillData, VerifySkillPlan, Verify514, Verify514B, View und Guide bestanden. Verify.lua recent 43 Fälle. Überlappende Aufrufe separat Standard 38, workflow 40, prior 40, prices 41, budget 43, pair 50, lots 39, limit 44, key 39, Watch erfolgreich. 128 Zeilen vollständig, 129 kontrolliert partial im stabilen Fall. 29, 0,50 s, Ready/Bids, Fremdverkehr, Nachlauf, Herkunft und Rückbau unverändert.
- TXT-Export über Windows PowerShell 5.1 mit älterer Modellprobe und Skill-Probe für Erfolg, Abbruch, Fehler, Schwellen und identischen Wiederholungsexport. Bestehendes Format bleibt. Keine privaten Berichte im Git.

## Zeit und Speicher

Je fünf abwechselnde Läufe pro Stand mit gleicher Lua-5.1-Prüfung, alle Katalogrezepte im Modell gelernt, 50 bis 125 bei Cap 150, keine Vorräte und je 5.000 Stück zu 1 + ID modulo 50. Median je Spalte, Werte jeweils A → B. Heapdelta in KiB relativ zum Zustand vor der Katalogprojektion, kein Spitzenwert.

| Beruf | ms gesamt | Blöcke | Heap vor GC | nach GC | Zusatzprobe ohne GC |
|---|---:|---:|---:|---:|---:|
| 171 | 47 → 39 | 24 → 20 | 4975 → 3344 | 625 → 627 | 18906 → 17982 |
| 164 | 44 → 35 | 23 → 18 | 2834 → 10235 | 1095 → 1101 | 17332 → 16497 |
| 165 | 51 → 43 | 26 → 23 | 5766 → 4403 | 1340 → 1346 | 20347 → 19319 |
| 197 | 43 → 36 | 22 → 19 | 2416 → 9778 | 1041 → 1047 | 16895 → 16169 |
| 202 | 56 → 43 | 28 → 22 | 6506 → 5059 | 631 → 633 | 20850 → 19836 |

25/25 Zielerreichungen je Stand. Je 1.600 Expansionen und 74 Breitenkürzungen, kein Zeitabbruch. P50 je Lauf 2 ms, P95 je Stand 24-mal 2 ms und einmal 3 ms, Spitze 3 ms. os.clock löst hier auf 1 ms auf. 1,3 ms bleibt ein weiches Ziel, 128 Resumes, 600 Blöcke und 0,7 s aktive Jobzeit bleiben bestehen. Keine FPS-Aussage. Die Modelle messen keine realen NPC-Getter. Der erhöhte Zwischenstand in 164 und 197 hängt vom GC-Zeitpunkt ab. Bei einem separaten Offline-Durchgang mit pausierter GC war die Heapzunahme in allen fünf Fällen kleiner. Nach GC bleiben 2–6 KiB mehr pro Ergebnis. Der zusätzliche statische Modulindex liegt vor dem jeweiligen Messbeginn. Keine manuelle GC im Spiel.

Vier identisch sortierte Materialschlüssel-Listen wurden durch einen sortierten Durchgang über dieselbe ID-Menge ersetzt. Das Endarchiv für Schwellen hält nur die erforderlichen Salden und Quellen. Die getrennten beschreibbaren Pfadkonten bleiben erhalten. Keine versteckte Vervielfachung der Suchbudgets.

## Paket und Reproduktion

[Manifest](evidence/forever-phase5-14b.json) · 36 Eingaben und 24 ZIP-Dateien. Zwei identische lokale Bauten. SHA256 `5C93BE4813C4B4C85E84C2875129AFB6E337F94949B294CE3D90703D1F8A0762`. Die unabhängige zusätzliche Aufzählung am Ende von Verify514B stammt aus dem Übergabecommit. Keine Laufzeitänderung dadurch.

```powershell
$d = 'tools/forever-ah-phase2'
$p = 'reports/tests/514b-recheck'
& "$d/Build-Phase2.ps1" -Phase5 -Commit 05875c67b2da2fd2ce5e5986e139521732bab520 -OutputDirectory $p
$m = Get-Content "$p/PACKAGE.json" -Raw | ConvertFrom-Json
Expand-Archive "$p/$($m.package)" "$p/exact"
& lua51 "$d/VerifyCoverage514B.lua"
foreach ($t in 'VerifySkillData','VerifySkillPlan','Verify514','Verify514B') { & lua51 "$d/$t.lua" "$p/exact/CraftDejaForeverAHPhaseFive" }
```

## Ein gemeinsamer späterer Live-Test

Nach separater Freigabe mit Alchimie 75 das eigene Berufsfenster öffnen. Über `/cdj-ahphasefive` → **Beruf skillen** Ziel 85 wählen und berechnen. Dann manuell den eigenen Alchimielehrer und einen Händler mit Rezeptvorlagen öffnen. Jeweils die Liste vollständig erscheinen lassen und bei offenem Fenster den **Vergleich** prüfen. Nach dem Schließen darf die frühere Verfügbarkeit keinen sicheren Erwerb mehr begründen. Nichts auswählen, kaufen, lernen oder herstellen. Kein AH nötig. Nach normalem Spielende über den bestehenden Exporter einmal TXT erzeugen und Skill-Zeilen für Besuch, Angebote, Rang, offene Voraussetzungen, Grenzen und null eigene Sendungen prüfen. Bei fehlenden Links ist die offene Zuordnung ein verwertbares Ergebnis.
