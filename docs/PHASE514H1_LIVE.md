# Phase 5.14H.1 · Live-Abnahme auf Forever 71542

18.12.2026 · **Im geprüften Umfang bestanden.** H1-LIVE-01 umfasst die beobachteten passiven Abläufe und den Neustart. H1-CAST-01 umfasst vier manuelle Einzelherstellungen, drei ohne und eine mit Skillpunkt. Die hierfür später separat erteilte Freigabe ist ausgeschöpft. H1-AH-01 bleibt offen.

## Getesteter Stand und Nachweise

- Isoliertes Testaddon `1.0.0-phase5.14H.1` auf Forever 1.60.1.71542, Interface 16001, Projektkennungen 18/18. Der Spieler bestätigte die Clientidentität. Die Exporte weisen Addonversion und Build aus. Laut privatem Installationsnachweis erfolgte der direkte Wechsel von G auf H.1 unter Auslassung von H mit neuer Sicherung 34/34 und Installationsvergleich 29/29.
- Build `457ee93c8597249c209af66ca214969bb1c20222`, technische Übergabe `fa8c1a2ced880213b1b33eef667eed873d456c56`. Alle 41 Git-Eingaben im [Paketmanifest](evidence/forever-phase5-14h1.json) stimmen an beiden Ständen überein. Das Manifest wurde mit der Übergabe eingecheckt.
- ZIP-SHA-256 `2114E8CA1C05646B3352D2D9ADF9FDADCA3D3C8040160613CFCD0F2E4F694D2E`
- Manifest-SHA-256 `5F0488A1601BD802A3527BECBE928B8C6FEEA959100E888A5C8B2F0A82E4D35E`

Die [Übergabe](PHASE514H1_HANDOVER.md), [Methode](PHASE514H1_METHOD.md), [Offline-Ergebnisse](PHASE514H1_RESULTS.md) und [API-Matrix](PHASE514H1_MATRIX.md) beschreiben den früheren Prüfstand. Für diesen Abschluss wurden die vier lokalen Originalexporte byteweise über ihre freigegebenen SHA-256-Werte zugeordnet. Jeder Export enthält eine regulär abgeschlossene Sitzung. START und END, Zeitfenster ohne Überlappung, Planstarts, kompakte Ergebnisse, erhaltene Details und Herstellungsereignisse wurden gegeneinander geprüft. A bis D bezeichnen hier Sitzungen. Sichtbefunde stammen aus der Rückmeldung des Spielers. Es gab keinen neuen Lauf.

## Sitzungsabgleich

| Fall | Dauer | Gestartet / fertig / abgebrochen | Messblöcke | Max. Block ms | Max. UI-Aufruf ms | Kompakt / Detail | Ausgelassene Planzeilen |
|---|---:|---:|---:|---:|---:|---:|---:|
| A · passiv | 953 s | 22 / 19 / 3 | 405 | 2,5740 | 0,785 | 19 / 16 | 233 |
| B · Neustart | 130 s | 2 / 2 / 0 | 8 | 1,4439 | 0,611 | 2 / 2 | 0 |
| C · erster Einzelversuch | 130 s | 3 / 3 / 0 | 10 | 1,3434 | 0,327 | 3 / 3 | 0 |
| D · weitere Einzelversuche | 208 s | 5 / 5 / 0 | 19 | 1,8749 | 0,456 | 5 / 5 | 0 |
| Gesamt bzw. Maximum | 1.421 s | 32 / 29 / 3 | 442 | 2,5740 | 0,785 | 29 / 26 | 233 |

Soll und Ist stimmen bei allen Sitzungswerten überein. Keine Planung schlug fehl. In A ergeben 336 Blöcke abgeschlossener Planungen plus 16, 21 und 32 Blöcke der drei abgebrochenen Strategiewechsel genau 405 Messblöcke. Drei Rotationen in [SkillAccess.lua](../tools/forever-ah-phase2/SkillAccess.lua) erklären die 233 fehlenden Detailzeilen. Die drei ältesten Pläne sind nur kompakt nachvollziehbar. Kein Messblock überschritt 8 ms. Die Werte erfassen einzelne Planungsabschnitte. Gesamtlast und garantierte FPS lassen sich daraus nicht ableiten. Laut Spieler keine wahrnehmbaren Ruckler. Frühere Spitzen bis 30 ms traten hier nicht erneut auf, ihre Ursache bleibt offen.

## A und B · Planung, Zugang und Neustart

**Grundweg.** Alchimie 78/150, Ziel 85, 17 Silberblatt, 7 Friedensblumen, 10 Leere Phiolen, 17 vorhandene Elixiere und 99.660 Kupfer. Bei einem angenommenen Punkt je Aktion sind sieben sofort möglich. In der genannten Materialreihenfolge bleiben 10/0/3. Nach dem Neustart stimmen Ziel, Bestand und Geld überein. Der Spieler bestätigte das Ziehen über die Titelschrift, das Zurücksetzen und die Fensterposition nach Neustart.

**Simulation unter „Vergleich“.** Für sieben Punkte wurde unabhängig die kleinste Versuchszahl mit mindestens 95 % Wahrscheinlichkeit für mindestens sieben Erfolge im jeweiligen hypothetischen Binomialmodell nachgerechnet. Die Planzeilen stimmen mit der Rechnung überein.

| Annahme | P95-Versuche | Fehlmengen | Kor'geld #3348 bei geöffnetem Händler | Restphiolen |
|---|---:|---:|---|---:|
| 50 % | 21 | 4/14/11 | 3 × 5 für 60 Kupfer | 4 |
| 75 % | 13 | 0/6/3 | 1 × 5 für 20 Kupfer | 2 |

Nach Schließen blieb die aktuelle Zahlung im geprüften 75-%-Fall offen. Kein Kauf. Bestand und Bilanz blieben durch die Simulation unverändert. Im Grundweg sind sieben Materialsätze zu 21 Kupfer zusammen 147 Kupfer wert. Sieben geplante Elixiere zu 5 Kupfer ergeben 35 Kupfer. Gegenüber dem direkten Händlerverkauf der Materialien beträgt der Nachteil 112 Kupfer. Kein Zahlungseingang belegt.

**Lehrer.** Yelmak #3347 zeigte zweimal je 17 Angebote. Schwarzmaulöl verlangt 80 und war bei 78 gesperrt. Der Export weist die Alternative mit Rezept 2329 und 50 Kupfer Lerngebühr aus. Laut Sichtprüfung bestand sie aus zwei Elixieren der schwachen Stärke und fünf Elixieren der schwachen Verteidigung. Nach Schließen erschien wieder ein schwacher Manatrank mit sechs Verteidigungselixieren. Diese Aufteilung ist ein Sichtbefund. Die exportierten Grundwegschritte zeigen sieben Aktionen mit 7183. Kein Lernen. B enthält beide NPCs als historische Besuche ohne bestätigten aktuellen Zugang.

## C und D · Einzelherstellungen und Restplanung

Vier eindeutige Vorgänge für Beruf 171, Rezept 7183, Produkt 5997, grün, je ein Stück. Jeder Versuch hat eine stabile Zuordnung, `stat=true` und genau eine abgeschlossene Einzelserie. Die Materialdifferenzen entsprechen jeweils einem Stück pro Zutat. Der Projektbeginn stimmt über C und D überein. Der Zähler läuft in D von eins bis vier.

| Stand | Skill | Projektaktionen | Restaktionen bei +1 | Sofort möglich | Fehlende Friedensblumen |
|---|---|---:|---:|---:|---:|
| C nach Versuch 1 und D beim Öffnen | 78 → 78 | 1 | 7 | 6 | 1 |
| D nach Versuch 2 | 78 → 78 | 2 | 7 | 5 | 2 |
| D nach Versuch 3 | 78 → 78 | 3 | 7 | 4 | 3 |
| D nach Versuch 4 | 78 → 79 | 4 | 6 | 3 | 3 |

[SkillAttempts.lua](../tools/forever-ah-phase2/SkillAttempts.lua#L90-L101) schützt den Abschluss gegen Doppelbuchung und verwendet `t.before` für den Statistikschlüssel. Der Punkt gehört damit zum Startskill 78. [SkillView.lua](../tools/forever-ah-phase2/SkillView.lua#L1598-L1610) prüft den aktualisierten Berufsstand vor der Restplanung. Auf jeden Vorgang folgte genau eine Neuberechnung mit `craft_stable`. Beim letzten Versuch gab es drei verzögerte Taschenmeldungen, eine Buchung und einen Punkt. Danach erfolgte keine weitere Herstellung.

**Neue Testreferenz.** Alchimie 79/150, Ziel 85. Aus 17/7/10 wurden 13/3/6. Die 21 Elixiere bestehen aus 17 Altbestand und vier neuen. Geld unverändert 99.660 Kupfer. Für sechs angenommene Restaktionen fehlen drei Friedensblumen. Drei Aktionen sind sofort möglich, die rechnerische Reserve beträgt 7/0/0. Vier ausgeführte plus sechs angenommene Aktionen gegenüber ursprünglich sieben ergeben +3 Aktionen Planabweichung. Keine Gewinnzusage.

## Grenzen und Entscheidung

- 1/4 ist der beobachtete Anteil bei Startskill 78. Bei 79 liegt keine neue Probe vor. Keine Skillprognose. Keine erkennbare Vermischung mit den alten 0/2 aus 71427. Deren vollständiger Fortbestand ist aus diesen Exporten allein nicht belegbar. Die früheren synthetischen Neuladungen prüfen lediglich das Modell.
- Null native AH-Sendungen in allen vier Sitzungen. [Market.lua](../tools/forever-ah-phase2/Market.lua#L32-L45) erteilt 71542 keine Transportberechtigung. [Client.lua](../tools/forever-ah-phase2/CraftDejaForeverAHPhaseTwo/Client.lua#L793) prüft sie vor aktiven Befehlen. Die Projektleitung kann eine gesonderte Prüfung der aktiven Unterstützung erwägen.
- [Offene Punkte](OPEN_ITEMS.md) bleiben Serienherstellung, vollständige Cache-, Strategie- und Sprachabdeckung, Zahlungs- und Verkaufszuordnung, drei Farbkonflikte und acht wirtschaftliche Modellabweichungen. Die Unteransicht „Quellen und Konflikte“ und das Auffinden der Simulation unter „Vergleich“ bleiben Bedienbeobachtungen.
- Keine Freigabe für weitere Versuche, aktive AH-Nutzung, produktive Preisverwendung oder Folgeentwicklung.
