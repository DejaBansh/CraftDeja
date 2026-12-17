# Phase 5.14F · Wie der persönliche Berufsberater entscheidet

Stand 17.12.2026 · Isoliertes Testaddon für Forever 1.60.1.71427 / 16001 · [Abnahme und Grenzen](PHASE514F_RESULTS.md)

## Eine Rechnung für sechs Ansichten

Ein Ergebnis beantwortet zuerst „Was ist jetzt möglich?“ und danach „Was fehlt auf diesem Weg?“. Das Ziel bestimmt die angezeigte Menge. Sechs unmittelbar mögliche Versuche bedeuten weder sechs sichere Punkte noch einen Auftrag zum Kauf. Ein offener Marktwert darf die erste belegte Aktion nicht verdecken.

| Stelle | Bisherige Abweichung und Regel in F |
|---|---|
| `SkillPaths.lua` | Das erste Skillsegment allein ließ Vorarbeiten und Erwerbsschritte aus. `order` verbindet aus dem bestehenden Pfad in zeitlicher Folge Lernereignisse, Vorprodukte und zusammenhängende Skillsegmente. Rangereignisse behalten ihren Ausführungsskill. |
| `SkillPlan.lua` | Der abgeschlossene Solver liefert im selben Job eine kurzlebige Projektion `m.plan` mit Schema 1. Sie verweist auf Weg, Preise und Zeilen. Nur die erste tatsächlich benötigte Rezept-ID wird zusätzlich beim eigenen offenen Beruf gelesen. |
| `SkillView.lua` | Früher konnten Preisbedarf, Vergleich und Verwertung nacheinander den Hinweis ersetzen. Eine Entscheidung versorgt jetzt alle fünf Reiter. Preisbedarf, Material, Vergleich und Verkauf erklären denselben Stand. Keine zweite Optimierung beim Blättern. |
| `Guide.lua` | Die Übersicht liest den gültigen Stand über die bestehende Skillansicht. Beim Wechsel oder bei offenen Änderungen gibt es einen Prüfhinweis statt einer alten Handlungsanweisung. Einrichtung und Überspringen bleiben erhalten. |
| `SkillAccess.lua` und `Export-TestReport.ps1` | Der kompakte Verlauf erhält Planbezug und Anlass. Der Export erläutert die neuen Felder und bleibt mit älteren Sitzungen lesbar. |
| `Build-Phase2.ps1` | Versionskennung und geprüfte Eingaben im bestehenden Phase-5-Paketbau. Kein neues Laufzeitmodul, keine Änderung der gespeicherten Variablennamen. |

### Gültigkeit und Lebensdauer

- Kontext im Speicher umfasst Besitzer soweit vorhanden, Markt, Build, Beruf, Ranggrenze, Skill, bekannten Modifikator, Ziel, Modus, Erhebungszeit, Modell und Simulation. Eine fehlende effektive Stufe bleibt offen. Der Auftrag erhält eine fortlaufende lokale Generation. Zusammen mit der Sitzung identifiziert sie den Plan. Lücken durch Abbrüche sind erlaubt. Keine neue dauerhafte Kopie des Plans oder der Charakterkennung.
- `Client` und `Workshop` liefern eigenes Profil, aktuelle Erfassung, Taschen und Reservierungen. `SkillData` hält Farbquellen, Rezeptbezug und Konflikte getrennt. `SkillAccess` prüft Zeitpunkt, Anbieter, Rang, Fraktion, Voraussetzungen und Angebotsidentität. Vorlagen brauchen eine belegte Zuordnung. Ein historischer Besuch liefert keinen gesicherten Zahlbetrag. Keine automatische Interaktion.
- Vor der Übernahme müssen Generation, Profil, Eingaben und beobachtete Taschen noch stimmen. Eingabewechsel, geänderter Beruf und Abbruch entwerten alte Ergebnisse. Ausgeblendete oder fremde Fenster erhalten keine alte Empfehlung als aktuell. Bei relevanten Ereignissen bündeln die vorhandenen Einmaltimer die Prüfung. Erst veränderte Belege lösen neue Arbeit aus. Die sichtbare Übersicht nutzt die Freigabe des neuen Ergebnisses. Keine periodische Beobachtung.
- `SkillAttempts` hält Herstellung, Serienende und bestätigte Skill- und Bestandsänderungen auseinander. Währenddessen wartet der Berater. Eine Serie ergibt höchstens die belegte Summe. Kein nachträgliches Verteilen auf einzelne Würfe. Bei Neustart bleiben Einstellungen, Ziele und die bestehenden Beobachtungen erhalten. Bestände und Zugang müssen erneut stimmen.
- Begrenzung wie in E.1 mit sechs Suchplätzen, gemeinsam höchstens 1.600 Expansionen, 128 Fortsetzungen pro Block, 600 Blöcken und 0,7 s aktiver Zeit. Vor dem harten Ende greifen die vorhandenen Abschlussreserven, unter anderem bei 490 Blöcken bzw. 0,55 s. Das kooperative Ziel von 1,3 ms ist kein harter Maximalwert. Die Projektion läuft im Budget und gibt bei vielen Materialzeilen ab. Im Client laufen weder Messschleifen noch erzwungene Speicherbereinigungen.

## Reihenfolge der Handlung

1. Unzuverlässige, fremde oder gerade geänderte Daten verlangen eine Erfassung oder Prüfung. Bei laufender Herstellung auf Bestätigung warten. Bei erreichtem oder überschrittenem Ziel bleibt das Ziel erhalten und der Auftrag endet ohne neue Einkaufs- oder Herstellanweisung.
2. Ohne Weg den offenen Rang oder die Lücke nennen. Bei Teilwegen nur bis zur belegten Stufe rechnen. Aus einem vollständigen Rezeptweg folgt weder ein bekannter Gesamtpreis noch eine Erfolgsgarantie.
3. Zuerst eine bestätigte fällige Ausbildung oder einen ersten Lernschritt prüfen. Gebühr und Erwerb zählen einmal. Nur belegte Namen und Orte verwenden. Ein fehlender oder historischer Zugang verlangt eine Prüfung.
4. Sonst die erste Vorarbeit oder das erste Rezept wählen. Die Sofortmenge ist das Minimum aus der zusammenhängenden Schrittmenge und den ganzzahligen Reichweiten aller freien Zutaten. Von den Taschen werden Sitzungsreservierungen abgezogen. Bank, Post, Gilde und andere Charaktere zählen nicht.
5. Bei mehreren unmittelbar fehlenden Zutaten hat die erste nach ID Vorrang. Die Materialseite zeigt alle. `short` betrifft eine Aktion, `missing` die Summe der noch extern benötigten Stücke im Weg, `purchase` den tatsächlichen Kauf einschließlich Gebinden. Preis unbekannt, belegte Quelle und nicht ausreichende Mittel haben eigene Aussagen. Für den gewählten Weg wird kein günstigerer, unvereinbarer Teilkauf als Gesamtdeckung ausgegeben.
6. Bei ausreichenden Zutaten dürfen spätere Fehlmengen die erste Aktion nicht verdrängen. Für „jetzt möglich“ müssen Identität, erlerntes Rezept, Clientmaterialien sowie `disabled=false` und `craftable=true` zusammenpassen. Verneinung führt zur Sperrprüfung, fehlende Bestätigung zu „gedeckt, im Beruf prüfen“. Die im Blizzard-Fenster hervorgehobene Zeile entscheidet nicht über das Planrezept.

## Strategien und wirtschaftlicher Vergleich

Nur gleiches Ziel, gleiche Eingabe und kompatible Modelle werden verglichen. Der Grundweg beschreibt ein angenommenes +1 je Skillaktion. `SkillChance` und `SkillPolicy` trennen belegte Verteilungen und Annahmen. Bei 0/1 oder einer bloßen Seriensumme bleibt die reale Chance offen. 50 und 75 Prozent sowie 80/90/95-Prozent-Reserven bleiben Szenarien. Sie verändern weder reale Bestände noch Einkauf, Erlöse oder Beobachtungen.

| Modus | Vorrang bei vergleichbaren, bewertbaren Wegen | Gegenprobe im Modell |
|---|---|---|
| `value` · Standard | Verbrauch in Fünftelkupfer mit einmaligen Kosten einschließlich bewerteter eingesetzter Vorlagen | Günstigerer Verbrauch trotz vorhandener teurer Zutat |
| `cash` | Jetzt zusätzlich fällige ganze Kupfer einschließlich Gebinden und Ausbildung | Eigene teure Zutat senkt Zahlung auf null |
| `reliable` | Bestehende Farbannäherung mit 451 je Grün, 1 je Gelb, 0 je Orange im Grundweg | Teureres Orange vor Gelb. Keine Prozentangabe |
| `few` | Zahl der Aktionen einschließlich notwendiger Vorprodukte | Eine direkte Aktion vor preiswerter Zweierkette |
| `profit` | Finanzierbarkeit, dann Verbrauch und Einmalkosten abzüglich zulässiger Verwertung | Mehr Verbrauch kann bei hinreichendem Vorabkapital niedrigere Nettokosten ergeben |

`routeBetter` ordnet bei expliziter Finanzierungsklasse gedeckte vor ungedeckten vor offenen Wegen. Vorläufige und unbepreiste Wege werden gesondert behandelt. Bei unsicherer Basis zählen weniger fehlende Einheiten, modusspezifische Priorität, Zahlung, Zahl der Freischaltungen und stabiler Wegschlüssel. Bei bepreisten Gleichständen folgen Zahlung, Bruttoverbrauch, Zahl der Freischaltungen und Wegschlüssel. Bei `cash` darf der Zahlbetrag auch ohne vollständigen Wiederbeschaffungswert bekannt sein. Für andere Modi gilt ebenso, dass Mittel separat auszuweisen sind. Ein Defizit ist keine finanzierte Kaufanweisung.

Der vorhandene Preisadapter nutzt die Übersicht für Identität und geeignete Detailzeilen für Preise. Markt, Alter, Vollkey, Varianten, eigene Lose und Tiefe bleiben geprüft. Die begrenzten Staffeln werden gemeinsam mit ganzen Händlergebinden verbraucht. Fehlende Preise bleiben offen. Echte Null, Untergrenze und geschätzter Verbrauch bleiben unterscheidbar. Zwischenprodukte werden vor einer Restverwertung abgezogen. Mindestproduktion, Teilbestände und Reste sind mengenbezogen. Graue Vorarbeiten sind nur für tatsächlichen Bedarf zulässig.

`SkillResale` begrenzt die Verwertung nach belegter Quelle, Restmenge und Preisbasis. Startkapital schließt erforderliche Vorleistungen ein. Ein erwarteter Erlös oder eine mögliche Rückzahlung finanziert keinen Kauf. Verkaufspreis, Kaution, Gebühr, Absatz und `multi_price_unknown` behalten ihre bisherigen Sperren. `SkillSales` verbucht nur zugeordnete Eingänge. Goldänderung, verschwundene Lose und vorhandene Ware genügen nicht.

Für den reinen Händlervergleich braucht es passende aktive Werte für die betroffenen eigenen Materialien und Gebindereste, einen belastbaren Einkauf, einen passenden Erlös und keinen offenen Erwerbswechsel. Die Rechnung lautet eigener NPC-Wert plus Zahlung abzüglich geplanter NPC-Erlöse und Restwert. Vorhandene Endprodukte bleiben separat. Die Differenz ist ein Vergleich zum Verkauf der eingesetzten Ware. Sie bestimmt weder Wiederbeschaffung noch reale Einnahmen.

## Fall 3193 und Begrenzung der Suche

Auf der unveränderten Eingabe 5141705/3193 war E.1 reproduzierbar. Eine temporär instrumentierte Kopie belegte die erste Abweichung. Bis Schritt vier blieb die Folge aus Rezept 5 vorhanden. `55555` wurde im fünften Schritt erzeugt und überstand die Zustandszusammenfassung. Sie lag auf Platz 3 von 126 mit 118 K Bruttoaufwand, 149 K Kapital und −413,5 K Nettoaufwand. Dann überschrieb der Sonderplatz für den wirtschaftlichen Weg genau diesen Platz mit `33333` von Rang 36. Dessen −1.050 K verlangten 336 K bei nur 165 K Mitteln. Die Fortsetzung `5555555` gelangte daher nie zum Endvergleich. Die Ursache liegt vor `routeBetter` für Endwege und vor `SkillPolicy`.

F verfolgt beim bestehenden Durchgang den günstigsten vollständig bewerteten, finanzierbaren Brutto-Präfix. Belegt dieser beim Einsetzen der wirtschaftlichen Alternative Platz 3, nutzt diese Platz 5. Die Breite bleibt sechs. Vollständige Wege werden unmittelbar verglichen und bleiben unabhängig vom Abschneiden der nächsten Stufe erhalten. Gleiche Rezeptzeichenfolgen schließen einen besseren aktuellen Beleg nicht mehr pauschal aus. Der Bruttovergleich stammt aus denselben vollständigen Kandidaten. Es gibt keinen zweiten Suchlauf und keine Regel für bestimmte IDs oder Seeds.

Zwei geprüfte Alternativen wurden verworfen. Ein erzwungener Materialplatz 5 verschlechterte 3092 und 3148. Der Ausschluss zwischenzeitlich unfinanzierbarer Präfixe verlor Qualität bei 3174, weil sich der Kapitalbedarf der späteren Verwertungsart ändern kann. Auch F kann einen besseren Präfix verlieren, etwa durch die Auswahl anderer Sonderplätze. Die [acht Restabweichungen](PHASE514F_RESULTS.md) bleiben offen.

## Diagnose und Nachbau

Der vorhandene automatische Bericht führt Anlass, Generation, Handlung, Grund, Sofortmenge, Fehlbestand, Bezug, Preisstatus, Grenze und Abbruch mit. `advisor` enthält die Entscheidung, `npc_compare` die separate Händlerrechnung und `gross_candidate` den gefundenen Bruttovergleich. Der kompakte Verlauf bewahrt zusammengefasste Folgen mit Zählern. Höchstens 16 ausführliche und 48 kompakte Einträge. Keine privaten Originaldaten als Testeingaben im Repository.

Nachbau unter Windows im technischen Worktree mit Lua 5.1 und Python 3. Jeweils einen neuen Ausgabeordner benutzen. Die Versionsdateien kommen aus dem Commit, alle Tests lesen das ausgepackte Paket. Für Vergleiche zusätzlich die E.1- und D-Pakete und die unveränderten Eingaben der beiden Referenzreihen verwenden.

```powershell
$build = 'e2be2fc0a90fecc8a5310d8f68060db72c57b67f'
$tools = 'tools/forever-ah-phase2'
$dest = 'reports/tests/forever-phase5-14f/rebuild'
& "$tools/Build-Phase2.ps1" -Phase5 -Commit $build -OutputDirectory $dest
```

`VerifyAdvisor514F.lua` verwendet das vorhandene UI-Modell. `VerifyRules514F.lua` nutzt den E-Läufer. `Compare514F.py` ruft den unabhängigen rationalen Aufzähler aus `Economic514E.py` auf. `VerifyPerformance514F.lua` und `Measure514F.py` liefern die gruppierten Messwerte. Die genaue Zuordnung der lokalen Belege steht im Ergebnisbericht. Zurücksetzen erfordert hier keinen Eingriff in das Spiel. Es wurde ausschließlich lokal gebaut.
