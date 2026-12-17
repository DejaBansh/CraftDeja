# 5.14D · Entwurfsentscheidung vor Umsetzung

## Livebasis und Datenqualität

Anonymisierte Befunde aus den fünf lokalen TXT-Exporten am 17.12.2026, Forever 1.60.1 / 71427 / 16001. Die Dateien bleiben privat. Herstellung 7183, Ausgabe 5997, Materialreihenfolge 765, 2447, 3371.

|Export (Uhr)|Skill|Aktionen|Vorher → nachher|Aussage|
|---|---|---:|---|---|
|01:58:38 C|75|0|26/16/4|Ausgangsplanung vor Herstellung|
|02:04:49 C|75→76|1|26/16/4 → 25/15/3|Einzelversuch mit Punkt|
|02:09:02 C|76→77|3|25/15/3 → 22/12/0|überlappende Serie, Zwischenplanung mit 23/13/0 inkonsistent, Ziel +10 sprang auf 86|
|03:17:28 C.1|77→78|3|22/12/10 → 19/9/7|Drei Erfolge, ein Punkt nur aggregiert. 12 zurückgehaltene Pläne, eine Neuberechnung, 7,709 ms aktive Planung|
|03:21:37 C.1|78→78|1|19/9/7 → 18/8/6|Einzelerfolg ohne Punkt, eine Neuberechnung, 9,384 ms|

Die Aufteilung der C-Läufe wird im Replay zusätzlich gegen die lokalen Belege geprüft. Zwei gesondert berichtete Käufe bei Kor'geld (3348), je fünf für 20 Kupfer, erklären 0→5→10 und 99720→99700→99680. Kein rekonstruierter Einzelzeitpunkt aus dem Verbindungsabbruch. Null eigene AH-Sendungen. C.1 ist für die beobachtete Bestandsstabilisierung, Serienabgrenzung und den Nullgewinn bestätigt. Acht Aktionen und drei Punkte sind keine austauschbaren Bernoulli-Versuche. Keine Umdeutung des Serienaggregats in Einzelproben.

Bei 75, 76, 77 und 78 sind 2332 gelb statt grün (40/55/70/110), 2334 orange statt gelb (50/65/80/120) und 2335 orange statt gelb (60/75/90/130). Identität über Spell-ID, alle drei nicht erlernt, canSkillUp wahr, numSkillUps 1, gemeldeter Bonus 0. Die Grenzen im Katalog erklären die Katalogfarbe. Eine einzelne inklusive Grenze erklärt diese Abweichung über vier Stufen nicht. Rang, alternative Daten, Anzeige ungelernter Rezepte oder Modifikatoren sind ohne kontrollierte Vergleichsbeobachtung nicht kausal trennbar. Keine Änderung der Stammdaten. Aktuelle Clientfarbe zur Anzeige, kein Erwerbsbeleg, keine Hochrechnung bei Konflikt.

## Quellen und Freigabe

Archivierte Blizzard-UI 71427, TradeSkillUITypesDocumentation und Blizzard_ProfessionsRecipeList sowie lokale SkillData/SkillAttempts. relativeDifficulty ist eine optionale Klasse, canSkillUp eine Möglichkeit, numSkillUps eine Schrittangabe. requiredSkillRank ist eine Voraussetzung. Weder skillModifier noch sichtbare Bonuswerte belegen eine Umrechnung in eine Wahrscheinlichkeit. Ausrüstung, Talente, temporäre Einflüsse, Rang, Beruf und Lernstatus können die Vergleichbarkeit begrenzen. Keine Übertragung zwischen Berufen oder Builds.

- [MetaBot](https://metabot.gg/en/wow-forever/methodology) beschreibt für 71346 eine an Classic orientierte Interpolation von Gelb bis Grau.
- [SkillUp Forever](https://github.com/BenYtt/wow-forever-addons/blob/main/SkillUpForever/README.md) dokumentiert eine übertragene Kalkulationsheuristik. [METAMMO](https://metammo.com/wow-forever/professions) liefert Routenschätzungen auch für 71427. Keine verifizierte Serverregel daraus.
- [Spielerbeobachtungen](https://www.reddit.com/r/wowforever/comments/1x6e67g/have_they_raised_profession_levelling_rates_in/) sind Einzelberichte mit möglichen Talenteinflüssen, keine kontrollierte Serie.
- Fachlicher Hintergrund [Bertsekas und Tsitsiklis](https://www.mit.edu/~jnt/Papers/J034-91-berts-SSP.pdf), [Bertsekas und Yu](https://web.mit.edu/dimitrib/www/SSP_Weak_Conditions.pdf). Nur methodische Referenzen, kein Fremdcode, keine Übernahme fremder Tabellen oder Spielassets. Rechte und jeweilige Nutzungsbedingungen verbleiben bei den Quellen. Eigener Lua-Code unter Projektlizenz.

A benötigt eine verifizierte build- und kontextgebundene Regel, B zusätzlich geprüfte vergleichbare Stichproben, Unsicherheitsgrenzen und methodische Freigabe. Derzeit ist keine A/B-Quelle qualifiziert. C ist ausdrücklich gewählte Modellrechnung. D bleibt unbekannt. Die bisherige Ein-Punkt-Rechnung bleibt vollständig verfügbar.

## Verfahrenswahl

|Verfahren|Korrektheit bei Gebühren, Vorräten, Wechseln und Sprüngen|Nullgewinn|Zeit und Speicher, Lua und Erklärung|
|---|---|---|---|
|Rückwärts-DP nur über Skill|nur bei zustandslosen linearen Kosten|identische Schleife analytisch|billig und einfach, verliert Reste|
|Rekursive Erwartungsrechnung|vollständiger Zustand nötig|Rekursion kann zyklisch sein|teure Wiederholung, schwer zu begrenzen|
|Vollständiges SSP als MDP|vollständige Zustände und zulässige Aktionen|Bellman auch bei Packzyklen|Zustandsexplosion und unbeschränkte Iteration für den Client ungeeignet|
|Beam oder dominante Teilpfade|heuristisch, teure Freischaltungen können fehlen|ohne Zukunftswert verzerrt|kompakt, keine globale Zusage|
|Gewählt, begrenzter SSP-Graph und lokale DP|Entscheidung vor Zufall, Erwerb und Deckung auf jedem Ast|identische Selbstkante eliminieren, übrige Nullübergänge iterieren|nur erreichbare Zustände, feste Schranken, erklärbare Aktion und Rückfall|

Zuerst die geschützte B/C.1-Planung. Nur aus dem verbleibenden Budget einen unabhängigen Entscheidungsgraphen im selben Auftrag erzeugen. Gemeinsame Zugangs-, Material-, Preis- und Rangprüfung. Gleichheit nur bei gleichem Skill und identischer wirtschaftlich relevanter Bilanz. Keine Dominanz allein wegen Startgebühr. Jeder Übergang bucht den Versuch vor Auswertung der Punkte. Bei gleichem Zustand Selbstanteil algebraisch entfernen. Innerhalb einer Stufe ist die Restmasse für Nullfortschritt kleiner als eins. Unzulässige oder nicht sicher abschließbare Aktionen entfernen. Konvergenz und Arbeit begrenzen. Keine Behauptung globaler Optimalität bei Beschränkung.

Reserven durch Vorwärtsrechnung mit gemeinsamen Pfaden, nie durch Multiplikation marginaler Quantile. Quantile der Aktionen minimal, Materialhülle konservativ. Nicht aufgelöste Masse getrennt. Für Vergleiche kleiner Modelle vorab Toleranz 1e-7 absolut für Kupfer und Erwartungen, 1e-9 für Wahrscheinlichkeiten bei kurzen Pfaden mit binären Anteilen. Beides liegt deutlich unter einem Kupfer bzw. der Anzeigeauflösung. Exakte Entscheidungs- und Ganzzahlvergleiche außerhalb numerischer Gleichstände.
