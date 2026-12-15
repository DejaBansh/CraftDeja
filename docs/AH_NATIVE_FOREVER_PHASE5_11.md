# CraftDeja 4.x · Phase 5.11 · 15.12.2026

**1.0.0-phase5.11 ist als isolierter Test installiert.** Die Live-Abnahme steht aus. [Bedienung, Installation und Rückkehr](PHASE511_LIVE.md) · [Manifest](evidence/forever-phase5-11.json) · [Prüfergebnisse](evidence/forever-phase5-11-tests.txt).

## Orientierung im Spiel

CDJ unter der Minikarte oder `/cdj-ahphasefive` öffnet die Übersicht. Oben stehen Markt, Alter des Vollscans, lokal bekannte Wartezeit und der nächste Schritt. Darunter folgen Beruf, gewähltes Ziel, Gruppe und Scanfortschritt. „Beruf & Rezept wählen“ öffnet die Lernliste. „Ergebnisse anzeigen“ zeigt die persönliche Kalkulation mit Taschen, Einkauf und Maximalmenge. „Favoriten & Gruppen“ verwaltet Ziele. „Markt & Verlauf“ zeigt die aktive Auswahl. „Archiv“ bleibt auch ohne frische Übersicht für denselben auflösbaren Markt lesbar. Keine Navigation startet einen Scan.

Das Berufsleveling hat Vorrang. Die Marktdaten bleiben eine optionale, diagnostische Quelle. Eine künftige Verbindung zum Skillpfad kann dieselben Identitäten und Kostenmodelle verwenden, ohne die Diagrammansicht aufzurufen. Die Designentscheidung vom 15.12. hebt die alte Stilvorgabe auf. Vorhandenes Bildmaterial bleibt erhalten.

## Basis und Herkunft

- Vorgaben von development `e040dad3498f0b322ecb4967c98cdd7f8d06283a`. Die 3.9-Quellen wurden nicht übernommen.
- Technische Basis lokal `9f6edc22fdd0a95dc7df68b2134fa5384c6d01bb`. Die Bäume für tools, tests und src stimmen mit `09d5ccb55cfaceed93923b22f834fafa47538310` überein. Eigener Sicherungszweig `codex/craftdeja-4x-phase511` auf diesem öffentlichen Elterncommit. Die private Entwicklungshistorie bleibt lokal.
- Lokale Umsetzung `9cebe0081e24ce3b738cce5b06bfc0e759da83da`, geprüfter Laufzeitstand `08aefbf029453f17f13a512ff2008a878d517295`. Das Übergabemanifest nennt als Live-Referenz korrigiert 5.10. Der erneute Bau lieferte dasselbe ZIP. Die eigene Git-ID der Übergabe ist via `git log -1 -- docs/AH_NATIVE_FOREVER_PHASE5_11.md` feststellbar. Lokale IDs sind keine öffentlichen Commit-Verweise.
- SHA256 ZIP `455178BEFBD90613AA383269BF0EDD3A85B754F9D84ED645CB590F0CF3794291`. Das Manifest bindet die 23 Eingaben und 16 Ausgabedateien. Ein Nachbau auf dem Sicherungszweig trägt dessen Buildcommit im neu erzeugten Manifest. Maßgeblich sind die Blobs, Dateien und das ZIP.

## 5.10 · Live-Nachweis und Replay

Nur der private Bericht 144347-995 vom 15.12. und die zugehörigen SavedVariables wurden für die Abnahme dieser Referenz verwendet. Die 5.10-Läufe auf 71427 umfassen den Vollscan, zwei Verweigerungen ohne Sendung und den erfolgreichen persönlichen Auftrag. Der TXT-Kopf sucht jetzt auch über Zwischenversuche hinweg die genaue Kombination aus Markt und Übersichtszeit. Beide Verweigerungen bleiben im Rohtext. Sie belegen ein fehlendes Sitzungsprofil, der Zustand des Berufsfensters ist daraus nicht ableitbar.

| Beobachtung | 5.10 live | 5.11 |
|---|---|---|
| Vollscan | 284.787 Lose, 78,472 s insgesamt, 16,779 s Server, 61,693 s danach | Transport und Lesebudget erhalten, neue Live-Zeit offen |
| Verarbeitung | 21,663 s je 100.000 Lose inklusive Framewartezeit. 4.755 Blöcke, Summe 7.163,248 ms, Spitze 7,496 ms, 3 über 2 ms. FPS Ø 79,8, Minimum 77,7 | Keine Aussage zur Live-Beschleunigung |
| Watch | 381 Kandidaten, 0 unbekannt gemeldet, 0 Überlauf | Projektion für die Marktansicht oder konkrete Auswahl |
| Persönlich | 3 gelernt, geeignet, geplant und berechnet. 6/6 in 9,140 s. Auswahl 3,42 ms, Profit 1,19 ms. Beide Läufe 59/59 entfernt | Markt und Auswahl teilen 29 Plätze, Planbudget schließt zusätzliche Ziele ein |
| Bildschirm | Name, Kategorie oder Plan zeitweise veraltet | Lokale Metadaten, Ereignisse und Abschlussbenachrichtigung im Modell geprüft |
| Historie | 6 Reihen, ein Beobachtungstag | Schema 2, Kopien erfolgreich migriert, echte weitere Tage offen |

Das Live-Protokoll des persönlichen Auftrags enthält 213 verschiedene Preiszeilen und 41.009 Stück. Die folgende Tabelle nutzt den mengenbezogenen unteren Median externer Angebote. Die beiden mit * markierten Reihen und Gruppenzuordnungen wurden laut Projektleitung nach Neustart beobachtet.

| ID | Minimum K | Median K | Menge | Zeilen |
|---|---:|---:|---:|---:|
| 765* | 14 | 21 | 9624 | 34 |
| 2447 | 44 | 52 | 9227 | 33 |
| 5997 | 5 | 20 | 6380 | 27 |
| 247754 | 115 | 170 | 4453 | 33 |
| 247755 | 35 | 48 | 1671 | 21 |
| 2840* | 198 | 250 | 9654 | 65 |

765 ist geteilt, 2840 kommt hinzu. Vorher meldete das Rezeptbudget allein 5 neue Ziele. Korrekt sind 6 gesamt und 23 ungenutzte Plätze. Kein Folgebatch. Das anonymisierte Replay510.txt enthält nur ID, Stückpreis und Menge. Auktionen, Charaktere und Konten werden nicht veröffentlicht. Der Ablauf im Modell ersetzt keine native Ereignisfolge.

Für Spell 7183 mit Bestand 26/16/4, 320 K, 2 × 44 K und danach 45 K für 2447 entstehen für 1, 4, 5, 17, 20, 21, 22 und 100 Herstellungen Zahlungen von 0, 0, 17, 95, 246, 291, 336 und 5154 K. 21 sind finanzierbar. Bei 5 fehlt eine Phiole, der Kauf eines Fünfergebindes für 17 K lässt 4 Stück übrig. Die übrigen Mengen neben 1 sind Replaywerte. Das ältere 5.9-Replay bleibt getrennt.

Wiederbeschaffung belastet volle Gebinde. Wirtschaftlicher Verbrauch bewertet nutzbare Reste anteilig in Fünftelkupfer. Marge und ROI beziehen wirtschaftliches Netto auf Bruttoerlös bzw. wirtschaftlichen Materialeinsatz. Beim ersten Elixier stehen 5 K Erlös, 75 K volle Wiederbeschaffung und 61,4 K Verbrauch gegenüber. Entsprechend −70 K und −56,4 K. Der 5-%-Abzug mit Abrundung je Einheit ist eine Modellannahme. Händlergebinde, Rabatt und reale Gebührenaufteilung bei Teilverkäufen bleiben offen. Kein Absatznachweis.

## Bedienfehler und fachliche Grenzen

- Der Lernstand hing vom manuellen Profilbefehl ab. Guide bündelt Berufsereignisse über 120 ms, prüft sichtbare eigene Quelle, Bereitschaft, Charakter und Quellwechsel. Gefilterte Listen belegen keine Abwesenheit. Negative Aussagen benötigen einen gelisteten exakten Treffer mit explizitem false. Bei Lücken gibt es höchstens frühere Sitzungsbelege oder einen Archivhinweis. Gespeicherte IDs gelten nur als Hinweis für dieselbe GUID und denselben Build bis 24 h. Manuell neu erfassen bleibt möglich.
- Quellen für 71427 sind Blizzard_Professions/Blizzard_ProfessionsFrame.lua (Quellwechsel, sourceCounter) und Blizzard_ProfessionsTemplates/Blizzard_Professions.lua (Bereitschaft, Filter, verlinkte Berufe). Alchimie 171 hat 195 Katalogeinträge, davon 194 gelistet. 1251750 ist die einzige Differenz zur älteren 194er-Liste aus LibProfessionDB 1.10.2. Recipe Registry Forever 0.2.5 markiert die ID im Datenstand 71346 als entfernt. Rezeptitem 250996, Produkt 250952, Fertigkeit 180, 3369 × 2, 8845 × 3, 8925 × 1. Händlerhinweise aus OneForAllSources und ATT widersprechen einer sicheren Löschung. Die Datenbanken sind kein aktueller Lernbeleg. Status offen bis zur Einzelprüfung 5.12. Kein Master-Audit.
- Früher fehlte nach kaltem Login die Nachführung sichtbarer Zeilen. Nur sichtbare IDs lösen gezielte Ladeanfragen aus. ITEM_DATA_LOAD_RESULT aktualisiert die Ansicht. Lokale Namen und Icons stützen Favoriten. Nach Initialisierung der Blizzard-Oberfläche und AH-Wechsel wird der Baum neu ermittelt. Kategorien werden über den Filterpfad und die vollständige Signatur aufgelöst. Eine gespeicherte Beschriftung ersetzt keine bestätigte Zuordnung.
- Workshop und WatchView hatten getrennte Aktualisierungszeitpunkte. Der Abschluss meldet jetzt auch partial an die offene Ansicht. Die Zeilengrenze bleibt mit gemessenem Wert sichtbar. Unbestätigte Preise bleiben gesperrt. Der zusätzliche UI-Zähler betrifft die gemessenen Navigationen, die tatsächlichen Scanaufrufe stehen separat im Journal.
- Keine automatische Folgeanforderung. Einmal-Schalter, Hook-Lebensdauer, kalter Replikationscache, Besitzer, nachlaufende Updates und fehlende native Anfrage-ID lassen keinen sicheren zweiten Auftrag in derselben UI-Sitzung belegen. Entsprechend zwei Sitzungen, Ready/Bids, Fremdverkehr, Vollkeys, Varianten, 0,50 s Pause, 128 Zeilen und höchstens 29 tatsächliche Detailabfragen. Ein lokaler Zeitstempel kann keine andere Vollscan-Sitzung ausschließen.

## Historie und Trendgrundlage

Trends.lua liest ausschließlich vergleichbare lokale Details. Vollscanangebote bleiben eine Vorauswahl ohne vollständigen Varianten-, Aktualitäts- und Zuordnungsnachweis. Ein separater Langzeitspeicher aus diesen Daten wäre irreführend. Frische externe Detailzeilen aus abgeschlossenen und vollständig abgebauten Aufträgen dürfen mit offener Herkunft und Frische diagnostisch eingehen. Bei partial gelten nur die vollständig abgeschlossenen Ziele. Archivwiederverwendung, fehlende oder widersprüchliche Mengen, alte Stempel, identische Zeitpunkte, eigene Angebote und nicht vergleichbare Mehrstücklose erzeugen keinen neuen Preis.

Die Identität umfasst Markt, Vollkey, Preisbasis C:unit oder I:one und bei Einzelauktionen die konkrete Vergleichsreferenz. Migration v1→v2 erfolgt erst im Addon beim Zugriff. Vor Veröffentlichung wird die alte Historie in eine neue Struktur überführt. Bei unlesbarer v1 bleibt die alte Tabelle bestehen. Unbekannte Wurzelversionen sperren Schreibzugriffe. Ungültige Einzelpunkte werden nicht ausgewertet. Für alte Mehrfachbeobachtungen ohne gesicherten ersten Wert bleibt Open unbekannt. Die erste und letzte Beobachtung eines einzelnen Tagespunkts sind identisch.

Je Reihe maximal sechs Punkte innerhalb von 48 Stunden, 35 UTC-Tage und 13 Wochen mit Wochenbeginn Montag. Die Felder enthalten Zeit, Schlussminimum, Mengenmedian, Menge, vergleichbare Zeilen, Stichproben, Tief, Hoch, letzte Scanidentität und Eröffnung. OHLC beschreibt Angebotsminima. Keine fehlenden Tage ergänzen. 2048 Reihen, bevorzugter Erhalt expliziter Favoriten, ältere nicht angeheftete Reihen zuerst verdrängen. Keine Zusage einer vollständigen Historie für alle 8192 möglichen Übersichtstreffer. Bei vollständiger Belegung durch Favoriten weichen diese nur weiteren Favoriten. Pro Abschluss werden 32 Reihen nachbereinigt. Der TXT-Bericht zeigt Belegung und Verdrängung.

Über 7, 14 oder 30 UTC-Tage zählt jeder belegte Tag einmal. Median und mediane absolute Abweichung (MAD) nutzen Tagesendminima. Drei-Tage-Mittel nur bei drei aufeinanderfolgenden Tagen bis heute. Die prozentuale Preis- und Mengenänderung vergleicht den ersten und letzten beobachteten Tag. Mindestens die Hälfte der Tage, eine Spanne von mindestens abgerundet 60 % des Fensters und ein letzter Wert von heute oder gestern sind erforderlich. So löst ein einzelnes dicht beobachtetes Wochenende keinen Monatstrend aus. Heuristische Hinweise ab drei Tagen bei Abständen über max(3 MAD, 50 % des Medians), bei weniger als drei Zeilen oder fünf Stück und bei mindestens 50 % Mengenverschiebung. Kein Handelssignal, keine Umsatz- oder Wahrscheinlichkeitsaussage.

## Messungen und Prüfgrenzen

Windows Lua 5.1, synthetische Eingaben, os.clock in ms. Die Modellzeiten enthalten keine Server- oder Framewartezeit. Das Messraster ist grob. 0 bedeutet unterhalb der Auflösung.

| Ziele | Index und 242.927 Prüfungen ms | Projektion ms | Gruppen- und Filterwechsel Ø ms | Heap inkl. Eingaben KiB |
|---:|---:|---:|---:|---:|
| 0 | 2 | 0 | 0 | 0 |
| 5 | 10 | 0 | 0 | 134,7 |
| 100 | 12 | 1 | 0,1 | 254,9 |
| 1000 | 10 | 2 | 2,7 | 1310,1 |
| 8192 | 15 | 27 | 24 | 10708,3 |

Der große Sortierschritt bleibt eine mögliche Einzelbildspitze. Navigation, Gruppenbearbeitung und lokale Suche benötigen nicht generell die ganze Marktprojektion. Im Modell 200 Wechsel zwischen Übersicht und Markt in 4 ms mit 105 wiederverwendeten UI-Doubles. Keine erzwungene GC im Client. 512 × 35 Tage belegten zusätzlich 911,4 KiB, 2048 × 35 Tage 3639,5 KiB bei insgesamt 7092,7 KiB Lua-Heap. Textmodell 4.693.852 Bytes, Laden 33 ms. Dies sind gemessene Szenarien mit kurzen Testschlüsseln, keine absolute Byteobergrenze oder reale Logoutzeit. Zwei private v1-Kopien mit je sechs Reihen migrierten vollständig. Auch nach dem letzten WoW-Ende blieben alle drei Tabellen inhaltlich gleich, trotz geänderter Serialisierung. Der Speicheranstieg der Migration betrug im Modell 26,1 KiB einschließlich temporärer Tabellen.

Die Windows-Spielerprüfung über Test-CraftDeja.ps1 (Release-Profil ohne Paketbau) bestand 805/805 inkl. NativeAHSuite. Der Spielerquellstand blieb unverändert. Dazu getrennt 545 Queue-, 165 Adapter-, 14 Profit-, 15 Auftrags- und 6 Planerfälle. Die ZIP-Modi überlappen und werden nicht summiert. 128 Zeilen übernommen, 129 kontrolliert ausgelassen, geänderte Identität und Fremdverkehr abgefangen. Modellfenster 800 × 600 und 1920 × 1080 ersetzen keine Prüfung der echten Fonts, Texte, UI-Skalierung und Ereignisse. PowerShell 5.1 erhielt den vollständigen alten Rohtext ordinal gleich, exportierte den neuen Modellbericht und vermied doppelte Dateien. Keine eigene Live-Ausführung.

**Nächster Schritt** Live-Prüfung laut Anleitung. Danach in 5.12 die Herkunft der Rezept- und Skilldaten mit 1251750 als gezieltem Fall klären und diagnostische Kosten an den vorhandenen Skillpfad anbinden. Unsichere Quellen blockieren weiterhin automatische Handlungen.
