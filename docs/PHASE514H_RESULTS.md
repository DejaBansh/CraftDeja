# CraftDeja 4.x · Phase 5.14H · Lokale Abnahme

18.12.2026 · [Methode und Befehle](PHASE514H_METHOD.md) · [Matrix](PHASE514H_MATRIX.tsv) · [Übergabe, Prüfplan und Rückbau](PHASE514H_HANDOVER.md) · [Funktionskarte](PHASE515_FUNCTIONS.md)

**Empfehlung** Die lokale Modellprüfung ist bestanden. Den Stand separat für eine Sicherung und danach für eine isolierte passive Prüfung entscheiden. Die tatsächliche Händlerzahlung bleibt ohne eindeutigen Beleg offen. Für die aktive Prüfung fehlt die Freigabe. Auf dem Rechner bleibt G.

## Identität

- Technischer Ausgangs-HEAD 5165d6a430614233cd95439a111538528a50b10f auf codex/craftdeja-4x-phase514-start, anfangs sauber und synchron. G-Build 27ba7f6fb71fd525588ec6d07e824526def0daf8. development 9bfc9c065871e1b4e552eb19753d5e51c8198175, main 711d463af4c17f1e711248bb409f1dd5fecfe303. Keine Übernahme zwischen Linien.
- G aus Git wiederhergestellt. ZIP 010033E0C031418EA739FE7BA85BDF31901BFA24507FA1121F4B836F2FBA1095, Manifest EFEED3B88095BD4B93E750D7A7BC478561296CFF04909680DF1452CE30CB0CF7. Alle 41 Eingaben zwischen Build und G-Übergabe identisch.
- H-Laufzeit 3f2eca17c7e24c47158ea0362ebf5bc11e38247c. Build 1c52c0a18d99692d4cdb0f9c5afd32ace414b64b. Vertiefte Testtreiber cdbde176805a71e111d4af9ab9481a6a0665d7e5. Den abschließenden Dokumentationscommit enthält HANDOVER.txt neben dem ZIP. Kein Release-Commit.
- `reports/tests/forever-phase5-14h/final/CraftDejaForeverAHPhaseFive-1.0.0-phase5.14H.zip` mit SHA256 **518241A02B34C737796F182D6FEEB0AE2BC64B6CF7E52EC2427F72A8FD1A0D7E**.
- [PACKAGE.json](evidence/forever-phase5-14h.json) mit SHA256 **4AABD4695B95069B8BC9C64F7C7F7F432419CE55C1C6F16B90DDBB62CDB99F43**. Zwei leere Zielverzeichnisse, derselbe benannte Commit, beide Dateien jeweils bytegleich. 41 Git-Blobs, 29 Dateien, davon 26 Lua-Module syntaktisch geladen, 16001, Version H, unveränderte Modulfolge und drei SavedVariables. Positivliste für Pfade, keine Verknüpfungen, Dubletten oder Entwicklungsruntime. Von G weichen sieben Fachmodule sowie Client.lua und TOC ab.
- Nebenpfade mit dem G- und H-Buildskript verglichen. Review.4 aus 34633cc, activation.4 aus de5c296, phase3.2 aus b4c9037 und phase4.3 aus b2b76f2 erzeugten jeweils paarweise identische ZIPs. Kein Ersatz alter freigegebener Pakete. Bei review.4 ergibt PowerShell 7.7.0 mit .NET 11.0.0 unter beiden Skripten die Prüfsumme mit Anfang 2EC4B445. Die Gegenprobe mit Windows PowerShell 5.1 und dem H-Skript reproduziert den vollständigen historischen Hash 32D1F4056FF6C17E3BBFE8CF2050E48F53382FBA737543EB3DB4B76FCFE96A07. Alle fünf entpackten Dateien und ihre Reihenfolge stimmen überein, die komprimierten Längen weichen ab. Für die H-Identität deshalb dieselbe Buildumgebung verwenden.

## Ausschließlich G im echten Forever-Client

Beide Original-TXT-Dateien stimmen einschließlich UTF-8-BOM und CRLF mit den Auftragsprüfsummen überein. 1.242 bzw. 499 Zeilenumbrüche. Gemeinsame Aussage beider Sitzungen sind null native AH-Sendungen und kein Block über 8 ms. Kein Addieren der Sitzungen.

|G-Sitzung|Abschlüsse|Blöcke|Expansionen|Blocksumme ms|Maximum ms|Besonderheit|
|---|---:|---:|---:|---:|---:|---|
|17.12. passiv|18|150|2598|199,4413|2,6512|16 Details, 18 kompakt, 2 rotiert, 133 Detailzeilen ausgelassen|
|18.12. Einzelversuch|6|19|378|23,2170|1,3947|4 zurückgehalten, 0 ausgelassen|

Yelmak summierte 117,7684 ms über **85** Blöcke. Der Marker paths am Maximum liefert keinen Ursachennachweis. Der einzige reale Verlauf war A → B → D. Aktuell letzter belegter Zustand D mit Alchimie 78/150, Ziel 85, 17/7/10, 17 Elixieren und 99660 Kupfer. Aus 0/1 wurde 0/2. Kein H-Livebefund. Die bestätigte Kaufhandlung aus dem Auftrag legitimiert keine automatische nachträgliche Buchung.

## H.1, H.2 und H.5 am entpackten Testpaket

Rezept 7183. Reihenfolge der Materialien 765, 2447, 3371. Alle Stückzahlen basieren auf dem +1-Modell und den beobachteten Taschen. In den synthetischen Wiederholungen beginnt die Projektmessung vor A.

|Fall|Skill|Bestand|Elixiere|Restaktionen|Abweichung zum Start|Bilanzstand|
|---|---:|---|---:|---:|---|---|
|A|78|18/8/6|16|7|0|Sechs sofort. Ohne Händler Zahlung offen. Bei Kor'geld 1 fehlt, fünf kaufen, 20 Kapital, Lücke 0, vier übrig.|
|B|78|18/8/11|16|7|0|Acht möglich, sieben im Weg. 11/1/4 Reserve. −20 gemessen, einmal plausibel, Restzahlung 0.|
|C ab B, Modell|79|17/7/10|17|6|0|Ein Erfolg und ein Punkt am Startskill 78.|
|D ab B, Replay|78|17/7/10|17|7|+1|Ein Erfolg, kein Punkt. 16 alte und ein neues Elixier. −20 bleiben sichtbar. Restzahlung 0, Reserve 10/0/3.|
|E ab A, Modell|78|17/7/5|17|7|+1|Kein Kauf, zwei Phiolen fehlen, keine Kaufbuchung.|

Händlervergleich A ergibt 70 + 70 + 6 + 20 − 35 − 4 = **127 Kupfer Nachteil**. Möglicher Zahlungsüberschuss +15. B nutzt sieben eigene Phiolen und damit 147 − 35 = **112 Nachteil** bei +35 möglichem Zufluss. Der Unterschied von 15 ist kein Gewinn. Alte 16 Elixiere entsprechen separat 80 Händlerwert. D plant sieben weitere und bucht weder Altware noch spekulativen Verkauf. Ohne Marktdaten bleiben Marktwert und echte Rendite offen.

- Die Zustände von Projekt, Anzeige und exportierten Sitzungszeilen wurden abgeglichen. In beiden Sprachen jeweils 18 isolierte Negativfälle einschließlich Beute, Post, Handel, Bank, Geld allein, gleichzeitigem Verkauf, zweitem Artikel, NPC, Preis, Gebinde, Rabatt, Bestand, Zusatzwährung, Abbruch, fehlendem Signal, Verspätung, Wechsel und reinem Warenzugang. 17 offen, ein unveränderter Abbruch ohne Bewegung. Bei Logout im unklaren Vorgang blieb die Bewegung offen. Nach erneutem Prozessstart und wiederholten Events blieb der plausible Einzelkauf einmal erhalten. Zwei getrennte Käufe ergaben zwei Zeilen und 40 plausible Kupfer. 18 Bewegungen rotierten zweimal. 31 Projektkombinationen ergaben 24 gespeicherte und sieben verdrängte. Unbekannte bzw. beschädigte Testschemata blieben unverändert.
- Aktiver Replay in beiden Sprachen wiederholt. Genau eine neue abgeschlossene Planung je stabiler Kauf- bzw. Herstellungsänderung. Fünf Modellabschlüsse bei D einschließlich Erstansicht und Händlerwechsel. Die sechs realen G-Abschlüsse umfassen einen anderen Bedienablauf. Kein Doppelstart bei Übergabe der Übersicht, kein Resttimer und keine AH-Sendung. Vorzeitiger Taschenstand, spätere Tasche und doppelter Erfolg ergeben dieselben Stückzahlen.
- Anschließende Modelle aus D mit 16/6/9 und 18 Produkten. Ohne Punkt fehlen für die sieben verbleibenden Aktionen eine Blume, sechs sind sofort möglich. Mit Punkt reichen die sechs Blumen exakt für sechs Aktionen. Nach Zielerreichung endet der Vorschlag.
- Zusammenhängende Tests über SkillAttempts, SkillView und Journal für Dreierserien ohne und mit insgesamt einem Punkt, doppelte Abschlussmeldung, Berufsende, Weltwechsel und fehlendes Ergebnis. Je drei Produkte und dreimal die Zutaten, null erfundene Einzelzuordnungen. Bei den unvollständigen Gegenproben null gezählte Produkte und Lücke nach Rückkehr. Zusätzliche Grenzprüfung mit 128 und 129, Ausgabemengen, Bonus, Fehler, Unterbrechung, Nachlauf, Timeout, Fremdzauber und leerem Material. Die Serie wird nie gesteuert.
- P95-Mengen im Modell A 50 % ergeben 21 Versuche, 3/13/15 fehlen. D 50 % ergibt 4/14/11 fehlend, drei Gebinde für 60, vier übrig. D 75 % ergibt 13 Versuche mit 0/6/3 fehlend, ein Gebinde für 20, zwei übrig. Kräuterpreise offen. Simulation aus entfernt die Illustration. Reservierungen, Geld, echte Mengen und Verkaufsbuch behalten ihren Zustand.

|Modell und Mittelwert|Ziel|Versuche|P davor|P beim ersten Erreichen|
|---|---:|---:|---:|---:|
|50 %, 14|80 %|17|0,772751|0,833847|
|50 %, 14|90 %|19|0,881058|0,916466|
|50 %, 14|95 %|21|0,942341|0,960823|
|75 %, 28/3|80 %|11|0,775875|0,885374|
|75 %, 28/3|90 %|12|0,885374|0,945598|
|75 %, 28/3|95 %|13|0,945598|0,975710|

## H.3 · Leistung

G und H unter denselben Modellbedingungen. Planzeiten und Einzelblöcke sind verschiedene Verteilungen. Zeitangaben in ms. P50/P95/P99/Maximum nach nächsthöherem Rang.

|Messung|Aktiv gesamt|Ø aktiv|P50/95/99/max Plan|Blöcke|P50/95/99/max Block|Expansionen|Heap nach GC, Median KiB|
|---|---:|---:|---|---:|---|---:|---:|
|Yelmak G 100 Öffnungen|3465|34,65|34/37/40/42|1794|2/2/3/4|152700|6867|
|Yelmak H 100 Öffnungen|3260|32,60|32/36/42/48|1689|2/2/3/3|152700|6968|
|420 G|13362|31,814|33/48/53/60|7199|2/2/3/4|599925|9270|
|420 H|12765|30,393|31/48/51/55|6944|2/2/3/4|599925|9337,5|
|333 +25 G ×120|2556|21,300|21/24/25/33|1383|2/2/3/4|150000|6988|
|333 +25 H ×120|2263|18,858|19/20/22/22|1244|2/2/3/3|150000|7052|

- Kalt je eine erste Öffnung G 38 und H 34 aktiv, 40 bzw. 36 bis zum Modellende. Warm 36,21 → 34,24 bis zum Modellende. Die 100 unveränderten Updates ergaben jeweils **0** neue Planungen, 0,15 → 0,18 ms mit Prüfung. Schließen je 100 Pläne, 63 Expansionen, 1,50 → 1,38 aktiv und 2,66 → 2,82 bis Ende. Das sind kleine Mehrkosten außerhalb der Suche. Angeforderte Timer 320/80/240 ms je Öffnen/Update/Schließen in beiden Versionen. Kein Rückschluss auf reale Wartezeit oder FPS.
- Warmes Öffnen, Mittel G → H in ms. Erfassung bis Jobstart 0,95 → 0,85, Projektion 0,00 → 0,04, SetText 0,02 → 0,00, Journal 0,35 → 0,33, nach letztem Schritt 0,58 → 0,77. 18 → 22 Taschenlesungen für den zusätzlichen Projektkontext, 461 zusammengeführte Zustände je Öffnung, 1058 dokumentierte Kurzbewertungs-Treffer bei H. Hauptweg stets 7 × 7183. Geöffnet mögliche Alternative 2 × 2329 und 5 × 7183, einmal 50 Lerngebühr. Geschlossen 1 × 2331 und 6 × 7183. Kein historisches Angebot freigeschaltet.
- Gesonderte Instruktionsstichprobe über den Zyklus. Kandidaten 735 → 738, Freischaltungen 300 → 459, Suchzweige 18587 → 14470, Bewertung 8215 → 9388, Projektion 25 → 30, Rest 701 → 772. Weniger Zweigarbeit, mehr Prüf- und Bewertungsarbeit. Keine Stoppuhrwerte. Plan-P99 und Maximum beim Lehrer lagen in H höher als in G, der höchste Einzelblock blieb kleiner. 100 Beobachtungen reichen für keine belastbare Aussage über seltene Spitzen.
- Alle 420 großen und 120 Fokuspläne je Version vollständig und als begrenzte Suche gekennzeichnet. 10065 bzw. 600 Itemlesungen. Keine Fehler, Resttimer oder AH-Sendungen. Im Fokus wirkte der belegte Heap vor der abschließenden GC auffällig (7743 → 16682 KiB Maximum). Gegenlauf H vor G bestätigt 2171 bzw. 2419 ms sowie den Heap-Unterschied. Bei für zwölf einzelne Modellmessungen pausierter GC wächst der Heap im Mittel um 10029 KiB bei G bzw. 9387 bei H. Damit erklärt sich der Vor-GC-Unterschied weitgehend durch den Sammelzeitpunkt. Nach GC bleiben etwa 64 KiB Differenz. Im großen Lauf vor GC Spitze 23657 → 23163 KiB. Keine erzwungene GC im Addon.
- Kein natürlicher Einzelblock über 8 ms oder ab 16 ms in diesen Reihen. Ursache früherer 30-ms-Spitzen bleibt offen. Synthetische Spitze im ersten Plan bei 9/21/341 Abschlüssen mit 108/252/4092 Blöcken, Maximum 30 ms, Kontext 4/171/7/initial/value/paths, Zähler 4 und 3. Details 9/16/16, kompakt 2/2/48. uiCalls, uiUs und uiPeakUs getrennt. 100 Ansichtswechsel und je 1000 unveränderte Geld- und Taschenereignisse pro Sprache ohne Mehrplanung.

## Suchqualität und Regression

G und H wurden erneut mit denselben 7048 erzeugten Eingaben ausgeführt. Alle drei Ergebnisdateien sind bytegleich. Für jeden Seed 3200 Modelle, 500 korrekt offen, 2696 von 2700 am Referenzminimum. Zusätzliche 600 und 48 Varianten von 3193 ohne Abstand. Original 3193 im ersten Seed 5555555, Netto −590 und Kapital 135. Kein verlorener finanzierbarer Weg. Die begrenzte Suche findet trotz vollständig erreichtem Ziel nicht immer das Minimum.

Alle acht Fälle liegen in begrenzten Siebenermodellen. Die Referenz zählt Kombinationen vollständig auf. Die Folge in der Referenzspalte ist eine kanonische Darstellung der Mischung. Beträge in Kupfer. Die Spalten ΔEinsatz und ΔGutschrift zeigen jeweils gefunden minus Referenz. Ihre Differenz erklärt den jeweiligen Abstand. Die höheren oder niedrigeren Vorleistungen sind gesondert sichtbar. Es gibt keinen Beleg für einen bestimmten internen Verwerfungsschritt.

|Seed/Fall|G und H|Referenz|Kapital gefunden / Referenz|ΔEinsatz|ΔGutschrift|Mehrkosten|
|---|---|---|---|---:|---:|---:|
|5141705/3103|2222444|2223344|244 / 272|26|19|7|
|5141705/3148|4455544|4444455|201 / 201|62|−30|92|
|5141705/3191|4122442|2444444|189 / 187|58|−30|88|
|5141705/3199|2222224|1222224|239 / 260|−21|−32|11|
|5141807/3077|5223523|2222223|171 / 156|127|122|5|
|5141807/3092|2313323|1223355|271 / 286|−118|−207|89|
|5141807/3132|1122222|2233333|308 / 165|328|321|7|
|5141807/3144|2222241|1222244|168 / 187|−19|−150|131|

|Erneut geprüft|Beleg und Grenze|
|---|---|
|Originale H-Module aus dem ZIP|38 Standard-Kandidatenfälle plus eigener Watch-Lauf einschließlich 128-Zeilen-Grenze, partial, Fremdverkehr, Abbruch und Rückbau. Persönlicher Berater A und B1–B17, fünf Strategien, Vergleich und Wechsel, Preisstufen und Liefergrenzen, historische Anbieter, F-Replay, Profil, Berufswechsel und Zielpersistenz.|
|Farbe|150 Fälle pro Version und Sprache, für G und H identische COLOR-Zeilen. Auch F-Kontrolle. Die 300 G/H-Auswertungen je Sprache sind 150 gepaarte Eingaben. 2332 Gelb/Grün, 2334 und 2335 Orange/Gelb bleiben gesperrt. 7183 Grün/Grün bleibt Kontrolle. Keine Schwellenänderung.|
|Wirtschaft, Chance und Beobachtung|A–W über die vorhandenen Teiltreiber. Pfad- und Budgettests, 500 DP-Gegenproben, 2000 stochastische Modelle, 1000 Ereignisszenarien mit Seed 514031, 600 Verkaufsabläufe, drei getrennte Prozesse 0 → 950 → 950. Keine Zahlungsbuchung aus der Projektkorrelation.|
|Fenster und Texte|G-Modell zeigt Tooltip-Hitfläche am Titel ohne Drag. H 1366×768, 1920×1080 und 3440×1440 mit Faktor 0,75/1/1,25/1,5, zusätzlich DE/EN-Langtext und Kleinfenster. Im Yelmak-Modell G 37 Zeilen auf sieben Seiten mit einer Schlusszeile, nach Schließen 38 auf sieben. H neun Vergleichszeilen auf einer Seite und 32 Zeilen über drei eigene Quellenseiten, mit angenommener Umbruchbreite 85 Bytes und 15 UI-Einheiten je Zeile. Der exakt achtseitige historische Befund ist mangels echter Fontmetriken nicht belegt.|
|Exporter|Windows PowerShell 5.1 mit H und Legacy. Letzte abgeschlossene Sitzung, Archiv einschließlich unvollständiger Sitzung, Wiederholung, fehlende Eingabe, Zusatzfeld, Spitzen, Projekt und Modellmengen. Der alte Test erwartete für neue Zeilen unveränderlich paid_unknown. Prüfer nach Schema getrennt. Der erste Watch-Lauf scheiterte am bisherigen Vergleichstitel. Neue Abfrage und erfolgreiche Wiederholung dokumentiert. Keine Änderung des Exporters.|
|Separat an den Quellen|545 Queuefälle, 165 Adapterfälle, 6 Scanplaner-Szenarien, 14 Profit- und 15 Auftragsfälle. Windows-Spielertests am unveränderten Spielerstand 805/805, 331 Dateien, 283,23 s. Neun Compilerhinweise, acht ungenutzte Variablen und ein Hinweis auf ns.nextStepWindow, kein Fehler. Diese Tests sind keine Live- oder ZIP-Läufe.|

Alle Angaben zur Ausführung beziehen sich auf lokale Prüfungen. Die Referenzdateien früherer Phasen dienen zusätzlich dem Vergleich. Überschneidende Teilmengen werden nicht zusammengezählt. Nachweise unter evidence im lokalen Übergabeordner, einschließlich Rohmessungen, synthetischer TXT-Beispiele und Gegenrechnungen. Offene Abnahme und Stoppkriterien im [Prüfplan](PHASE514H_HANDOVER.md).
