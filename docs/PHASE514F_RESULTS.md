# Phase 5.14F · Lokale Abnahme des persönlichen Berufsberaters

17.12.2026 · [Methode und Modulgrenzen](PHASE514F_METHOD.md) · [Manifest](evidence/forever-phase5-14f.json)

**Entscheidung** — Der Stand eignet sich nach separater Freigabe für einen isolierten passiven Test. Es gibt keine Freigabe für einen produktiven Gewinnwert, einen automatischen Spielschritt oder ein behauptetes globales Minimum. E.1 bleibt installiert. F wurde ausschließlich offline geprüft.

| Identität | Wert |
|---|---|
| Technischer Branch | `codex/craftdeja-4x-phase514-start` |
| Lokaler Ausgangspunkt und technischer Remote | `c21427221c96a7afb30064e23f4bc9a135e2762b` |
| E.1-Build | `92aaafa872fe4db3e77eb6c7f228ccd9437e6fc6` |
| development, ohne Integration | `9bfc9c065871e1b4e552eb19753d5e51c8198175` |
| F-Build | `e2be2fc0a90fecc8a5310d8f68060db72c57b67f` |
| Testaddon | `CraftDejaForeverAHPhaseFive` · `1.0.0-phase5.14F` · Interface 16001 |
| ZIP SHA256 | `C729ACA5D8B53129FC3F956C2BD6B39EB24D418347D2524E68EFC5ABF4979B03` |
| PACKAGE.json SHA256 | `407F86A3D0B04EDDB3D591DD43BE44E4733F3E1E8E724F7D22DA74692F4E4AE1` |

Worktrees, Remote und saubere technische Ausgangsbasis geprüft. Das produktive 3.x-Profil ist ein eigener Prüfstand. Zwei getrennte Builds aus dem F-Commit sind bei ZIP und Manifest bytegleich. Eine Wurzel, 29 Dateien, davon 26 über die TOC geladene und unter Lua 5.1 kompilierte Module. 41 Git-Eingaben. Reihenfolge und drei SavedVariables-Namen gegenüber E.1 unverändert. Keine unsicheren Einträge, Testläufer oder Entwicklungsruntime im Addon. Die Tests laden Module aus dem geprüften entpackten ZIP. Synthetische Altzustände durchlaufen die vorhandenen Leser. Kein neuer Datenbankumbau.

Der private Übergabeordner `reports/tests/forever-phase5-14f/final/` enthält Paket, Eingaben, SHA256SUMS, Prüfergebnisse, vollständigen Diff ab technischem Ausgangspunkt, Rückbau und Übergabe-HEAD. Die Dokumentation verweist absichtlich auf den Build. Der eigene Übergabe-Commit steht außerhalb seines Git-Baums in `HANDOVER.txt`.

## Livebefund E.1

Der vorgegebene private Bericht stimmte im Hash. Vollständig lokal ausgewertet wurden nur die neun zugehörigen Planungen. Es gelangten keine Originalzeilen oder privaten Kennungen in Git. Erstplanung mit `value`, dann `cash`, `reliable`, `few`, `profit`, Händleröffnung, manuelle Berechnung, Schließen und Rückkehr zu `value`. 9/9 abgeschlossen, 34 Blöcke, 42,065 ms aktive Gesamtzeit, maximal 1,775 ms, 567 Expansionen, 0 Fehler, 0 Auslassungen und 0 native AH-Sendungen. Beide aktiven Händlerstände ergaben dasselbe Geschäft. Die vier NPC-Stückwerte waren 10, 10, 1 und 5 Kupfer.

E-01 und E1-01 sind für diesen passiven Kernfall geschlossen. Die Anwendung von F, späteres Cache-Nachladen, echte Verkäufe, Gebühren, Auszahlungen und große Wege sind damit nicht live belegt.

## A · Synthetische Wiederholung der beobachteten Werte

Die Eingabe in `VerifyAdvisor514F.lua` verwendet Beruf 171 bei 78/150, Ziel 85, Stufe 10, 99.680 K, kein aktuelles AH-Bild, 18 Silberblatt, 8 Friedensblume, 6 Leere Phiolen und 16 vorhandene Elixiere. Cache, Link, Stapel 20, `INVTYPE_NON_EQUIP_IGNORE`, Bindung 0 und die vier NPC-Werte an Position 11 sind Modellfelder. Lerndaten und Taschen kommen aus kontrollierten API-Antworten. Die UI wählt unabhängig den Manatrank 2331.

| Erwartete Entscheidung | Gemessen im F-Modell | Beleg |
|---|---|---|
| Ein Plan über Übersicht und fünf Reiter. 7183 statt der hervorgehobenen Zeile. | 9 Abschlüsse in beiden Sprachen in der beobachteten Reihenfolge. 7 Punkte, Modell +1 mit 7 Versuchen, 6 jetzt, 1 Phiole fehlt. Keine AH-Sendung. | `advisor-*-nine` |
| Ein einzelner Fehlversuch ergibt keine echte Erfolgschance. Zahlung bei Händlerhistorie offen. | 0/1 bleibt Beobachtung. Vor Besuch und nach Schließen keine aktuelle Zahlung. Offene Wiederbeschaffung bleibt offen. | `nine` und `scenario-*` |
| Kor'geld 3348. Ein Fünfergebinde, 20 K vorab, 4 Stück übrig. | Automatisch und manuell identisch. 0 K fehlen. 7 neue Elixiere zu 5 K geben 35 K möglichen Erlös. 16 alte zu 5 K bleiben separat 80 K. Potenziell +15 K Geldfluss. Keine Gutschrift. | `nine`, `zero`, `npc_compare` |
| Alternative zum Einsatz eigener Ware separat darstellen. | 70 + 70 + 6 = 146 K NPC-Wert. Mit Verkauf der vier Restphiolen 146 + 20 − 35 − 4 = 127 K Nachteil. Kein vollständiger Marktwert. | `nine` |
| Abschluss darf Bestand und Geld nicht selbst ändern. | Auch nach Wiederöffnung keine doppelte Buchung. Synthetische Käufe nur im getrennten Folgefall. | `zero` und `goal` |

## B · Weitere Abnahmen

Die Namen bezeichnen Prüfläufe oder ihre Protokolle im lokalen Paketnachweis. DE und EN sind getrennte Ausführungen derselben fachlichen Fälle.

| Fall | Eingabe und Soll | Ist und Nachweis |
|---|---|---|
| B1 | Nach simuliertem Gebindekauf kein weiterer Kauf. | 11 Phiolen, 99.660 K, Skill 78, sieben Aktionen gedeckt. `advisor-*-goal` |
| B2 | Sieben bestätigte Einzelaktionen, danach Ende. | 85, Rest 11/1/4, 23 Elixiere, gespeichertes Ziel 85 und keine neue Anweisung. `goal` |
| B3 | Ein Versuch ohne Gewinn, Rest neu rechnen. | 17/7/5, 17 Produkte, 78, 7 Punkte offen, 5 sofort, 2 fehlen. `advisor-*-zero` |
| B4 | Dreierserie 77→78 mit 22/12/10 auf 19/9/7. Keine Einzelchance erfinden. | Nur Summe +1. Null, Mehrpunkt, Überschreiten, verspätete Meldungen und Abbruch geprüft. `phaseD-*`, `series-*`, `VerifySeries514C1`, `VerifyAttempts514C` |
| B5 | Zwei Phiolen reservieren und freigeben. | Vier frei, drei fehlen, nach Gebinde zwei frei und zwei reserviert. Aufheben stellt die Ausgangsrechnung wieder her. `zero` |
| B6 | Händler gegen Staffel, Teilmenge, Alter und Mischbezug. | Bei fünf Stück 5 K statt 20 K bei günstiger Tiefe, sonst 20 K. Mischbezug 22 K, kein mehrfacher Verbrauch. Veraltete Tiefe ausgeschlossen. `rulesF`, `VerifySkillPlan` |
| B7 | Yelmak, Historie, Rang, Stufe, Vorlage, Fraktion und einmalige Gebühr. | Belegter Erwerb vor dem Rezept. Fehlende Voraussetzungen sperren, kein doppeltes Entgelt. `Verify514B`, `Verify514B2`, `phaseD-*`, `rulesF` |
| B8 | Vorstufe, Teilbestand, Mehrfachausgabe und Rest. | Bestand und Produktion einmal verbraucht, nur Rest verwertbar, Zyklus terminiert. `rulesF`, `A-R-U-V` |
| B9 | Für 20 K Bedarf nur 19 bzw. genau 20 K verfügbar. | 1 bzw. 0 K fehlen, unabhängig von 35 K möglichem Erlös. Beim unmittelbar ungedeckten Schritt wird das Kapital geprüft. `zero` |
| B10 | Null und Lücke, Identität, Ausrüstung, Bindung, Variante, Markt und 50 gleiche Cache-Meldungen. | Ungeeignete Belege gesperrt. Je kaltem Sprachlauf eine Anfrage und eine wirksame Aktualisierung. `vendor-unit`, `cold-*`, `VerifySkillPlan` |
| B11 | Konstante 50 und 75 Prozent, Quantile 80/90/95, dann Aus. | 14 und 17/19/21 bzw. 9⅓ und 11/12/13. Keine reale Reserve, Änderung von Beobachtung oder Gutschrift. `scenario-*`, `zero`, `Verify514C` |
| B12 | Konflikte 2332/2334/2335 bei 78 offen halten. | Konflikte sichtbar, keine neue Skillchance oder Katalogkorrektur. `zero`, `phaseD-*` |
| B13 | Beruf, Modus, Ziel und Reiter schnell wechseln. | Nur letzter Stand sichtbar. Bearbeitete 86 überschreibt bestätigte 85 nicht. Ziel über getrennte Lua-Prozesse mit synthetischem Schlüssel erhalten. `advisor-*-seed/switch` |
| B14 | 1.000 Taschen- und 1.000 Geldereignisse, fremde Zauber, Ausblenden, erneutes Öffnen. | Keine Zusatzplanung wegen identischer Daten, keine ausstehenden Timer. `nine`, `zero`, `switch` |
| B15 | Begrenzung sowie Lücke mit finanzierbarem Teilweg. | Vollständiger Grundweg bleibt erhalten, Teilziel und Grenze bleiben sichtbar. Kein Optimum zugesagt. `rulesF`, `VerifyQuality514B2`, `D-regression`, `switch` |
| B16 | Keine Zahlung ohne Zuordnung. Gespeicherte Erlöse genau einmal. | Drei Prozesse 0 → 950 → 950 K. Gold, Tasche oder Auktionsstatus allein buchen nichts. `receipt-*`, `sales` |
| B17 | DE/EN, alle Reiter, fünf Strategien, Einrichtung und Überspringen, lange Namen. | Auswahl, Seiten und Bedienwege im Modell stabil. 640×480, 1024×768, 1920×1080, übliche und lange Texte. Je Sprache und Variante 180 Text-/Flächenpaare ohne Warnung mit Arial 12 als Näherung. Echte Forever-Schrift, Skalierung und Überlagerung offen. `layout-*`, `long-*`, `size`, `guide` |

Für jeden der fünf Modi erzwingt `VerifyRules514F.lua` eine begründete andere Wahl und einen Gleichstand in beiden Eingabereihenfolgen. Die [Prioritäten](PHASE514F_METHOD.md) gelten einschließlich der Absicherung bei fehlenden Daten.

## C · Wirtschaftliche Gegenrechnung

`Verify514E.lua` lief mit den bestehenden Eingaben und beiden entpackten Versionen. Das E.1-Ergebnis der ursprünglichen Reihe war vor der Änderung bytegleich mit der archivierten Ausgabe. `Economic514E.py` und `Compare514F.py` rechnen die zulässigen kleinen Kombinationen mit rationalen Zahlen unabhängig vom Lua-Solver. Zuerst wird die Finanzierbarkeitsklasse geprüft, dann der Aufwand. „Gleich“ meint gleiche Kosten bei gleicher Finanzierbarkeit. Die gewählte Reihenfolge kann abweichen.

| Seed und Teilmenge | Bewertbar / offen | E.1 → F Referenzminima | F besser / gleich / schlechter | Nur F / nur E.1 finanzierbar | Mittel F−E.1 / max. Betrag in K | Ø / größte Lücke F zum Minimum in K |
|---|---:|---:|---:|---:|---:|---:|
| 5141705 | 2.700 / 500 | 2.695 → 2.696 | 1 / 2.699 / 0 | 0 / 0 | −0,040926 / 110,5 | 0,073333 / 92 |
| 5141807 | 2.700 / 500 | 2.696 → 2.696 | 0 / 2.700 / 0 | 0 / 0 | 0 / 0 | 0,085926 / 131 |
| 5142409, neue kleine Fälle | 600 / 0 | 600 → 600 | 0 / 600 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| 5142409, Varianten von 3193 | 48 / 0 | 29 → 48 | 19 / 29 / 0 | 0 / 0 | −47,96875 / 219 | 0 / 0 |

Je Hauptreihe waren 2.500 kleine Modelle exakt und 196 der 200 begrenzten Modelle am Referenzminimum. Je 500 offene Modelle blieben ohne behaupteten Nettowert. Die 600 neuen Eingaben und 48 Permutationen haben geänderte IDs, Reihenfolgen bzw. Angebote und Kapital im Variantenblock. Für diesen Block gilt die tatsächlich geprüfte Zeilenzahl 648. Die feste Konsolenüberschrift `BATCH 3200` des älteren Läufers ist kein Zähler.

**E-03 · Fall 3193** — `5455554` mit −479,5 K und 165 K wird zu `5555555` mit −590 K und 135 K. 152 K Bruttoaufwand minus 742 K zulässige Modellverwertung. Die Differenz beträgt 110,5 K. Das entspricht dem gleich bewerteten D-Weg. Die erste Verdrängung lag auf Stufe fünf. Siehe `trace-E1` und [Suchentscheidung](PHASE514F_METHOD.md). Gegenüber den unter derselben Verwertungsregel nachgerechneten D-Wegen waren 673/663 günstiger, 1.862/1.863 gleich teuer und 0/0 teurer. 165/174 waren nur mit F finanzierbar, keine nur mit D. Das ist ein anderer Vergleich als F gegen E.1.

**F-03 · Verbleibende Abweichungen** — Alle liegen in begrenzten Fällen. Keine ist eine neue Verschlechterung gegenüber E.1. Die Fallnummer gilt nur zusammen mit dem Seed. Wegziffern sind Modellpositionen.

| Seed | Fall | F / günstigere Folge | Kapital F / Alternative / verfügbar in K | Mehrkosten F in K |
|---|---:|---|---:|---:|
| 5141705 | 3103 | 2222444 / 2223344 | 244 / 272 / 276 | 7 |
| 5141705 | 3148 | 4455544 / 4444455 | 201 / 201 / 213 | 92 |
| 5141705 | 3191 | 4122442 / 2444444 | 189 / 187 / 195 | 88 |
| 5141705 | 3199 | 2222224 / 1222224 | 239 / 260 / 264 | 11 |
| 5141807 | 3077 | 5223523 / 2222223 | 171 / 156 / 176 | 5 |
| 5141807 | 3092 | 2313323 / 1223355 | 271 / 286 / 313 | 89 |
| 5141807 | 3132 | 1122222 / 2233333 | 308 / 165 / 395 | 7 |
| 5141807 | 3144 | 2222241 / 1222244 | 168 / 187 / 187 | 131 |

Kleinste beobachtete Differenz bei 3077 mit sieben Schritten und −12 gegenüber −17 K. Die vollständige Aufzählung steht nur offline zur Verfügung. Die begrenzte Auswahl von Fortsetzungen garantiert kein Optimum. Es gab in den beiden Reihen keinen falschen Finanzierungsstatus und keine unberechtigte Optimalitätsaussage.

### Tatsächlich erneut ausgeführte Regressionen

- **Am entpackten F-Paket** liefen die bisherigen E-Fälle A–W über die vorhandenen Teilprüfungen für Wege, Verkauf, Sitzungen, Strategien und Einrichtung. Zusätzlich die E.1-Händler- und Wiederholungsfälle einschließlich W mit 5 K, kalt und warm. Der ältere synthetische W-Wert 35 je Stück bleibt eine getrennte Eingabe. Die lokale zusätzliche Routenprobe prüfte Wechsel, Kapital und Markttrennung. 600 Verkaufsfälle sowie drei getrennte Prozesse für den Zahlungseingang.
- **Am entpackten F-Paket** liefen 500 Pfadmodelle, 500 Chancenmodelle mit 1.500 Quantilvergleichen, 1.000 Herstellungsereignisse (603 Einzel-, 200 Aggregat-, 95 unklare und 102 Abbruchfälle), 2.000 stochastische Modelle (1.461 gelöst und übereinstimmend, 539 unerreichbar) und 38 native Kandidatenfälle plus Marktbeobachtung. Die dichte 100-Punkte-Probe erreichte zehnmal das gemeinsame Budget. Die stochastische Fortsetzung blieb begrenzt, der Grundweg erhalten. Älterer B-Vergleich mit größerem Referenzbudget 12/12 Ziele, 11/12 gleiche Kosten, größte Differenz 16 K. Kein Beleg für globale Optimalität.
- **Am Quellstand** liefen getrennt 545 Queue-, 165 Adapter-, 6 Scanplan-, 14 Profit- und 15 Auftragsfälle. **Unveränderter Spielerstand** vor den isolierten F-Änderungen unter Windows mit `tools/Test-CraftDeja.ps1 -Profile release -SkipBuild`. 805 bestanden, 0 Fehler, 0 übersprungen in 331 Dateien, 290,71 s. Kein neues Spielerpaket. Keine Gesamtsumme über sich überschneidende Gruppen. Der Index zählt nur die 38 Standardfälle.
- **Windows PowerShell 5.1.26100.9711** mit getrennten synthetischen Testpfaden. Aktuelle und ältere Sitzung, letzte abgeschlossene Sitzung, Archiv, identische Wiederverwendung und Ablehnung fehlender Eingaben. Bei neun Abschlüssen neun Detail- und neun Kompakteinträge, TXT 63.699 / 63.591 Bytes DE/EN. Bei 21 kalten Abschlüssen 16 detailliert und 21 kompakt. Bei 341 Abschlüssen 16 detailliert, 48 kompakte Einträge decken 62 Abschlüsse, 279 verdrängt, 82 Zusammenfassungen insgesamt. Keine erhöhte Obergrenze.
- **Nur früher live** wurden die oben genannten E.1-Werte beobachtet. Kein F-Clientlauf, keine echten Käufe, keine Herstellung, kein AH-Versand, keine echte Migration und keine Änderung von Spielerdaten. Modell- und Pakettests belegen weder ein tatsächliches Verkäufergebnis noch die Darstellung mit dem echten Clientfont.

## Laufzeit und Speicher

Windows Lua 5.1 mit `os.clock`, hier ca. 1 ms Auflösung. Gemessene Abschnitte enthalten Messaufwand. Summen kurzer und verschachtelter Intervalle sind grob. Ein Nullwert kann unter der Auflösung liegen. Dieselben sieben Kataloge und festen Preiseingaben, alle Modellrezepte erlernt, Skill 50 bei Ranggrenze 150, Abstände 10/25/50/100, fünf Strategien. Je Kombination ein Aufwärmlauf und drei Messungen. 140 Gruppen, 420 Messungen pro Version. Keine fehlende Gruppe. Diese Eingaben reichen nur bis 150. Die Prüfung umfasst keine unbekannten höheren Ränge. Gegenstände und Berufe außerhalb dieser sieben Messkataloge sind keine gemessenen Lastfälle.

| Messwert | E.1 | F |
|---|---:|---:|
| Vollständig / abgebrochen / Suchgrenze gemeldet | 420 / 0 / 420 | 420 / 0 / 420 |
| Expansionen / Itemlesevorgänge | 599.925 / 10.065 | 599.925 / 10.065 |
| Aktiv / gesamter Modellablauf in ms | 13.491 / 14.675 | 13.841 / 15.004 |
| Aktiv bei Abstand 10 / 25 / 50 / 100 in ms | 2.245 / 3.145 / 3.732 / 4.369 | 2.261 / 3.340 / 3.877 / 4.363 |
| Blöcke / Fortsetzungstimer | 7.238 / 6.818 | 7.381 / 6.961 |
| Block P50 / P95 / P99 / Maximum in ms | 2 / 2 / 3 / 6 | 2 / 2 / 3 / 8 |
| Lua-Heap vor / am Ende / nach GC, Mittel in KiB | 9.474,66 / 15.661,97 / 9.173,19 | 9.510,06 / 15.721,36 / 9.208,64 |
| Mittlere Protokollnutzlast in Bytes | 4.494,60 | 4.722,96 |
| Nachlauf inkl. Anzeige / darin Journal in ms | 211 / 54 | 203 / 59 |
| Modellpreiszugriff / Projektion / Policy in ms | 8 / entfällt / 30 | 15 / 2 / 35 |

Der Gesamtaufwand stieg im Hauptlauf aktiv um 350 ms bzw. 2,59 %, durchschnittlich 0,83 ms je Plan. Nach GC blieben im Prozess durchschnittlich 35,45 KiB mehr. Das sind Vergleichswerte des gesamten Modellheaps, keine exakte Speicherzurechnung. Die Protokollnutzlast misst die übergebenen Plan- und Kompakttexte vor Serialisierung. Ein Initialaufruf pro Messung kommt zu den Fortsetzungen. Es blieb kein Timer ausstehend. Die Gesamtzeit enthält den Testtreiber, keine echten Framepausen. API-Ersatz, Policy, Projektion und Journal sind Teilmengen. Für Suche und Verwertung liegt keine trennscharfe CPU-Messung vor.

`PERFORMANCE.tsv` enthält alle Gruppen für 171, 164, 165, 197, 202, 185 und 333. Die Einzelprotokolle und `SLOW-*.tsv` dokumentieren Spitzen und die gemessene Stelle der Unterbrechung. Die erste Messung ergab bei 185/25/profit einen um 31 ms höheren Median. Bei umgekehrter Versionsfolge und 160 Messungen je Stand für 165/185 und Abstand 25/50 ergaben sich 6.197 ms F gegenüber 6.251 ms E.1, Spitze 18 gegenüber 17 ms. Der genannte Gruppenmedian lag bei 36,5 gegenüber 34 ms. Die 18 ms traten bei 185/50/value auf. Der Stack bei der Rückgabe in `SkillPaths.lua` identifiziert keinen alleinigen Verursacher.

Isoliert 185/50/value in Reihenfolge E.1/F/F/E.1, je 40 Messungen. Mediane 40 / 40 / 43,5 / 40,5 ms, maximaler Einzelblock jeweils 3 ms. Der große Ausreißer wiederholte sich dort nicht. Die früheren Spitzen von 30 ms bleiben ungeklärt. GC und Systemlast sind mögliche Einflüsse ohne Kausalnachweis. Keine Erweiterung des Zeitbudgets, kein Eingriff in die Speicherbereinigung des Addons und keine FPS-Zusage.

## Ein gemeinsamer passiver Test nach gesonderter Freigabe

1. Nach separat gesicherter Installation bei Alchimie 78/150 das eigene Berufsfenster öffnen. Ziel 85 kontrollieren. Die Anzeige bei ausgewähltem Manatrank mit Übersicht und fünf Reitern vergleichen. Ohne belastbare Clientbestätigung genügt „gedeckt, prüfen“. Keine Schaltfläche für Herstellung oder Scan betätigen.
2. Mit unverändertem Bestand die vier Wechsel von Wert über Zahlung, sichere Farben und wenige Aktionen bis Gewinn durchführen. Bei 18/8/6 müssen im Modell 7 Versuche, 6 gedeckte und 1 fehlende Phiole erscheinen. Es gibt keine gesicherte Skillchance.
3. Kor'geld nur öffnen. Aktive Konditionen prüfen, einmal manuell neu berechnen und den Händler schließen. Bei identischen Preisen gelten 20 K vorab, 4 Rest, 35 K möglicher Erlös und 80 K Altware separat. Bei abweichenden Daten die tatsächlichen Werte festhalten. Kein Kauf, Verkauf, Lernen oder Scan.
4. Zurück zu Wert. Spiel regulär schließen und die vorhandene Exportfunktion einmal nutzen. Auslöser, Planversion, Aktion, Cacheverhalten, Auslassungen, Blockzeiten und null AH-Sendungen prüfen. Kein künstliches Leeren des Caches. Falls die Daten warm bleiben, bleibt der kalte Live-Pfad offen.
