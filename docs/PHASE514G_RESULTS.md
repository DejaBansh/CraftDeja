# Phase 5.14G · Lokale Prüfentscheidung

17.12.2026 · CraftDejaForeverAHPhaseFive · 1.0.0-phase5.14G · Interface 16001

**Für eine gesondert freizugebende passive Testinstallation geeignet.** Die drei ungeklärten Farbabweichungen bleiben gesperrt. Keine nachgewiesene Verschlechterung der geprüften Wege oder zusätzliche Kommunikation. Keine Freigabe für eine aktive Handlung. Kein Nachweis für eine bestimmte reale Skillchance, einen Gewinn oder globale Optimalität.

[Methodik und Quellen](PHASE514G_METHOD.md) · [Testmatrix](PHASE514G_MATRIX.tsv) · [Paketmanifest](evidence/forever-phase5-14g.json)

## Referenz und Übergabe

- F-Live-Text privat, SHA256 f99980c31ccf105ea0de3a69b83aee9ff545c8cb34f5e2fa68c4f593d085fea7. 595 s, 21 Starts und Abschlüsse, keine Abbrüche, Fehler oder AH-Sendungen. 90 Blöcke, 1323 Expansionen, 111617 µs aktiv. 16 erhaltene Pläne mit 65 Blöcken, fünf verdrängt, 334 Detailzeilen ausgelassen. 20 kompakte Einträge repräsentieren 21 Läufe. 2,0598 ms nur Maximum der erhaltenen Details. Keine G-Livemessung.
- Lokal auf codex/craftdeja-4x-phase514-start. Umsetzung a7a695b, Vergleich 2b9bab7, Korrekturen c9ff1fb und Build **27ba7f6fb71fd525588ec6d07e824526def0daf8**. Lokales HANDOVER.txt enthält auch die ID des nachfolgenden Nachweiscommits. Kein Push oder Installation.
- ZIP **010033E0C031418EA739FE7BA85BDF31901BFA24507FA1121F4B836F2FBA1095**. PACKAGE.json **EFEED3B88095BD4B93E750D7A7BC478561296CFF04909680DF1452CE30CB0CF7**.
- Nachbau zweimal in getrennte leere Ziele mittels `tools/forever-ah-phase2/Build-Phase2.ps1 -Phase5 -Commit 27ba7f6fb71fd525588ec6d07e824526def0daf8 -OutputDirectory <Ziel>`. ZIP und Manifest bytegleich. 41 Git-Eingaben, 29 erlaubte Dateien, 26 Lua-Dateien über loadfile in TOC-Reihenfolge geprüft. Gleiche Modulfolge und drei Speicherbereiche wie F. Keine Entwicklungsruntime. Privater Ordner `reports/tests/forever-phase5-14g/final/` mit Diff ab F-Übergabe, Prüfprotokollen, Messungen und Prüfsummen.

## Befunde und praktische Wirkung

|ID|Ursache → Änderung|Nachweis und Rest|
|---|---|---|
|F-UI-01|Pauschale Namenskürzung → verfügbare Breite und vollständiger Text bei Überlauf per Tooltip, sofern unterstützt.|G-replay, layout, long. Normalnamen passen im Modell, extreme Namen live prüfen.|
|F-UI-02|Pfeil und wiederholter Startwert → einfache Stufenangabe, kompatibler Trenner.|Layout DE/EN. Clientfont offen.|
|F-UI-03|Berechnung an Skillseite gebunden → schon in Übersicht anfordern, Plan übergeben, Scanvorrang erhalten.|G-transfer und Replay. Erfassung beim ersten echten Öffnen prüfen.|
|F-UI-04|Modusbezeichnung allein erklärte Wahl nicht → Kriterium, Ausschlag, Gleichstand oder Datenlücke.|rulesF und fünf Modi im Replay. Kein Beweis der globalen Bestlösung.|
|F-UI-05|Zeilenumbruch trennte Bestände und Kosten → gemeinsame Materialpaare, Seitenposition korrigiert, unbekannte Ausgaben kenntlich.|Layout und Wechsel. Tatsächliche Schrift offen.|
|F-UI-06|Interner Detailstatus vermischte Preis und Bedarf → Preisrolle, aktueller Status und Grund der Sperre.|Replay und standard. Keine manuelle Detailabfrage im Auftrag.|
|F-UI-07|Wertanzeige hing am aktiven Zugang → bedingten NPC-Wert, Absatz, Altbestand und Bilanz getrennt.|E1 und sales. AH-Erlös offen.|
|F-UI-08|Sofortschritt verdeckte Gebindeoption → 6 sofort plus 5 für 20 K, 4 übrig, ggf. Kapitalbedarf.|G-replay, advisor-zero. Nur beim aktuellen Angebot.|
|F-UI-09|skillVisits verlor Kontext, Historie blockierte lediglich den Ersatzwert → begrenzte kontextgebundene Hinweise.|G-context inkl. 17 Lehrerzeilen. Keine rückwirkende Freigabe alter Preise.|
|F-TECH-01|Unbestätigte Schwellen widersprechen ungelernten Vorschauen. Rohwerttreffer hätte einen ganzen Bereich ersetzen können → Konflikt isoliert, Rohdaten erhalten.|COLORS.tsv, Grenzwerte und Bonus. Keine eindeutige Primärursache in Forever belegt.|
|F-TECH-02|Wiederöffnung verlangte im F-Modell auch bei unverändertem Zustand eine neue Berechnung → gültigen Stand oder laufenden Auftrag übernehmen.|F/G-Replay. Der F-Text allein beweist keine identische unsichtbare Eingabe.|
|F-TECH-03|Maxima nur in verdrängbaren Details → Sitzungssumme, Maximum und Schwellen vor Rotation.|G-peak. Altes Sitzungsmaximum bleibt unbekannt.|
|F-TECH-04|Einzelspitzen unklarer Herkunft → vergleichbare Einzelblockprotokolle und Kontext des höchsten Blocks.|Measure und Focus. Keine Entwarnung für Client-Frames.|

## Tests am entpackten G-Paket

F-Einstieg 1 und 2 mit 83 s Abstand entsprechen G 1. Die F-Liveversionen 2/5 sind im synthetischen F-Fenster 4/7, in G 4/4. Versionszähler hängen am Testaufbau. Von den restlichen 19 Zuständen entfallen zehn auf Moduswechsel inklusive abschließendem value, sechs auf Modellwechsel, zwei auf Händlerzugang und einer auf manuelle Berechnung. F-Läufe 3–11 entsprechen G 2–10, 12–17 entsprechen G 11–16, 18–21 entsprechen G 17–20. F 30/31/32 (Händler auf/manuell/zu) entsprechen G-Modellversionen 29/30/31, Ende 34 entspricht 33. Sechs sofort, eine Phiole fehlt. Zahlung in beiden Händlerständen 20, sonst offen. 7183 statt markiertem Manatrank. Veraltete AH-Daten und 0/1 Beobachtungen liefern keine Prognose. Keine ausstehenden Timer oder AH-Sendungen am Ende des Replays.

- Tests mit den tatsächlichen Modulen, synthetischen API- und Spielzuständen. F-A und B1–B17, A–W über die vorhandenen Teiltreiber, Anbieter, Serien, Budget, Abbruch, Soll/Ist, DE/EN. 500 Chancenfälle mit je drei Quantilen, 1000 Herstellungsfolgen, 2000 stochastische Modelle, 600 Verkaufsfälle. Drei Prozesse 0 → 950 → 950 K. Bei 50 % Mittel 14, Quantile 17/19/21, bei 75 % Mittel 9⅓ und 11/12/13. Aus ohne Prognose, keine echte Reserve. 38 native Kandidatenfälle. Kein Summieren überlappender Treiber.
- 500 Pfadfälle, früherer großer Vergleich 12/12 erreichbar, 11/12 identisch, bis 16 K Differenz. 1000 Geld- und 1000 Taschenereignisse ohne Neuberechnung bei identischem Endzustand, genau ein Folgeplan beim simulierten Kauf. Wechsel während der Rechnung, Abbruch, späte Daten, Leerlauf. Bei Korrektur der Übergabe den eigenständigen AH-Bereitschaftstimer erhalten.
- Rotation bei 9/21/341 Abschlüssen mit 108/252/4092 gemessenen Blöcken, 2/2/48 kompakt, 0/5/325 verdrängte Pläne. Simuliert 30, 8, 16, 8,001, 30 ms, anschließend 1 ms. Immer erstes Maximum 30 ms, vier über 8 und drei ab 16. Export unter Windows PowerShell 5.1 mit separaten Testdaten, neueste Sitzung, Archiv, Wiederholung, Altbestand und fehlende Eingabe. Altes Maximum explizit unbekannt.
- 640×480, 1024×768 und 1920×1080. Arial 12 px als Breitenannäherung über je 543 Textflächen pro Sprache und Variante. Keine Warnung im regulären Satz, je 30 zu lange Einzelzeilen im künstlichen Extremfall. Umbruch, Trunkierung und Tooltip mit echter Schrift ausstehend.
- Quelltests separat. Queue 545, Adapter 165, Scanplan 6, Profit 14, Aufträge 15. Unverändertes Spielerpaket mit `tools/Test-CraftDeja.ps1 -Profile release -SkipBuild` 805/805, 331 Dateien, 292,33 s. Keine produktive Änderung.

## Vergleich der wirtschaftlichen Suche

Identische Eingaben und bytegleiche E.txt-Ausgaben F/G. Unabhängige Referenz aus Economic514E.py und Compare514F.py. Mittelwert der Lücke über alle beidseitig bewertbaren Wege, in Kupfer. Weder einseitig finanzierbare noch neu offene Fälle. G minus F jeweils Mittel und Maximum 0 K.

|Reihe|Eingaben|Offen|Besser / gleich / schlechter|Nur F / nur G|Am Minimum|Mittlere / größte Lücke|
|---|---:|---:|---|---|---|---|
|5141705|3200|500|0 / 2700 / 0|0 / 0|2696|0,07333 / 92|
|5141807|3200|500|0 / 2700 / 0|0 / 0|2696|0,08593 / 131|
|F-Zusatz|600|0|0 / 600 / 0|0 / 0|600|0 / 0|
|3193-Varianten|48|0|0 / 48 / 0|0 / 0|48|0 / 0|

Unverändert in beiden Versionen, Fall → Differenz in K. Erste Reihe 3103 → 7, 3148 → 92, 3191 → 88, 3199 → 11. Zweite Reihe 3077 → 5, 3092 → 89, 3132 → 7, 3144 → 131. Original 3193 mit 5555555, −590 K netto und 135 K Kapital. Die begrenzte Suche bleibt eine Näherung.

## Leistung

|Test|Vollständig / begrenzt|Expansionen|Blöcke|P50/P95/P99/max ms|Aktiv gesamt / Ø ms|Ø Modellzeit ms|Heap vor / Stichprobenspitze / nach GC KiB|
|---|---|---:|---:|---|---|---:|---|
|F warm|420 / 420|599925|6655|2/2/3/3|12223 / 29,102|31,655|9124 / 15732 / 8822|
|G warm|420 / 420|599925|6673|2/2/3/3|12256 / 29,181|31,755|9151 / 15774 / 8849|
|F Fokus|120 / 120|150000|1307|2/2/2/3|2412 / 20,100|21,908|7193 / 7727 / 6953|
|G Fokus|120 / 120|150000|1301|2/2/3/3|2418 / 20,150|22,192|7220 / 7726 / 6980|
|F kalt|1 / 1|1250|11|2/3/3/3|22 / 22|23|6753 / 8082 / 6857|
|G kalt|1 / 1|1250|11|2/2/2/2|21 / 21|23|6780 / 8071 / 6884|

Warm je 7 Kataloge × 4 Abstände × 5 Strategien × 3. Je 10065 Itemlesungen, Fokus je 600, kalt 5. Aktivmedian warm 30, Fokus 20 ms. Nachlauf inkl. Anzeige F/G 0,479/0,455, Journal 0,152/0,152, instrumentierte API 0,033/0,029, Projektion 0,010/0,017, Policy 0,064/0,064 ms im Mittel. Die Einzeloperationen sind angesichts 1 ms Raster nur aggregiert interpretierbar. Der G-Heap nach GC liegt rund 27 KiB höher. Die früheren 8/18/25, 13/15 und 30 ms sind nicht reproduziert. Suche, Katalog, Allokation, Lokalisierung, GC und Betriebssystem lassen sich als Ursachen nicht eindeutig bestätigen oder ausschließen. Kein belastbarer Geschwindigkeitsgewinn. Keine blinde Budgeterhöhung.

## Abnahmeplan 1 · Nur passiv, erst nach separater Freigabe

1. Nach späterer Installation Build, Sprache, eigenes Alchimiefenster 78/150, Ziel 85, 18/8/6, 16 Produkte und 99680 K prüfen. Keine Umschichtung. Übersicht zuerst öffnen, ohne AH. Vollname, 6 sofort bei Clientbestätigung, eine fehlende Phiole und offene Zahlungsdaten ablesen.
2. Alle fünf Reiter und Modi, Seiten, 50/75/Aus und erneute Übersicht prüfen. Langnamen, Umlaute und Tooltip ansehen. Bei unveränderten Daten kein zusätzlicher Plan durch Navigation. Einmal explizit neu berechnen. Sichtbare Farben und Lernzustände der drei Konflikte dokumentieren, keine Filteränderung nötig.
3. Yelmak und Kor'geld manuell öffnen und schließen, nichts auswählen oder erwerben. Aktuelles Gebinde und danach Hinweis mit Zeit, keine weitere Preiszusage. Bei falschem Kontext, Fehler, unerwartetem Scan oder Schleife abbrechen. Regulär beenden, bestehenden TXT-Exporter verwenden. Planversionen, Maximum, Schwellen und Sendungen prüfen.

## Abnahmeplan 2 · Gesperrter Entwurf

Erfordert bestandene passive Prüfung, verifizierte reale Ausgangswerte, Zustimmung zu unwiderruflichem Fortschritt und gesonderte Freigabe für beide Handlungen. Nur falls A exakt vorliegt und 3348 fünf Phiolen für 20 K anbietet. Kein AH, Verkauf, Lernen oder Serienauftrag.

- A · 78, 18/8/6, 16, 99680. Genau ein Gebinde manuell kaufen. B · 78, 18/8/11, 16, 99660. Nur bei eindeutigem Abschluss und plausibler Übernahme ohne weitere Zahlung fortfahren.
- Genau einmal 7183 manuell herstellen. C bei +1 · 79, 17/7/10, 17, 99660, sechs Punkte offen. D bei +0 · 78, 17/7/10, 17, 99660, sieben Punkte offen. Keine weitere Phiole nötig. Bei anderer Entwicklung nur dokumentieren. Keine Wiederholung. E ohne Kauf ist ausschließlich eine Modellalternative.
- Bei Fremdereignis, unklarer Zuordnung, abweichendem Preis, fehlender Bestätigung, Serienstart oder unerwartetem Zustand sofort stoppen. Eine Einzelbeobachtung höchstens einmal. Kein ausbleibendes Ereignis als Fehlschlag buchen. Rohdaten privat sichern.

## Rückbau

Im vorliegenden Auftrag wurde nichts installiert. Bei später genehmigter Installation zuerst bei vollständig geschlossenem Client F und alle drei Speicherbereiche inklusive Sicherungsdateien privat sichern und Hashes prüfen. Bei Rückkehr Client regulär schließen, G und neue Messdaten separat bewahren, ausschließlich isolierten Addonordner vollständig durch verifiziertes F ersetzen, keine Modulvermischung. Bei erforderlicher Datenrückkehr nur separat genehmigte, geprüfte passende Vorstände verwenden. Keine manuelle Übertragung von Testdaten. Ein Dateirückbau macht keine Spielhandlung rückgängig.
