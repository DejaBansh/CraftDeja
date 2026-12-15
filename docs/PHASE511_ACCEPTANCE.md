# Live-Abnahme 5.11 und Referenz für den Berufsplaner

**Bestätigt sind der vollständige Leselauf, die persönliche Auswahl, die sechs Detailbeobachtungen, die Erhaltung der sechs Reihen bei der Migration und die beobachteten Bedienaktionen.** Die Marktdaten bleiben diagnostisch. Der Bericht allein belegt keine tatsächlichen Verkäufe oder Abrechnung durch den Server.

## Datenbasis

Privater Export `CraftDeja-Testbericht-20261216-002009-662.txt`, SHA256 `E25E271722D2E8791032C3A6AE79C09D1ACE692928879DBBD8102822D4753ACF`. Ausgewertet wurden ausschließlich die beiden jüngsten Rohblöcke mit `START 1.0.0-phase5.11` auf Forever 1.60.1, Build 71427, Interface 16001. Die Startwerte sind 1797376346 und 1797376623. Die Zusammenfassung am Dateianfang und ältere Testläufe zählen nicht erneut. Der zweite Block bezieht sich auf den Markt und die am Zeitpunkt 1797376372 gespeicherte Übersicht des ersten Blocks.

| Nachweis | Vollscan | Persönlich |
|---|---:|---:|
| Abschluss | replica_read | done |
| Eigene Anfragen / Hook-Zustellungen | 1 / 1 | 6 / 6 |
| Laufzeit einschließlich Vorbereitung | 119,461 s | 9,739 s |
| Registriert / entfernt | 59 / 59 | 59 / 59 |
| Rückbau / ausgelassene Protokolleinträge | complete / 0 | complete / 0 |

Der Vollscan las und prüfte 396.722 Lose. 195.951 Aktualisierungssignale führten zu einem Lesestand. 389 Beobachtungskandidaten, 0 unbekannt, 0 Überlauf. Die 2.768 M-Zeilen enthalten 518 Commodity, 284 teilweise, 1.169 Einzelauktionsziele, 761 ohne Angebot, 28 mit fehlender Losinformation, 5 ohne Schlüsselinfo und 3 mit unbekanntem Commodity-Status. Damit stehen 802 Commodity-Übersichten und 821 vergleichbare Einzelauktionshinweise zur **Vorauswahl** zur Verfügung.

Die ereignisbasierte Erfassung von Alchimie 171 lieferte 194 gelistete Rezepte bei 195 Katalogeinträgen. 3 erlernt, 191 negativ protokolliert, 1251750 offen (`not_listed`). Das Fehlen in der Liste beweist keinen negativen Lernstand. Alle drei erlernten Rezepte wurden eingeplant und berechnet. Index 0,01 ms, Auswahl 3,78 ms, Profitberechnung 1,42 ms. Der in der Spielansicht gemeldete Ausbildungsstand 75/75 ist getrennt von dieser Lernliste zu bewerten. Daraus folgt kein Nachweis eines weiteren möglichen Skillpunkts.

Fünf unterschiedliche Rezeptziele trotz zweier Mehrfachverwendungen. Die Favoriten teilten ein Ziel mit dem Rezeptplan und fügten eines hinzu. 6/29 neue Abfragen, kein Archivpreis, 23 Plätze frei. 2840 ist das zusätzliche Ziel. Zwei Gruppen mit jeweils zwei Mitgliedern, Gruppe 1 aktiv, eine aufgelöste Kategorie Einhand. Die Zuordnung von 765 zu beiden Gruppen stammt aus der Sichtbestätigung der Projektleitung. Der Export enthält Gruppengrößen, aber keine Mitgliederliste. Der Replay-Test bildet diese Zuordnung explizit nach.

## Detailnachweis und Migration

Alle 258 Preiszeilen hatten eigenen Anteil null und keine Accountkennzeichnung. Die Nachrechnung sortiert nach Stückpreis und verwendet für den Median den ersten Preis, bei dem mindestens die Hälfte der Gesamtmenge erreicht ist. Alle sechs Reihen stimmen mit den exportierten Mengen, Minima und Medianen überein. Summe 77.521 Stück.

| Vollkey | Übersicht Minimum | Detail Minimum | Median | Stück | Zeilen | Tagesöffnung → letzter Mindestpreis |
|---|---:|---:|---:|---:|---:|---|
| 765/5/0/0 | 15 | 18 | 74 | 25.021 | 55 | 14 → 18 |
| 2447/5/0/0 | 23 | 21 | 42 | 27.800 | 62 | 44 → 21 |
| 5997/5/0/0 | 5 | 5 | 5 | 8.761 | 26 | 5 → 5 |
| 247754/5/0/0 | 60, teilweise | 60 | 94 | 4.810 | 41 | 115 → 60 |
| 247755/5/0/0 | 70 | 70 | 87 | 949 | 8 | 35 → 70 |
| 2840/10/0/0 | 190 | 185 | 217 | 10.180 | 66 | 198 → 185 |

Der Abstand zwischen Übersicht und Details beträgt 254–261 s. Bei drei Artikeln wich das Minimum ab, bei allen sechs die Menge. Die Auswertung nutzt ausschließlich die Detailstaffeln. `recent_observation` belegt eine lokale Beobachtung. Herkunft der konkreten Antwort und Serverfrische bleiben `unverified`.

Migration v1 → v2 laut Protokoll 6 Reihen mit insgesamt 6 Tagesdatensätzen, 0 verworfen. 6 neue Beobachtungen gespeichert, keine ausgelassen, verdrängt oder bereinigt. Je Reihe zwei Messpunkte am selben UTC-Tag. Alle 18 Trendzeilen melden genau einen Beobachtungstag und 6, 13 bzw. 29 Lücken. Eine neue Mehrtagesaussage lässt sich daraus nicht ableiten.

## Einkauf und Ergebnis 7183

Silberblatt 26, Friedensblume 16, Phiolen 4, Geld 320 Kupfer. Die Rechnung zieht vorhandene Einheiten je Zutat ab, verbraucht die günstigsten verfügbaren AH-Angebote nur bis zu deren Menge und berechnet ganze Packungen zu modellierten 17 Kupfer für 5 Phiolen. Unabhängig über alle Mengen 1–100 nachgerechnet.

| Herstellvorgänge | Silberblatt | Friedensblume | Phiolen | Einkauf in Kupfer | Beleg |
|---:|---:|---:|---:|---:|---|
| 1–4 | 0 | 0 | 0 | 0 | Taschenplan |
| 5 | 0 | 0 | 17 | 17 | Taschenplan |
| 17 | 0 | 21 | 51 | 72 | Replay |
| 20 | 0 | 84 | 68 | 152 | Replay |
| 21 | 0 | 105 | 68 | 173 | Taschenplan |
| 22 | 0 | 126 | 68 | 194 | Taschenplan |
| 26 | 0 | 210 | 85 | 295 | Replay |
| 27 | 18 | 231 | 85 | 334 | Replay |
| 100 | 1.360 | 1.806 | 340 | 3.506 | Replay |

**Maximal 26 bezahlbar** ist auch direkt im Live-Bericht vermerkt. 25 Kupfer bleiben übrig. Für 27 fehlen 14 Kupfer. Bei fünf Herstellungen kauft der Spieler im Modell ein Gebinde und behält vier Phiolen. Bei 100 greifen beide zweiten Preisstufen mit 46 × 18 + 28 × 19 und 63 × 21 + 21 × 23. Die tatsächliche Händlerverfügbarkeit und Rabatte bleiben offen.

Für eine Herstellung ergeben 18 + 21 + 17 = 56 Kupfer Wiederbeschaffungszahlung und 5 Kupfer Bruttoerlös bei 0 modellierter Gebühr einen Saldo von −51 Kupfer. Wirtschaftlich entfallen 17/5 Kupfer auf eine Phiole. Verbrauch 42,4, Netto −37,4 Kupfer, Marge −748 %, ROI rund −88,21 %. Die beiden weiteren Rezepte liefern nach Wiederbeschaffung 32 Kupfer für 1245250 und 19 Kupfer für 1245246. Das sind diagnostische Angebotsszenarien.

[Replay511.txt](../tools/forever-ah-phase2/Replay511.txt) enthält nur Item-ID, Kupfer und Menge, eine Zeile pro Los ohne Auktions- oder Spielerkennung. [VerifyWatch.lua](../tools/forever-ah-phase2/VerifyWatch.lua) prüft Einkauf, Kapitalgrenze, Erlös, Favoritenplanung und sechs verdichtete Reihen mit der vorhandenen Logik. Die älteren Replays 5.9 und 5.10 behalten ihren jeweiligen Grenzwert 21.

## Vollscanzeit und Verarbeitung

Der [dokumentierte Vergleich 5.10](AH_NATIVE_FOREVER_PHASE5_11.md) bleibt vom aktuellen Live-Nachweis getrennt.

| Live-Messwert | 5.10 | 5.11 |
|---|---:|---:|
| Lose | 284.787 | 396.722 |
| Gesamt / Serverantwort in Sekunden | 78,472 / 16,779 | 119,461 / 25,661 |
| Nach Antwort inkl. Framewartezeit in Sekunden | 61,693 | 93,800 |
| Sekunden je 100.000 Lose nach Antwort | 21,663 | 23,644 |
| FPS Mittel / Minimum | 79,8 / 77,7 | 75,1 / 70,7 |
| Blöcke / davon über 2 ms | 4.755 / 3 | 6.886 / 3 |
| Blocksumme / Spitze in ms | 7.163,248 / 7,496 | 10.367,293 / 3,757 |
| Blocksumme in ms je 100.000 Lose | 2.515,3 | 2.613,2 |

5.11 benötigt je 100.000 Lose 9,1 % mehr Zeit nach Antwort und 3,9 % mehr gemessene Blockzeit. Auch die Blockzahl pro 100.000 stieg um 4,0 %. Bei weniger FPS verlängert sich die Verteilung über Frames. Ein einfacher Vergleich von 6.886 Blöcken geteilt durch 75,1 FPS ergibt 91,7 s und erklärt die Größenordnung. Die Stichproben erlauben keine genaue kausale Zerlegung.

| 5.11-Abschnitt | Blöcke | inkl. Frames, s | Blocksumme, ms |
|---|---:|---:|---:|
| Lesen | 2.967 | 39,429 | 4.472,093 |
| Prüfen | 3.763 | 50,653 | 5.677,260 |
| Metadaten | 106 | 1,287 | 141,174 |
| Preisstaffeln | 50 | 0,645 | 76,766 |

Die restlichen rund 1,786 s enthalten unter anderem die Startberuhigung und Übergänge. In den Blockzeiten stecken Getter und Messaufwand. Es sind keine isolierten CPU-Zeiten. Der gesamte Lua-Heap lag beim Vollscan bei 158.560 → 195.153 KiB, persönlich bei 154.545 → 160.640 KiB. Andere Addons und GC sind darin enthalten.

Die zwei vollständigen Lesepässe vergleichen geordnete Tripel aus ID, Menge und Lospreis in Seiten von 100. Der zweite Pass verwirft jeweils die verglichene Seite. Bei 12.360 zusätzlichen Nachlesungen ergeben sich 805.804 Aufrufe des Losinfo-Getters nach Codepfad. Links werden für geplante Ziele gelesen. 2.007 Ladeaufträge, 3.816 Schlüsselinfoabrufe, 1.793 ereignisbasierte Versuche mit 1.779 Auflösungen, 1.999 Wiederverwendungen, 491 vermiedene Losnachlesungen. Metadaten füllen gezielt offene Lücken. Eine Kürzung des zweiten Passes würde die Zuordnungssicherheit verschlechtern. Weder der Versionsvergleich noch die Modellmessung begründen einen solchen Eingriff.

## Reproduzierbares Modell

[CompareReplica.lua](../tools/forever-ah-phase2/CompareReplica.lua) verwendet die vorhandenen Clientdoubles und die tatsächlichen Paketfunktionen. Aufruf aus der Projektwurzel mit Lua 5.1.5 und dem jeweils entpackten Addon-Verzeichnis.

```powershell
& $lua tools/forever-ah-phase2/CompareReplica.lua $addonDir
& $lua tools/forever-ah-phase2/Verify.lua $addonDir phase5 none none watch
```

Der zweite Aufruf gilt für den aktuellen Teststand und bestand am entpackten 5.13-Prüfbau `check2`. Die älteren Pakete haben eigene Oberflächentests. Die Messung verarbeitet pro Lauf 96.000 identisch angeordnete synthetische Lose mit 28.800 Commodity-, 16.800 Einzelauktions- und 50.400 nicht benötigten Losen, zwei Favoriten und 3.000 verzögerten Metadaten. Pro Lauf genau eine modellierte Vollscan-Anfrage, 195.000 Info- und 48.600 Link-Getter, ein Ladeauftrag der betroffenen ID, vollständiger Rückbau ohne aktive Timer. Nach Aufwärmen je fünf Läufe pro Bildrate, Median je Spalte.

| Paket | Modell-FPS | Lesen ms | Prüfen ms | Heap-Differenz KiB vor GC | nach GC |
|---|---:|---:|---:|---:|---:|
| 5.10 | 30 | 142 | 190 | 1.690,7 | 1.331,7 |
| 5.10 | 120 | 143 | 190 | 1.690,7 | 1.331,7 |
| 5.11 | 30 | 141 | 188 | 1.517,2 | 1.331,7 |
| 5.11 | 120 | 142 | 188 | 1.519,1 | 1.331,7 |
| 5.13 check2 | 30 | 139 | 184 | 2.233,1 | 1.331,7 |
| 5.13 check2 | 120 | 140 | 184 | 2.234,1 | 1.331,7 |

Die virtuelle Zeit von der ersten Zustellung bis zum letzten Getter des zweiten Passes beträgt 27,850 s bei 30 und 7,900 s bei 120 Modell-FPS. Die Modelluhr steht innerhalb eines Callbacks still. Reale Budgetabbrüche im Frame, Netzlaufzeiten und das native Ereignisaufkommen sind nicht simuliert. Die Millisekundenwerte stammen aus `os.clock()` mit Modell- und Timeraufwand an den Gettergrenzen. Die Heap-Differenzen beziehen sich auf den Stand nach GC unmittelbar vor der Antwort. Nach dem Scan werden einmal der aktuelle Heap und einmal der Stand nach GC gemessen. Dieser schließt Journal und Testmodell ein. Kleine Laufzeitunterschiede sind kein Geschwindigkeitsnachweis.

Der 5.13-Vergleich bezieht sich auf den lokalen Prüfbau `check2` mit ZIP-SHA256 `006DF09171BBDD8755109BB3F793B2E5CC6ECDACC1FF53BDAB335A0EEC41C176`. `Diagnostic.lua` und `Watch.lua` sind darin bytegleich mit 5.11. Der volle Lua-Modellheap vor der Antwort steigt von 2.919,0 KiB (5.10) über 3.013,7 KiB (5.11) auf 5.673,0 KiB (5.13). Das ist überwiegend die größere Datengrundlage. In frischen Prozessen belegt das alleinige Laden von `Economy.lua` mit doppelter GC am Ende 1.609,1 KiB in 5.10 und 5.11 und 4.167,0 KiB in 5.13. Die Datei wuchs von 317.610 auf 1.099.506 Bytes. Der zusätzliche Basisspeicher bleibt relevant, während der Speicherzuwachs beim Scan nach GC im Modell gleich bleibt. Die Messung setzt keine GC im Spiel ein.

```powershell
$env:ECONOMY = Join-Path $addonDir 'Economy.lua'
& $lua -e 'local app={};collectgarbage();local a=collectgarbage("count");assert(loadfile(os.getenv("ECONOMY")))("PhaseTwo",app);collectgarbage();collectgarbage();print(collectgarbage("count")-a)'
```

## Offen für den nächsten Live-Test

Die 33 protokollierten UI-Aktualisierungen und die Navigation verursachten laut Zähler keine zusätzlichen Sendungen. Alle neun Bedienbelege zeigen 6 → 6 Aufrufe. Damit ist noch nicht belegt, dass die Schaltfläche beim späteren Bereitschaftswechsel selbstständig sichtbar aktiv wird oder dass das Fenster nach Abschluss korrekt neu zeichnet. Auch erneutes Laden der migrierten Daten, die natürliche Mehrtageshistorie, der Trainingswechsel bei 75/75 und der Status der fehlenden Rezept-ID benötigen getrennte Belege. Keine Freigabe für produktive Preisentscheidungen.
