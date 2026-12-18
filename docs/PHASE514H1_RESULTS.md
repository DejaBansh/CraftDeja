# Phase 5.14H.1 · Lokaler Prüfbericht vom 18.12.2026

**Vollständig offline geprüft für den passiven Kandidaten.** Der Nachweis ist auf die beschriebenen Eingaben und Modelle begrenzt. Keine Live-Abnahme, keine Installation, keine allgemeine Freigabe von 71542. [Methode und Befehle](PHASE514H1_METHOD.md) · [API-Matrix](PHASE514H1_MATRIX.md) · [Übergabe](PHASE514H1_HANDOVER.md).

## Fehlernachweis

H lehnt beim alleinigen Wechsel der Buildnummer vier gültig modellierte Pfade ab. Die Ursache sind die lokalen Freigabevergleiche. Eine Änderung der untersuchten Blizzard-Signaturen ist nicht belegt. Bei 71542 hat H.1 eine engere Freigabe als bei 71427.

| Eingabe | Markt | Besuch | Wert | Versuch ohne Punkt | AH-Transport im Code |
|---|---|---|---|---|---|
| H und H.1 auf 71346 | Forever/3/Normal/Horde | context | unsupported_build | unclear / unverified_build | Altpfad |
| H und H.1 auf 71427 | gleicher Markt | visit | accepted | unchanged / cast_bags_stable | Altpfad |
| H auf 71542 | unsupported_client | context | unsupported_build | unclear / unverified_build | gesperrt |
| H.1 auf 71542 | gleicher Markt | visit | accepted | unchanged / cast_bags_stable | gesperrt |
| H.1 auf 70000 oder 71543 | unsupported_client | context | unsupported_build | unclear / unverified_build | gesperrt |

Die Spalte Besuch setzt den jeweils richtigen, aktuell geöffneten NPC voraus. Kor'geld 3348 bietet synthetisch fünf Phiolen für 20 Kupfer. Yelmak 3347 liefert im Modell 17 Angebote. Schwarzmaulöl 7836 ist bei 78 unter der erforderlichen 80. Die 250 Kupfer des Testdatensatzes sind keine neue Gebührenbestätigung. Öffnen und Schließen allein erzeugen weder Erwerb noch Zahlung. Historische Daten führen zu keiner aktuellen Zusage. Gebindewechsel, Fremdwährung, gefilterte oder fehlende Angaben, falsche Besitzer, andere Märkte, NPC-Wechsel, Ablauf und Konflikte bleiben getrennt. Nur eine konsistente Kombination aus Besuch, Bestands- und Geldänderung kann einen plausiblen Kauf begründen. Es gibt keine gesicherte Händler-Transaktions-ID.

## Zustand D und Persistenz

Zwei synthetische Neuladungen prüfen die Trennung von 71427 und 71542. Die alten 0/2 bleiben im historischen Speicher unter ihrem Build. Auf 71542 erscheinen sie nicht als aktuelle Stichprobe. Kein rückwirkendes Buchen eines Gebindes. Weder das Ziel 85 noch Favorit, Verlauf, Reservierungsbezug oder alte Bilanz werden zu einer neuen Messung. Die alte Bilanz bleibt im alten Kontext bei 950, die neue beginnt bei 0. Unmarkierte oder fremde Archivpreise sind gesperrt. Die Probe belegt Tabellenverhalten und separate synthetische Persistenzläufe, keine echte Spielmigration.

Direkteinstieg D mit 78/150, 99.660 Kupfer und 17/7/10 Materialien sowie 17 alten Elixieren. Rezept 7183 ergibt 5997. Ein Punkt je Aktion ist eine Modellannahme. Sieben Aktionen sind aus der Tasche möglich, Reserve 10/0/3. Ein weiterer Versuch würde eine Friedensblume erfordern.

| Annahme | Versuche | Fehlende Silberblätter / Friedensblumen / Phiolen | Gebinde, Zahlung und Rest nur bei aktuellem Angebot |
|---|---:|---|---|
| Minimum | 7 | 0 / 0 / 0 | 0, 0 Kupfer, 3 Phiolen |
| Hypothetisch 50 %, P95 | 21 | 4 / 14 / 11 | 3, 60 Kupfer, 4 Phiolen |
| Hypothetisch 75 %, P95 | 13 | 0 / 6 / 3 | 1, 20 Kupfer, 2 Phiolen |

Das sind nur die Phiolenbeträge. Offene Kräuterpreise werden nicht mit null angesetzt. Ausschalten stellt die reale Planung wieder her. Beim passenden synthetischen Versuch mit 0 oder +1 zählt genau der Startskill 78. Doppelte und verspätete Ereignisse, Abbruch, falsches Rezept, Mehrfachproduktion, gemischte Serien und fehlende Belege wurden separat geprüft.

## Durchgeführte Prüfungen

Erneut ausgeführt. Die Testgruppen überschneiden sich, daher keine Gesamtsumme. Prüferfehler aus den Vorläufen sind unten dokumentiert.

| Gruppe | Endbefund |
|---|---|
| Test-514H1.ps1 | 73 bestanden, 0 fehlgeschlagen, 0 übersprungen, 0 blockiert. Rotvergleich gegen H, grün gegen H.1, acht TOC-Läufe über vier Builds in zwei Sprachen. Direkte Startkommandos einschließlich Replikation gesperrt. Keine Spielaktionen oder zusätzlichen AH-Sendungen in der passiven Bedienung |
| Windows-Spielerprüfung | 805 bestanden, 0 fehlgeschlagen, 0 übersprungen in 331 Dateien, 289,39 s. Acht W1003 und eine W1034 als Hinweise. Getrennter Projektlauf vor den isolierten Änderungen. Kein Ersatz für die Kandidatentests |
| H-Matrix am entpackten H.1 | Standard 38, Watch, Queue 545, Forever-Adapter 165, Scanplaner 6, Profit 14 und Auftrag 15 bestanden. Darunter 128 Zeilen, Teilabschluss, Fremdverkehr, Nachlauf, Besitzerwechsel, Fristen und Rückbau. Aktive Pfade ausschließlich gegen Modelladapter |
| Herstellung, Verkauf und Planung | H-Replays, frühere Zugangs-, Inventar-, Rang-, Serien-, Händler- und Strategietests, A–W, 2.000 stochastische Modelle, 1.000 Ereignisszenarien, 600 Verkaufsverläufe und getrennte Prozessfolge 0 → 950 → 950 bestanden |
| Ansicht und Export | DE/EN, lange Texte, Titelziehen, Rechtsklick, Position, Größen und fünf Strategien im UI-Modell. CDJS aus synthetischen Daten unter Windows PowerShell 5.1, Altformat, Archiv, letzte Sitzung, Wiederholung, fehlende Eingabe, 9/21/341 Pläne. Bei 4.092 Blöcken blieb die eingespeiste 30-ms-Spitze erhalten |
| Alte Paketpfade | Review 34633cc, Activation de5c296, Phase 3 b4c9037 und Phase 4 b2b76f2 paarweise mit H-Bauskript verglichen, identische ZIPs im selben Werkzeug. Historisches review.4 unter PowerShell 5.1 mit SHA-256 32D1F4056FF6C17E3BBFE8CF2050E48F53382FBA737543EB3DB4B76FCFE96A07 reproduziert |

Kein verbliebener Fehler oder übersprungener Pflichtblock in der ausgeführten Offline-Matrix. Sperren im Negativtest sind erwartete Ergebnisse. Live-Tests und die aktive AH-Freigabe sind ausgeschlossen. Reale Persistenz, Bildschirmdarstellung und Ereigniszeiten sind offen.

Die älteren Einzelprüfer luden teilweise nur isolierte Module und meldeten dadurch fehlendes clientBuild. Die Prüfer laden jetzt Market.lua wie die TOC und setzen bei Bedarf explizite synthetische Clientrückgaben. Ein früherer positiver Preisfall in VerifySkillPlan hatte keine Buildherkunft. Die positive Probe besitzt jetzt eine, Gegenproben mit fehlender und fremder Kennung bleiben gesperrt. Der abgebrochene Matrixlauf wurde ab dem betroffenen Prüfer erneut bis COMPLETE ausgeführt. Auch die neuen Testhilfen trennen Versuchsdaten, nutzen den tatsächlichen Verlaufsschlüssel und lesen UTF-8. Keine Abschwächung der fachlichen Sollwerte und keine Paketänderung nach dem Buildcommit.

## Suchqualität und bekannte Grenzen

Die Farbvergleiche mit 150 Fällen je Sprache liefern auf 71427 und 71542 identische Modellzeilen. Die früheren Client-/Katalogabweichungen 2332 Gelb/Grün und 2334 sowie 2335 Orange/Gelb bleiben offen. 7183 bleibt Grün/Grün. Keine Schwellenänderung und keine abgeleiteten Chancen.

Seeds 5141705 und 5141807 ergeben je 3.200 Modelle mit 500 offenen Bewertungen und 2.696 von 2.700 Referenzminima. Acht Abweichungen zwischen 5 und 131 Kupfer bleiben bestehen. Die 600 Zusatzmodelle und 48 Varianten erreichen ihre Referenz. Fall 3193 bleibt bei 5555555, −590 Kupfer netto und 135 Kupfer Startkapital. Keine neue Abweichung gegenüber G im Paarvergleich. Keine Optimalitätsgarantie.

## Zeit und Speicher

Je Konfiguration ein separater Kaltzyklus außerhalb der Statistik, dann 100 identische synthetische Lehrerzyklen unter Lua 5.1.5. Pro Zyklus Öffnen, unveränderte Aktualisierung, Schließen. Je 17 modellierte Angebote. Wege, Alternativen, Gebühren, Aufrufzahlen und Expansionen stimmen überein. Werte in ms als Median / P95 / P99 / Maximum. Median der sortierten Mitte, Perzentile nach aufgerundetem Rang. Modelluhr mit etwa 1 ms Auflösung. Der Wert 0 kann unterhalb der Auflösung liegen.

| Paket und Build | Öffnen gesamt | Solver beim Öffnen | Längster Block je Öffnung | Unverändertes Update gesamt | Schließen gesamt | Lua-Heap nach GC Median / Spitze KiB |
|---|---|---|---|---|---|---|
| H 71427 | 32/35/41/49 | 30/34/40/48 | 2/3/3/3 | 0/1/1/1 | 3/4/4/4 | 6982/6986 |
| H.1 71427 | 32/35/38/41 | 30,5/34/36/39 | 2/3/4/4 | 0/1/1/2 | 3/3/4/4 | 6987/6991 |
| H.1 71542 | 32/34/35/36 | 31/32/34/34 | 3/3/3/4 | 0/1/1/1 | 3/4/4/4 | 6987/6991 |

Keine Solverstarts bei unverändertem Update, keine offenen Timer und keine AH-Sendungen am Ende der Ereignisse. Laufender Spielleerlauf wurde nicht gemessen. Der Heap enthält die Testumgebung. Die kleine Differenz und die kürzeren Spitzen sind kein belastbarer Geschwindigkeitsgewinn.

H.1 in der großen Vergleichsreihe mit 420 vollständigen, suchbegrenzten Plänen und 599.925 Expansionen. Aktiv 12.230 ms gesamt, 29,119 ms im Mittel, 30/45/50/63 je Plan. 6.741 Blöcke mit 2/2/3/4 ms und 0 über 8 ms. Heap nach GC 9.355/10.131 KiB Median/Maximum. Fokus Verzauberkunst 120 Pläne, 150.000 Expansionen, 18/20/26/33 ms aktiv, maximal 3 ms pro Block. Keine offenen Timer oder AH-Sendungen. Unverändert Breite 6, gemeinsam 1.600 Expansionen, 128 Fortsetzungen, 600 Blöcke, 0,7 s aktiv, 1,3 ms kooperatives Ziel. Die früheren Live-Spitzen bis 30 ms bleiben ungeklärt.
