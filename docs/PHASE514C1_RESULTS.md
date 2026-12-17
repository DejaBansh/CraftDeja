# Phase 5.14C.1 · Herstellung und Skillziel

17.12.2026 · Isoliertes CraftDejaForeverAHPhaseFive für Forever 1.60.1.71427 / Interface 16001. Der Stand ist lokal paketgeprüft. Installation, Push und Spieltest sind offen. Alchimie bleibt bei 77/150.

## Entscheidung für den Spieler

Mit **Berechnen** bestätigt man ein gültiges höheres Ziel für diesen Charakter und Beruf. Beim nächsten Öffnen bleibt es stehen. Ohne bestätigtes Ziel schlägt die Ansicht einmal beim Öffnen Skill +10 vor, höchstens 450. Das bisherige Maximum der Ausbildung begrenzt die sofortige Reichweite, nicht die Eingabe für die Rangplanung. Erreichte und überschrittene Ziele werden angezeigt, auch am Ranglimit bleibt der Ausbildungshinweis sichtbar. Kein automatisches Weiterzählen. Eine Texteingabe oder eine automatische Berechnung speichert kein Ziel.

Während einer erkannten Herstellung verschwinden die bisherige Einkaufsempfehlung und der Preisstart. Reiter und Bedienung bleiben erhalten. Die letzte Einzel- oder Gesamtsumme steht separat. Bei belegter nächster Aktion mit erlerntem Rezept und Clientmaterialien erscheint ein konkreter Taschenfehlbestand. Die Materialseite gilt weiterhin für den Plan. Bei unklarer Bilanz wird zur Prüfung aufgefordert. Die automatische Folgeberechnung ist dann gesperrt. Es gibt keinen neuen AH- oder Herstellungsaufruf.

## Beobachtungen und Ursachen

Nur die zwei aktuellen C-Sitzungen aus den privaten TXT-Originalen wurden für A und B ausgewertet. SHA256 lokal vor und nach der Auswertung gleich. Die beobachteten Summen liefern keine Chronologie aller API-Rückgaben.

| Merkmal | A | B |
|---|---|---|
| Alchimie 171, Rezept 7183, Produkt 5997, grün, Bonus 0 | 75 → 76, Ziel 85 | 76 → 77, Ziel bereits 86 |
| Taschen 765 / 2447 / 3371 | 26/16/4 → 25/15/3 | 25/15/3 → 24/14/2 → 23/13/1 → **23/13/0** → 22/12/0 |
| Ergebnis | 1 Produkt, Verbrauch je 1, gain 1, cast_bags_stable, Beginn, Taschen- und Skillereignis | 3 Erfolge und 3 Ergebnisse à 1, +1 insgesamt, zweimal series_boundary und einmal overlap |
| Pläne / Expansionen / aktive Modellrechnung im Client | 2 / 219 / 10,902 ms | 5 / 516 / 26,555 ms |

B meldet drei Zaubererfolge, drei verzögerte Taschenmeldungen, eine Skilländerung und elf Aktualisierungen der Berufsliste. Beide Läufe ohne AH-Sendung. Im C-Code verdrängte ein neuer Beginn den einzelnen offenen Versuch. Eine frühe Zuordnung begünstigte positive Differenzen. Der Überlappungsmarker konnte Folgevorgänge entwerten. Parallel konnte die Ansicht aus einem einzelnen bereits aktualisierten Material eine neue Rechnung anstoßen. Das Ziel war ein flüchtiger Vorschlag. C.1 leitet aus den alten Berichten keine persönliche Zielentscheidung ab.

**Farbkonflikte C-01.** Bei 75, 76 und 77 liefern 2332 Gelb statt Grün sowie 2334 und 2335 Orange statt Gelb. In diesen Fällen waren die Rezepte nicht erlernt, canSkillUp wahr, numSkillUps 1. Das lokale API-Archiv 71427 deklariert in TradeSkillUITypesDocumentation die relative Schwierigkeit als optional, canSkillUp und numSkillUps separat. Eine Korrekturformel für nicht erlernte Rezepte ist dort nicht belegt. Ein gelernter Vergleich desselben Rezepts unter identischen Bedingungen fehlt. Der Test prüft die drei Konflikte an allen drei Skillständen. Katalog und Freigabe bleiben unverändert.

## Erfassungs- und Bestandsvertrag

- SkillAttempts hält genau eine zusammengehörige Serie mit bis zu 128 Aktionen, davon einen bereits abgerechneten Anfang und einen offenen Rest. Sitzungsnummer und laufender Zähler bilden die lokale Identität. Die letzten 256 Castkennungen bleiben nur im RAM. Fertige Kennungen behalten lediglich einen Duplikatmarker. Identische Erfolgsmeldungen erzeugen weder Buchung noch neuen Termin.
- Am Start werden persönlicher Beruf, Datenquelle, exakter Skill, Maximum, Bonus, Rezept, Ausgabebereich, Produkt und relevante Taschenmengen aufgenommen. Offene Vorgänge verschiedener Rezepte oder Quellen werden getrennt. Unbelegte oder wechselnde Kontexte öffnen keine Stichprobe. Ein Rezeptbeginn allein reicht nicht. Ohne Castkennung bleibt der Versuch offen ausgewiesen.
- Einzel- und Mehrpunktgewinn sowie Nullgewinn benötigen dieselben positiven Herstellungsbelege. Vollständige erfolgreiche Casts, Produktdifferenz, exakter Nettoverbrauch sämtlicher Pflichtzutaten, Taschen- oder Produktbeleg und wiederholt konsistente Skill- und Bestandsdaten sind nötig. Keine Bankprüfung. Ergebnisereignisse besitzen laut Clientdeklaration keine gemeinsame Castkennung. Bei Mehrdeutigkeit dokumentiert resultScope das Beobachtungsfenster. Bei variablem Ertrag ohne hinreichende Mengenbelege, Bonusprodukten oder widersprüchlichen Differenzen bleibt die Zuordnung offen.
- Einmalige Nachprüfungen nach ca. 0,05 / 0,50 / 1,50 s ab Erfolg, gegebenenfalls einmal bis 2,50 s bei Lücken oder später Skillmeldung. Ein unbelegter später Skillwechsel genügt nicht. Ein neuer Start darf eine stabile Messung erst nach wiederholtem gleichen Befund und erneutem Abgleich an der Grenze abschließen. Sonst bleibt der erste ungesicherte Ausgangsbestand die gemeinsame Basis. Späte Erfolge werden über Castkennung zugeordnet. 60 s Schutzgrenze bei fehlendem Ende, 1 s nach Stop ohne Erfolg, 3 s bei isoliertem Rezeptbeginn. Keine Leerlaufprüfung.
- resolved bedeutet lückenlose Einzelauflösung, aggregate nur gesicherte Summe mit mindestens einem ungetrennten Segment, partial gesicherter Anfang und offener Rest, unknown keine gesicherte Bilanz. Serien liefern nie zusätzliche Histogrammeinträge. Nur einzeln abgeschlossene Aktionen werden gebucht. Positive Aktionen, verbrauchte Einheiten und Punktesumme haben verschiedene Bedeutungen. Bei Aggregaten ist die Zahl positiver Aktionen offen. Verspätete Evidenz wird vor der einmaligen Festschreibung verarbeitet. Nach Abschluss gibt es keine rückwirkende Umbuchung aufgrund neuer fremder Signale.
- Bei Serienbeginn wird die vorherige Rechnung verworfen. Guide unterdrückt währenddessen wiederholtes Kataloglesen. Auf gesicherten Abschluss folgen bei aktivem Plan gebündelte Neuerfassung nach 0,24 s, Skillabgleich und ein erneuter Bestandsvergleich vor Anzeige. Generationswechsel, Fensterwechsel oder neuer Start machen alte Timer unwirksam. Ungeklärte Vorgänge erfordern eine manuelle Prüfung.
- Grenzen bleiben Nettoänderungen, die exakt wie eine Herstellung aussehen, eine erst nach dem Abschluss eintreffende Skillkorrektur und sehr lange oder heterogene Folgen. Ohne atomare Clienttransaktion ist keine absolute Kausalitätsgarantie möglich. Außerhalb des Erfassungsfensters wird keine nachträgliche Wahrscheinlichkeit abgeleitet.

## Datenhaltung, Altdaten und statistische Aussage

Im bisherigen Test-SavedVariables-Objekt bleibt **skillTrials** Schema 1 unverändert. **skillSeries** Schema 2 wird bei Bedarf ergänzend erstellt. Der Erhalt der alten Daten ist Absicht. Kontext und Charakterbezug von C reichen für eine rückwirkende Zusammenführung nicht aus. Keine Übernahme alter Versuche in neue Zähler, keine Migration aus TXT. Der Leser sperrt Schreibzugriffe bei unbekannter Version oder ungültiger Grundstruktur. Ungültige einzelne Ziele oder Histogramme werden nicht automatisch repariert.

- last hält 64 Einzelprotokolle, series 32 Serienabschlüsse, totals die laufenden Klassenzähler. bins und keys enthalten bis zu 512 exakte Kontexte mit ganzzahligen Häufigkeiten pro Punktedifferenz. Bei Kapazität entfällt der älteste ganze Kontext, rotations und Sitzungszähler zeigen das an. Alte Gesamtsummen bleiben erhalten. Detailrotation subtrahiert keine Beobachtung. Ziele sind davon unabhängig, maximal 512 Schlüssel ohne Verdrängung eines bestehenden Ziels.
- Nur im lokalen Index stehen Projekt und Charakterkennung. Fachlich getrennt werden zusätzlich Build, Beruf, Rezept, Produkt, Skill, Maximum, Farbe, Bonus, canSkillUp und numSkillUps. Die Sitzung steht in der Herkunft. Ausrüstung und Talente sind nicht vollständig auflösbar. Deshalb entfernt lookup die empirische Verteilung auch bei rechnerisch erfüllter Wilson-Schwelle. Die Spieleransicht zeigt die beobachteten Anzahlen.
- Ein Gewinn beendet den exakten Skillstand. Bei normalem Fortschritt kann ein einzelner Charakter dort typischerweise nur einen ersten Erfolg beobachten. Eine Schwelle von 40 bevorzugt besonders lange erfolglose Verläufe. Das Ende beim ersten Erfolg erzeugt eine zufällige Stichprobengröße. Ein gewöhnliches Wilson-Intervall mit fester Stichprobengröße liefert dafür keine nachgewiesene Überdeckung. Schnell aufeinanderfolgende Vorgänge, Abbrüche oder fehlende Belege können ebenfalls selektiv fehlen. craft.unclearPer10000 zählt ungeklärte Einzelzuordnungen einschließlich Aggregatanteilen je 10.000 erfasster Starts. Abbrüche bleiben getrennt.
- Perspektivisch eignen sich diskrete Wartezeitmodelle bis zum Zustandswechsel mit zensierten Abbrüchen und getrennten Übergangshöhen, gegebenenfalls mit validierten Gruppen vergleichbarer Charaktere und Korrektur selektiver Ausfälle. Dafür fehlen Belege. Keine Schätzung aus 1/3, keine Farbtabelle und keine Verwendung für reale Einkaufsreserven.
- Das vorhandene CDJS-Protokoll erhält Craft-, Segment-, Series- und Trace-Zeilen. Relative Zeit in Sekunden mit drei Nachkommastellen ab Serienstart, Startposition, Erfolg, Rezeptbeginn, Ergebnis, Taschen-, Listen- und Skillmeldungen, Nachprüfungen und Ende. Höchstens 256 Spureinträge je Serie, Zähler für Auslassungen, 64 Craft-Blöcke pro Sitzung, vier Sitzungen. Ältere Details langer Serien können rotieren. Die bestehenden Planprotokolle nennen Auslöser, Zeitpunkt, Aufwand und unterdrückte Ereignisse. Keine Cast-GUID im TXT.

## Reproduzierbare Prüfungen

Technischer Start 51ce010c222dca9052d178f9fe8a1bc756e74608. Entwicklung 120cfbf82863012babb6a489c68054060574c159, finaler Build **5f7737aef869e263560bedf9a54ab1d2a2cecd97**. Referenzpaket C aus 0d71a35bab473f9ec303a94f7299f39b7c638ad1 gegen das frühere Manifest geprüft. Tests mit Windows Lua 5.1.5 am erneut entpackten Testpaket, keine Ingame-Ausführung.

1. VerifySeries514C1.lua rekonstruiert eine mögliche Chronologie aus A und B mit kontrollierter Uhr. C reproduziert series_boundary, series_boundary, overlap. C.1 behält A mit +1 bei und sichert B mit 3 Produkten, Verbrauch je 3 und +1 insgesamt. Alle drei Einzelausgänge bleiben offen. Im separaten UI-Modell reportB mit Ziel 86 entstehen zwei abgeschlossene Pläne einschließlich Start, statt fünf live beobachteter Rechnungen in C. Der Zwischenbestand 23/13/0 liefert keine sichtbare Empfehlung. Bei 22/12/0 fehlt für die nächste Aktion eine Phiole. Die genaue zeitliche Abfolge des realen Laufs ist unbekannt.
2. Seed 514031 erzeugt 1.000 vorab bestimmte Sollverläufe mit variierenden Mengen, Skilländerungen, Lieferreihenfolgen und Verzögerungen. 603 eindeutige Einzelversuche, 200 Serienaggregate mit 692 einzeln ungeklärten Aktionen, 95 Vorgänge ohne vollständigen Mengennachweis, 102 Unterbrechungen. Null Abweichungen der geprüften Summen, Status- und Statistikzuordnungen. Das sind Testklassen, keine Live-Quoten. Zusätzliche feste Fälle für 3/10/20/100 Aktionen, Null- und Mehrpunktgewinn, teilweise aufgelöste Serien, späte Erfolge, Bonusprodukte, fremde Zugänge und Verbräuche, Doppelmeldungen, fehlende IDs, Kontextwechsel, Zeitgrenzen, Abmeldung und Überlauf.
3. Vier frische Lua-Prozesse. Original-C schreibt synthetisches Schema 1. C.1 lädt es, legt Schema 2 an und zählt eine eigene Null. Der nächste Prozess setzt den gleichen Kontext mit +1 fort. Ergebnis 1/2 ohne Verteilung. Ein weiterer Start bestätigt keine Doppelzählung und Ziel 100. Getrennte Eigentümer, Berufe, Build, Bonus, Farbe und Punkte sowie beschädigte und zukünftige Strukturen geprüft. Keine privaten SavedVariables als Testinput.
4. Verify514B1.lua prüft DE/EN, Ziel 85 von Skill 75 über 76 bis 77, Händlerbesuch, unvollständiges Editieren, Wechsel auf 100, Zielerreichung und Überschreitung. Weitere Fälle sichern die alte Reiterwahl, Seiten, Reservemodelle, Lehrer, Händler, Deduplizierung und Storno. Beim ersten Paketlauf fehlte in der englischen Ansicht am erreichten Rangziel Yelmak. Der Ranghinweis hat jetzt eine eigene Zeile. Die unveränderte Prüfung Verify511.lua besteht. Kein UI-bedingter AH-Versand.
5. Bewusste Erwartungsänderungen gegenüber C betreffen den Schema-Namensraum, die jetzt sitzungsübergreifende deskriptive Stichprobe und genau eine zusätzliche Schlussberechnung beim zuvor isoliert zugestellten UI-Testcast. Die C-Vergleichssitzung zählt 116 Starts, 113 Abschlüsse und 3 Abbrüche. C.1 zählt 117/114/3. PowerShell 5.1 prüft beide Exporte einschließlich altem Format, Archiv, identischer Wiederholung, Trace, Series und Quote.
6. 805 Windows-WoWLua-Spielertests bestanden, 0 Fehler, 0 übersprungen (331 Dateien, Release-Profil ohne Paketbau). Queue 545, Forever-Adapter 165, Scanplanung 6, Profit 14, gemeinsame Aufträge 15. ZIP-Profile standard 38, limit 44, key 39, lots 39, pair 50, budget 43, prices 41, workflow 40, prior 40, recent 43 und separate Watch-Prüfung bestanden. Überschneidungen werden nicht addiert. Unveränderte AH-Grenzen, Preisfrische, Varianten, 128-Zeilen-Grenze und Teilabschluss.
7. SkillData, SkillPlan, 5.14A, B, B.2 und C bestanden. Alchimie 75–85 weiter 484/34 bzw. 904/574 Kupfer für Verbrauch/Zahlung. Yelmak 610 Expansionen, Kor'geld 40 Kupfer, nach Schließen Preis offen. 500 Suchmodelle, 500 Wahrscheinlichkeitsmodelle gegen unabhängige Vorwärtsrechnung, 1.500 Quantilvergleiche. Der separate ältere B-Vergleich mit zwölf Wegen behält die bekannte Suchgrenze (11 identisch, bis 16 Kupfer Abweichung). Keine Optimalitätsgarantie.

## Ressourcenvergleich

Gleicher Windows-Lua-Test, gleiches synthetisches Inventar, identische Abläufe. os.clock in 1-ms-Schritten einschließlich Testtreiber und Instrumentierung. Das ist Modellzeit, kein belastbarer Ingame-CPU- oder FPS-Wert. Nullen können unter der Auflösung liegen. Jede Tabellenzelle zeigt C → C.1. P50/P95/Maximum beziehen sich auf die komplette jeweilige Wiederholung. Letzte Spalte misst den längsten einzelnen Handler einschließlich Timer.

| Last | Wiederholungen | Gesamt ms | P50/P95/Max ms | Bestandslesungen gesamt | Handler-Max ms |
|---|---:|---:|---|---:|---:|
| Fenster zu / offen, nur Zeitfortschritt | je 1000 | 1/0 → 0/0 | je 0/0/0 | 0 → 0 | – |
| 1000 irrelevante Taschenmeldungen | 100 | 24 → 24 | 0/1/1 → 0/1/2 | 0 → 0 | 1 → 1 |
| 1 Aktion | 50 | 2 → 3 | 0/0/1 → 0/1/1 | 800 → 800 | 1 → 1 |
| 3 Aktionen | 50 | 6 → 9 | 0/1/1 → 0/1/1 | 1400 → 1600 | 1 → 1 |
| 10 Aktionen | 50 | 17 → 29 | 0/1/1 → 1/1/2 | 2800 → 4400 | 1 → 2 |
| 100 Aktionen | 50 | 189 → 285 | 4/5/6 → 5/7/8 | 20800 → 40400 | 2 → 4 |
| Rotation | 600 | 37 → 54 | 0/1/1 → 0/1/1 | 9600 → 9600 | 1 → 1 |
| Quelle schließen und wechseln | 1000 | 0 → 0 | 0/0/0 | 0 → 0 | 0 → 0 |

Die schnelle Folge (0,1 s Abstand) verlangt zusätzliche Differenzprüfungen, die C durch Abbruch vermied. Das kostet Zeit. Bei 100 Aktionen rund 5,7 statt 3,78 ms je ganzer Serie. Ereignis-P50/P95 jeweils unter der Messauflösung. Maximal zwei aktive Timer im Modell, null nach Abschluss, maximal 100 gleichzeitig offene Aktionen im Lastfall. Die reinen Listenerläufe rechnen keine Skillwege.

Gesamtheap vor / am Ende vor GC / nach GC bei 100 Aktionen in KiB 5230/13262/5231 → 5320/12921/5318. Bei Rotation 5230/7115/5358 → 5316/10460/5460. Der letzte Schritt enthält 144 KiB verbleibenden Zuwachs in C.1 gegenüber 128 KiB in C. Messpuffer und Modell sind enthalten, die Differenz ist keine isolierte Allokationssumme. Synthetischer serialisierter Speicher 97.569 → 155.187 Bytes, separater kompakter UI-Export 74.901 → 114.878 Bytes. Die begrenzten Zusatzdaten rechtfertigen keine Erhöhung der bisherigen 512/64-Grenzen.

Je 100 UI-Rechnungen durchschnittlich 3,72 → 3,76 ms. 510 Lehrerangebote 1,6 → 1,7 ms, 504 Händlerangebote 1,2 → 1,0 ms je Modellscan. Große Kataloge mit 195/512/603/477/275 Rezepten und Ziel 50–125 einschließlich Projektion 38/35/45/35/42 → 38/34/43/35/42 ms, Blockmaximum jeweils höchstens 3 ms. Dies sind Einzelmessungen mit unverändertem Suchbudget.

## Nachbau und Rückkehr

- ZIP **CraftDejaForeverAHPhaseFive-1.0.0-phase5.14C.1.zip** · SHA256 **256696AF40882E22F22CDE11BCD5FC422FB2CBAAE57F7EB53FF827FB167B6258**
- [Manifest mit Eingabeblobs und Einzelhashes](evidence/forever-phase5-14c1.json) · SHA256 **7C421B970F580FA06E7DE43DD04F1EF9992A9390C3903AD3F513C6CFB1759D37**. Zwei getrennte Builds mit identischem ZIP und Manifest, 26 Dateien, TOC, Interface, alle Lua-Dateien, Ladereihenfolge und gleichbleibende SavedVariables geprüft.
- Lokale Ablage unter `reports/tests/forever-phase5-14c1/final/`. TESTS.txt, PERFORMANCE.txt, PACKAGE.json, SHA256SUMS.txt und Phase514C1.diff. Nur das ZIP ist das Addon. Die Testdateien daneben bleiben lokal.

```powershell
$d = 'tools/forever-ah-phase2'
& "$d/Build-Phase2.ps1" -Phase5 -Commit 5f7737aef869e263560bedf9a54ab1d2a2cecd97 -OutputDirectory reports/tests/rebuild-c1
# $new und $old zeigen jeweils auf den entpackten Addonordner, $fixture auf eine neue Testdatei
foreach ($path in $old,$new) { & $lua "$d/VerifySeries514C1.lua" $path }
& $lua "$d/VerifySeries514C1.lua" $old legacy $fixture
foreach ($mode in 'migrate','reload','again') { & $lua "$d/VerifySeries514C1.lua" $new $mode $fixture }
& $lua "$d/Verify514B1.lua" $new - deDE reportB
foreach ($lang in 'deDE','enUS') { & $lua "$d/Verify514B1.lua" $new - $lang series }
```

**Rückbau erst nach gesonderter Freigabe.** Vor einem Austausch bei beendetem WoW isolierten Ordner und zugehörige Test-SavedVariables einschließlich .bak sichern und hashen. Zur Rückkehr nach erneutem vollständigem Beenden C.1-Daten separat sichern, den verifizierten C-Ordner wieder einsetzen und bei Bedarf den dazugehörigen Sicherungsstand der Testdaten verwenden. Keine Schema-2-Daten in Schema 1 zurückrechnen.

**Ein gemeinsamer späterer Test.** Nach Installations- und Spieltestfreigabe Alchimie 77/150 öffnen, Ziel 85 bestätigen, Materialseite wählen, Händler und Lehrer nur ansehen und nach Neustart Ziel kontrollieren. Ohne gesonderte Freigabe keine Herstellung oder Beschaffung. Bei einer später ohnehin freigegebenen Herstellungsserie mit verfügbarem Bestand Einzel- und Summenanzeige, Nullgewinn falls natürlich beobachtet, ungeklärte Fälle, letzte Bestandsänderung und genau eine stabile Schlussrechnung prüfen. Keine Wiederholungen zur Erzwingung von Ergebnissen. Nach regulärem Beenden `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\forever-ah-phase2\Export-TestReport.ps1` aus dem technischen Worktree. Die Ausgabe liegt in Dokumente/CraftDeja-Testberichte. C.1-Ereignisabstände, Zielpersistenz und reale Laufzeit bleiben bis dahin offen.
