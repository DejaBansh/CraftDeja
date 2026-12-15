# CraftDeja 4.x · Berufsdaten und persönlicher Skillweg

**1.0.0-phase5.13 · 16.12.2026 · isolierter Test auf Forever 1.60.1, Build 71427, Interface 16001**

[Bedienung und Rückbau](PHASE513_LIVE.md) · [5.11 live](PHASE511_ACCEPTANCE.md) · [5.12 Abdeckungsmatrix](PHASE512_DATA.md) · [Ergebnisse](evidence/forever-phase5-13-tests.txt) · [Manifest](evidence/forever-phase5-13.json)

## Was sich für den Spieler ändert

Über `/cdj-ahphasefive` und **BERUF SKILLEN** führt ein eigener Weg vom aktuell erfassten Beruf zum Ziel. Ein Klick auf den Beruf wechselt zwischen den erfassten Berufen. Standard ist niedriger wirtschaftlicher Verbrauch. Weitere Ziele sind wenig Zukaufgeld, zuverlässigere Farben und wenige Aktionen. Die Ansichten Skillweg, Material, Vergleich und Preisbedarf teilen dieselbe Rechnung. Wer Taschenmaterial für etwas anderes braucht, trägt dessen ID und Menge unter Reservieren ein. Null hebt die Reservierung auf. Nach Änderungen an Vorrat, Preisen, Skill oder Voraussetzungen neu berechnen.

**75/75 ist ein Ausbildungsstopp.** Bei einem höheren Wunschziel endet die Route spätestens an der heutigen Grenze. Für Alchimie Horde ist der Hinweis auf Stufe 10 und Yelmak für den Rang bis 150 ein Kataloghinweis. Vor dem Rangwechsel am Lehrer Angebot und Gebühr prüfen. Ein höherer Rang oder eine kostenpflichtige Rezeptfreischaltung wird nie vorausbezahlt oder als erlernt behandelt. Innerhalb des bereits bekannten Weges sind keine neuen Lernkäufe nötig. Unbekannte Gebühren außerhalb des Wegs bleiben offen. Es gibt keine automatische Herstellung, keine Käufe und keinen Verkauf.

## Konkreter Weg zum Nachrechnen

Kontrollmodell mit echten Alchimierezepten, Skill 23/75, Ziel 28. Modellannahme: beide Rezepte bekannt, eine erfolgreiche Herstellung je Punkt. Ein Silberblatt und eine Friedensblume in der Tasche, 320 Kupfer verfügbar. Die Kräuterpreise sind kontrollierte Teststaffeln. Die verwendeten Mindestwerte für Silberblatt und Friedensblume entsprechen dem 5.11-Replay. Der Preis des Maguskönigskrauts ist simuliert. Kein gemessener Skillanstieg.

| Abschnitt | Arbeit | Gesamtbedarf | Zukauf in Kupfer | Verbrauch in Kupfer |
|---|---|---|---:|---:|
| 23 bis 25 | 2 × Elixier der schwachen Verteidigung 7183 | 2 × 765, 2 × 2447, 2 × 3371 | 56 | 84,8 |
| 25 bis 28 | 3 × Schwacher Manatrank 2331 | 3 × 785, 3 × 2447, 3 × 3371 | 93 | 103,2 |
| Gesamt | 5 Aktionen | 5 Phiolen einmal beschafft | 149 | 188 |

Einkauf für den ganzen Weg: 1 Silberblatt zu 18, 4 Friedensblumen zu 21, 3 Maguskönigskraut zu 10 und 1 Gebinde mit 5 leeren Phiolen zu 17. Es bleiben 171 Kupfer. Der Verbrauch liegt bei 37,6 Kupfer je modelliertem Punkt. Die drei übrigen Phiolen aus dem ersten Schritt werden im zweiten vollständig verbraucht. Ein Wechsel erst bei 26 erhöht den Zukauf auf 157. Fünf Elixiere würden 173 kosten. Vollständiges Ausprobieren aller Mischungen in diesem Beispiel bestätigt 149 als Minimum.

Im zweiten kleinen Modell kostet A zunächst 1, danach 40. B kostet 6 und erzeugt ein später für C benötigtes Zwischenprodukt. Zwei B, dann zwei C kosten 12. A, B und ein zusätzlicher grauer B vor C kosten 13. Bei 9 verfügbarem Geld fehlen auf dem günstigsten Weg 3. Acht Preisvarianten gegen eine getrennte vollständige Suche geprüft.

## Daten und Berechnung

- Der Build bindet `src/RoutePlanner.lua` unverändert in einem eigenen Namensraum ein. `SkillData.lua` ergänzt das vorhandene Lernprofil. `SkillPlan.lua` verbindet die Suche mit der Preisstaffel und der Gebindeberechnung aus `OfflineAHProfit.lua`. `SkillView.lua` zeichnet eine wiederverwendbare Seite mit sechs Zeilen. Keine Änderung an der Spieler-Laufzeit. Der Aufruf des Planers, Umblättern, Filtern und Reservieren sind rein lokal.
- Für jede Berechnung werden Rang und Skill des eigenen Berufs sowie die zugelassenen Rezepte geprüft. Aktuelle Clientinformationen haben Vorrang. Offene Lernzustände, tatsächlich gesperrte Rezepte, Konflikte, unbekannte Schwellen und ungeklärte Pflichtreagenzien werden nicht stillschweigend freigegeben. Ohne passendes Client-Schema können Katalogzutaten ein gekennzeichnetes Szenario liefern. Die Seite mit Lernständen ist sitzungsbezogen. Die gespeicherten alten Profile ersetzen sie nicht.
- Planbare Kosten sind diagnostisch. Nur eine zum Build und zum ermittelten Realm-/Regel-/Fraktionskontext passende Übersicht bis 900 s liefert Schlüssel. Nur eindeutige Commodity-Vollkeys mit positivem Level ohne Suffix oder Haustier sind für den Materialpfad zulässig. Keine Preisübernahme aus der Übersicht. Bei fehlender eindeutiger Zuordnung oder ungeklärtem Einzelauktionspreis bleibt eine Lücke, einschließlich `multi_price_unknown`. Der bestehende Detailstore verlangt vollständige, konsistente Zeilen, passenden Markt, exakten Schlüssel, Quelle `forever_native_diagnostic`, maximal 600 s Alter und Zeitpunkt ab der Übersicht. Letzte offene Versuche sperren den Wert. Zeilen mit eigener Beteiligung oder Accountkennzeichnung sind ausgeschlossen. Zeitangaben beziehen sich auf die Aufnahme des Plans. Attribution und Frische bleiben unbestätigt. Historie, externe Preise und Produktionskalkulation bleiben getrennt.
- Die Suchmaschine startet mit dynamischen Kostenpfaden und vergleicht vollständige Ketten und begrenzt viele Zustände pro Skill. Höchstens sechs Zustände je Zwischenziel und Suchlauf, 1.600 gezählte Erweiterungen der begrenzten Suche. Zusätzlich die vorhandene Startsuche und bis zu 512 Kettenknoten. Bei mehr als 20 Kandidaten bleiben pro Skill und Farbe die zwei günstigsten bekannten Ausgangsrezepte in der Vorauswahl. Ein vollständiger Weg hat Vorrang vor Teilwegen. Fehlende Werte kennzeichnen vorläufige Wege. Diese Suche garantiert kein globales Minimum. Der zuverlässigere Modus minimiert zuerst grüne, dann gelbe Punkte. Die Farben sind qualitative Angaben. Grau liefert keinen Fortschritt. Rechenannahme ist ein erfolgreicher Schritt pro Punkt, keine gemessene Erfolgsquote oder Zusage über Mehrfachpunkte. Nach einem Fehlversuch erneut rechnen.
- In der Reihenfolge des Wegs gehen bereits produzierte Einheiten und frei verfügbare Taschenbestände vor Zukäufen. Keine implizite Bank und keine doppelte Anrechnung. Nur per passendem Schema bestätigte Ausgaben in ihrer unteren Stückzahl werden gutgeschrieben. Zusätzliche Eigenfertigung wird gegen den Einkauf geprüft, wenn ein erlerntes Rezept schon grau ist. Ein bevorzugter Lieferweg je Zwischenprodukt, maximal fünf Ebenen, Zyklenschutz und Arbeitsgrenze. Gemischte Einkaufs- und Fertigungsstrategien sind nicht erschöpfend abgedeckt. Einkaufsmengen und Wiederbeschaffung werden separat gegen die kumulativen Staffeln gerechnet. Abschnitte zeigen Differenzen der kumulativen Kosten. Das verhindert Mehrfachnutzung der billigen Stufe. Die vollständige Aufschlüsselung entsteht nur für den gewählten Weg.
- Bei 3371 gilt die bestehende fraktionsbezogene Händlerreferenz, auf Horde modelliert 17 Kupfer für fünf Stück. Zahlungen in ganzen Kupfer, gesicherte Fünfergebinde anteilig in Fünfteln. Für andere Händlerartikel ohne belastbare Gebindezuordnung gibt es einen Hinweis statt einer erfundenen Packung. Ein vollständiges AH-Angebot kann dort als eigene Einkaufsalternative dienen. Keine pauschale Rabattannahme aus dem Spielerstatus.
- Falls die bestätigten Restprodukte geeignete Detailpreise haben, zeigt der Vergleich ein separates Verkaufsszenario zum Minimum mit modellierten 5 % je Stück, abgerundet. Keine automatische Preisabfrage dafür, kein garantierter Absatz, keine Vorfinanzierung. Keine Verrechnung mit Startkapital.
- Nur der ausdrückliche Klick auf **Preise prüfen** übergibt fehlende eindeutige Ziele des gewählten Wegs, der Alternative und der weiteren Kandidaten in dieser Reihenfolge an den vorhandenen Hybridpfad. Das ist der manuelle Detailauftrag dieser Sitzung. Keine weiteren Favoriten als Beifang. Der reguläre persönliche Scan mit Favoriten bleibt unverändert. Maximal 29 Ziele, 0,50 s Pause, 128 Detailzeilen, bestehende Bindung, Ready/Bids, Nachlauf, Teilabschluss und Rückbau. Kein Wiederholungsauftrag. Der Übersichtsscan und die Detailabfrage bleiben in getrennten Sitzungen.
- Planungsversuche haben einen eigenen begrenzten Bereich im bestehenden Testjournal, maximal sechs pro Format zusätzlich zu den Scannerläufen. Der Desktop-Exporter erkennt `Skill` mit Kosten, Fünfteln, Materialzuordnung, Schritten, Zeitbedarf, Abbruch oder Preisbedarf. Keine Übertragung von privaten Daten nach GitHub.

## Fehlerbehebung und Messungen

Die Übersicht hat nach dem AH-Öffnen eine Momentaufnahme gehalten. Spätere Änderungen von Gebotsdaten, Drosselung und Suchzustand konnten fehlen. Die genaue Sperre des früheren Live-Klicks ist aus dem TXT nicht rekonstruierbar. Der Guide verarbeitet jetzt Bereitschafts-, Browse- und Kampfereignisse, beobachtet Tab und Suche im sichtbaren Fenster, fasst Ereignisse kurz zusammen und prüft bei Bedarf fünfmal nach. Er trennt Sperrgründe und prüft nochmals beim Klick. Kein zusätzlicher Suchaufruf. Der Werkstattbereich trennt Einkauf, Restgeld, Verbrauch, Gebinde, Wiederbeschaffung, Erlös, wirtschaftliches Netto, Marge und Rendite. Kleine negative Werte und Details des gewählten Rezepts wurden mitgeprüft.

Der vollständige Vergleich steht in [5.11](PHASE511_ACCEPTANCE.md). Im endgültigen 5.13-Modell mit 96.000 identischen Losen lagen Rohlesen und Verifikation bei 137/185 ms für 30 FPS und 138/185 ms für 120 FPS. Die simulierten Zeiten bis zum letzten Prüfgetter waren 27,850 und 7,900 s. Gegenüber 5.11 blieb der nach GC gehaltene Scanaufwand bei 1.331,7 KiB. Der umfangreichere Katalog erhöht die Modellbasis um etwa 2,6 MiB. Keine belegte Live-Beschleunigung. Die vollständige Verifikation wurde beibehalten.

Skill 50 bis 125 für fünf synthetisch vollständig gelernte Berufe mit echten Katalogen auf Windows Lua 5.1.5. 53 bis 65 ms einschließlich Seitenprojektion, 26 bis 31 Arbeitsblöcke, höchste gemessene Suchscheibe 3 ms, nach GC 553 bis 1.244 KiB zusätzlich. Heap vor GC schwankt. Die Scheiben prüfen nach einer Coroutine-Fortsetzung auf 1,3 ms oder 128 Fortsetzungen. Es gilt eine zusätzliche Grenze von 600 Blöcken oder 0,7 s gemessener Arbeit. Keine harte Obergrenze für einen einzelnen Getter, den synchronen Profilaufbau oder das Zeichnen. Der Abbruch verwirft den Suchzustand und entfernt den offenen Einmaltimer. Keine Leerlaufarbeit. Reale Anzeige, Bildrate und Schritte im Spiel bleiben zu prüfen.

## Reproduktion und Sicherung

Lokale Basis `12223ebd5a6d7c66fa4074e9c4f92d22a1fc7b7a`, Build `b84b9fe116e6369e926d0b56a7725b55c4b6bc19`. Eigene öffentliche Sicherung `codex/craftdeja-4x-phase513` auf dem freigabefähigen 5.11-Baum `59d8975a26decae13828d7c8636f9baf9dcf8bcc`. Die Commit-IDs der getrennten Historien unterscheiden sich. Der Paketinhalt lässt sich mit den 32 Eingabeblobs des Manifests prüfen. Kein Merge mit development.

```powershell
$commit = git rev-parse HEAD
& ./tools/forever-ah-phase2/Build-Phase2.ps1 -Phase5 -Commit $commit -OutputDirectory reports/tests/rebuild
$root = 'reports/tests/rebuild'
$pkg = Get-Content "$root/PACKAGE.json" -Raw | ConvertFrom-Json
if ((Get-FileHash "$root/$($pkg.package)").Hash -ne $pkg.sha256) { throw 'ZIP' }
Expand-Archive "$root/$($pkg.package)" "$root/exact"
$addon = "$root/exact/CraftDejaForeverAHPhaseFive"
lua51 tools/forever-ah-phase2/VerifySkillData.lua $addon
lua51 tools/forever-ah-phase2/VerifySkillPlan.lua $addon
lua51 tools/forever-ah-phase2/Verify.lua $addon phase5 "$root/model.lua" none watch
lua51 tools/forever-ah-phase2/CompareReplica.lua $addon
```

Der vollständige Windows-Spielertest lief mit `tools/Test-CraftDeja.ps1 -Profile release -SkipBuild` auf unveränderten Spielereingaben. Die lokalen historischen Rohberichte und Kontosicherungen für Zusatzvarianten werden nicht mitgeliefert.
