# 5.14A · Bereinigter Prüfnachweis

16.12.2026 · technischer Ausgangspunkt `465fcd16b63b6147d39aff851b6d3359c5fbd256`, Prüfcommit `2df1a2c2941762fde21b2f311e1da29d9792cfa9`, kein Release. [Paket und Input-Blobs](forever-phase5-14a.json). Private Berichte und Spielstände bleiben außerhalb der versionierten Nachweise.

## Fachliche Ergebnisse

- VerifySkillData, VerifySkillPlan und Verify514 unter Windows Lua 5.1.5 bestanden. 2.512 Katalogeinträge, davon 1.847 in der bisherigen Datenprüfung als core klassifiziert. Das ist keine Aussage zur tatsächlichen Erwerbbarkeit.
- Modell mit zehn Schritten zu 100 gegen zehn zu 60 und einmal 250 Kupfer. 1.000 gegen 850, 150 gespart, Gleichstand 400, strikt günstiger bis 399. 401 verliert, 849 lässt einen Kupfer offen, 850 reicht. Bei 220 Kauf und 30 Lerngebühr sinkt die strikte Kaufgrenze auf 369. Mit einem Gebinde von 17 für 5 und einem Alternativpreis von 1 entspricht die Differenz 12 Fünfteln und die strikte Grenze 2 Kupfer.
- Eigene Vorlage und Reserve, belegter kostenloser Lehrer, konkurrierende Quellen, gesperrte bzw. unklare Angebote, abweichender Vollkey, ausgeschöpfte Staffel, fehlender Gegenweg, zwei nur zusammen lohnende Freischaltungen, unterbrochene Nutzung, graue Nebenwege und Reste bestanden. Die Variante mit 20 + 20 Freischaltung und 10 Material kostet 50 statt 100. Eine der beiden Freischaltungen erfolgt für ein Zwischenprodukt. Zwei hypothetische Einzelgrenzen von 69 dürfen nicht gemeinsam ausgeschöpft werden.
- 32 Fälle mit festem Seed 514, je 81 vollständige Folgen unabhängig durchgezählt, je für Wert und Zahlung mit Eigenbestand. Alle Optima stimmen. Umgekehrte Eingabereihenfolge ergibt dieselbe Wegkennung. Weiterer Vergleich über acht Wege mit Staffelgrenzen. Test mit 30 Kandidaten weist Kürzung aus.
- Vier historische 5.13-Projektionen, Alchimie 75/150 bis 85 aus derselben lokalen Originaldatei. Nur die beiden in den Skill-Zeilen dokumentierten Rezepte nachgerechnet. Passende Zeitstände, Vollkeys, Kosten, Bestände und Staffelzeilen geprüft. Verbrauch / Zahlung in Kupfer für 7183 zehnmal 484 / 34 bei Verbrauch, Geld und wenigen Aktionen. Für 2331 zehnmal 904 / 574 bei Farben. Keine Rekonstruktion des gesamten damaligen UI- oder Lernzustands. Kein neuer Spieltest.
- Guide und View im Clientmodell samt gespeicherter Präferenz, DE/EN, Material, Vergleich, Preisbedarf, 40 Taschenereignissen, Leerlauf, Scan aktiv, veraltetem Job und Abbruch bestanden. Das ursprüngliche Modell wurde bei der neuen Einrichtungsfrage angehalten. Der Test setzt eine vorhandene Präferenz und benutzt die normale Bedienung. Die Einstiegsfrage selbst bleibt eingefroren.
- Verify.lua auf dem extrahierten ZIP. Hauptlauf recent 43 Fälle. Überlappende Aufrufe ohne Summierung, Standard 38, workflow 40, prior 40, prices 41, budget 43, pair 50, lots 39, limit 44, key 39. Watch einschließlich Migration auf Kopie, UI und bestehender gezielter Preisaktion erfolgreich. Transport ausschließlich modelliert.
- Unabhängige Grundprüfer für Queue 545, Forever-Adapter 165, Scanplan 6, Profit 14, Aufträge 15 bestanden. Windows-Spielertests über Test-CraftDeja.ps1 mit release und SkipBuild auf unveränderter Spielerbasis, 805 bestanden, 0 Fehler, 0 übersprungen in 331 Dateien, 302,10 Sekunden. Spielerquellen unverändert.
- Windows PowerShell 5.1.26100.9711, bestehender Exporter mit Modelljournal und älterer persönlicher Modellprobe. Neue Grenz-, Abbruch- und Fehlerzeilen erhalten, identisches erneutes Exportieren ohne zweite gleiche Datei. Keine privaten Rohdaten eingecheckt.

## Zeit und Speicher

Je fünf abwechselnde Läufe pro Stand und Beruf mit gleichem VerifySkillPlan, Skill 50 bis 125, Cap 150, alle Katalogrezepte im Modell gelernt, null Bestand und 5.000 Stück je ID zu 1 + (ID modulo 50) Kupfer. Alle fünf Berufe erreichten in allen Läufen 125. Die große Suche wurde jeweils begrenzt. Gleicher Zielskill garantiert keinen identischen Rezeptweg oder dessen Optimalität.

| Beruf | Einträge | ms vorher → neu | aktive ms neu | Blöcke neu | Max. Block ms vorher → neu | Heapdelta KiB vorher → neu | Nach GC KiB vorher → neu |
|---|---:|---:|---:|---:|---:|---:|---:|
| 171 | 195 | 65 → 50 | 50 | 25 | 3 → 3 | 7939 → 4971 | 553 → 625 |
| 164 | 512 | 67 → 45 | 44 | 24 | 3 → 3 | 6264 → 2843 | 1172 → 1095 |
| 165 | 603 | 54 → 54 | 53 | 28 | 3 → 3 | 6431 → 5766 | 1244 → 1340 |
| 197 | 477 | 63 → 48 | 47 | 26 | 3 → 2 | 6282 → 2417 | 1004 → 1041 |
| 202 | 275 | 58 → 57 | 57 | 29 | 3 → 2 | 6961 → 6712 | 770 → 631 |

Mediane mit Ausnahme des Maximums. Gesamtzeit inklusive Katalogprojektion, ohne tatsächliche Spiel-API, UI-Zeichenzeit oder Wartezeit zwischen Frames. Aktive Zeit aus dem Solver. Heapdelta ist die Differenz unmittelbar vor Projektion und nach dem Job, kein Allokationsmaximum. Nach GC bleiben Ergebnis und Katalogseite erreichbar. Teilweise mehr gebundener Speicher für Konten und Vergleichsergebnisse. Lua-Gesamtheap nach dem Job im Median je Beruf 7.489 bis 11.783 KiB. 25 von 25 neuen Modellläufen mit 1.600 Expansionen, 74 Breitenkürzungen und je 148 oder 149 Quotenmeldungen einschließlich verschachtelter Grenzen. Kein Tiefenabbruch, kein Zeitabbruch. P95 je Lauf 24-mal 2 ms und einmal 3 ms, bei 1-ms-Uhrauflösung. Die 1,3 ms sind ein weiches Ziel. Eine zusätzliche instrumentierte Messung beider Stände ergab für die synchrone Katalogseite 0–2 ms vorher, 0–1 ms neu und Block-p95 jeweils 2–3 ms. Zwischen den Zeittests liegen kooperative Arbeit, Uhrgranularität und mögliche GC. Keine Aussage über echte FPS oder eine harte Echtzeitgrenze.

## Reproduktion

Vom Repository-Stamm mit PowerShell, lokalem Lua 5.1 und einem neuen Ausgabeordner. Der letzte Parameter von VerifySkillPlan ist optional und nur mit der privaten 5.13-Referenz sinnvoll.

```powershell
$d = 'tools/forever-ah-phase2'
$out = 'reports/tests/514a-recheck'
& "$d/Build-Phase2.ps1" -Phase5 -Commit 2df1a2c2941762fde21b2f311e1da29d9792cfa9 -OutputDirectory $out
$m = Get-Content "$out/PACKAGE.json" -Raw | ConvertFrom-Json
Expand-Archive "$out/$($m.package)" "$out/exact"
$pkg = "$out/exact/CraftDejaForeverAHPhaseFive"
foreach ($t in 'VerifySkillData','VerifySkillPlan','Verify514') { & lua51 "$d/$t.lua" $pkg }
& lua51 "$d/Verify.lua" $pkg phase5 "$out/base.lua"
& lua51 "$d/Verify.lua" $pkg phase5 "$out/ui.lua" none watch
foreach ($t in 'native_ah_queue','forever_ah_adapter','native_ah_scan_plan','offline_ah_profit','offline_ah_orders') { & lua51 "tools/verify_$t.lua" }
& ./tools/Test-CraftDeja.ps1 -Profile release -SkipBuild
```

Der optionale Watch-Migrationsfall benötigt zusätzlich eine private Testkopie. Weitere historische Modi benötigen lokale Originale. Modellquellen und Vergleiche sind im Prüfcommit enthalten. ZIP-SHA256 `80846FA1C8DD4AF4C2D2BF6BDECDAD7CF1BF2B9F7514239ED05F631931E663F3`.
