# CraftDeja 4.x · Phase 5.12 · Berufsdaten für den Skillplaner

16.12.2026 · Isolierter Teststand für Forever 1.60.1, Build 71427, Interface 16001

## Was der Spieler daraus ablesen kann

Das eigene geöffnete Berufsfenster liefert Skill, Maximum und positive Lernbelege. Der Skillbonus bleibt separat. Ein fehlender Katalogeintrag in der Clientliste bleibt offen. Ein tatsächlich gelistetes, eindeutig zugeordnetes Rezept mit `learned=false` ist für diesen Lauf nicht erlernt. Ein wiederhergestellter Hinweis allein trägt keinen aktuellen Skillpfad. Nur ein gültiges Sitzungsprofil desselben Charakters und Builds wird verarbeitet.

Beispiel Alchimie 75/75 laut Screenshot. Der Planer muss am Ausbildungslimit anhalten. Die Rangreferenz für die Horde nennt unter anderem Yelmak, ab Charakterstufe 10 und Berufsskill 50 für das nächste Maximum 150. Die aktuelle Gebühr erfragt der Spieler beim Lehrer. Die älteren Lehreraufzeichnungen zu Spell 3101 in `src/Data/ForeverTrainers.lua` enthalten unter anderem 450 und 500 Kupfer. Daraus folgt kein fester aktueller Preis. Erste Hilfe und Kochkunst verwenden bei 150 Buchhinweise. Beim Kochkunstlimit 225 verweist die Produktlogik auf Quest 6610 ab Stufe 35. Bei fehlender Zuordnung bleibt der allgemeine Hinweis auf den Lehrer.

## Abdeckung

Die Kategorien der Spalten **Kern**, **Teil** und **Offen** schließen sich aus. Gezählt werden Katalogzeilen pro Beruf, unabhängig von einem Charakter. Der Kern verlangt Zutaten, einen Lernskill, nutzbare Farbschwellen mit nicht leerem Skillbereich und eine Produkt-/Mengenreferenz ohne direkten Selbstverbrauch. Teil erfüllt die Skill- und Zutatenkriterien, hat aber keine solche Produktreferenz. Darunter fallen etwa Verzauberungen. Offen umfasst fehlende Zutaten oder Lernschwellen, fehlende oder unplausible nutzbare Farbbereiche und die vier Angelzeilen außerhalb der Herstellungsplanung. Das technische Kriterium für einen nicht leeren Bereich ist ein Lernskill kleiner als die Grauschwelle. Die drei Zusatzspalten zählen separat vorhandene Quellhinweise, gegengeprüfte Farbschwellen und Produktreferenzen.

| Beruf | ID | Gesamt | Kern | Teil | Offen | Lernquelle | Farben geprüft | Produktreferenz |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Erste Hilfe | 129 | 33 | 23 | 1 | 9 | 31 | 0 | 31 |
| Schmiedekunst | 164 | 512 | 386 | 37 | 89 | 422 | 0 | 441 |
| Lederverarbeitung | 165 | 603 | 468 | 56 | 79 | 491 | 0 | 513 |
| Alchimie | 171 | 195 | 165 | 7 | 23 | 172 | 0 | 180 |
| Kochkunst | 185 | 133 | 118 | 2 | 13 | 121 | 0 | 130 |
| Bergbau / Verhüttung | 186 | 18 | 8 | 0 | 10 | 16 | 0 | 17 |
| Schneiderei | 197 | 477 | 393 | 38 | 46 | 392 | 0 | 416 |
| Ingenieurskunst | 202 | 275 | 232 | 21 | 22 | 221 | 0 | 240 |
| Verzauberkunst | 333 | 262 | 54 | 185 | 23 | 209 | 229 | 55 |
| Angeln | 356 | 4 | 0 | 0 | 4 | 4 | 0 | 3 |
| **Summe** | | **2.512** | **1.847** | **347** | **318** | **2.079** | **229** | **2.026** |

Der Kern ist ein Maß für **statische Struktur**. Ob ein Rezept erlernbar, für den Charakter zugänglich oder aktuell ausführbar ist, entscheidet sich separat. 2.026 Ausgabereferenzen ergeben 2.025 frühere Profitzuordnungen, weil 13240 selbst 10577 verbraucht und als Produkt nennt. Vor Korrekturen fehlen 217 Lernschwellen im Katalog. 371 Einträge markieren einen unsicheren Rang, 23 Einträge sind als verborgen gekennzeichnet. Bei 1245246 und 1245250 sind Produkt und Zutaten belegt, der Lernskill fehlt. Diese beiden persönlichen Profitziele erlauben deshalb keinen abgesicherten Skillpfad. Schurkengifte (40) haben einen eigenen Mengenplaner außerhalb dieser 2.512 Zeilen.

## Herkunft und technische Grenzen

- [Datenherkunft](../DATA_SOURCES.md) und [Produktionsplaner](MULTI_STAGE_ROUTES.md). `src/Data/Catalog.lua` und beide Namenstabellen beruhen auf ProfessionDB 1.9.1 für Build 69977 mit lokalen Ergänzungen. `ForeverOutputs.lua` verwendet numerische Referenzen aus What's Training Camelot. `src/Data/ForeverRecipeSources.lua` ergänzt Lernquellen aus den Forever-Berufslisten. `TrainerLocations.lua` liefert Ranghinweise nach Beruf, Maximum und Fraktion. Quellen sind Hinweise. Aktuelle Händlerbestände, Ruf, individuelle Voraussetzungen und tatsächliche Preise bleiben ohne eigenen Beleg offen.
- `src/Client.lua` trennt aktuelle eigene Rezepte und Referenzen. `src/Access.lua`, `Acquisition.lua`, `TrainerNavigation.lua`, `RouteTrainer.lua` und `RouteRequirements.lua` behandeln getrennt Zugang, Lerngebühren, Lehrer und physische Voraussetzungen. Die isolierte Projektion übernimmt die Ausnahmen aus `RecipeSourceCorrections.lua` für drei Camping-Lektionen, die Schmiedeschwellen und Spezialisierung 9787 bei 10003/10007/10011/10015 sowie direkte Lehrer statt Händler bei 10630 und 10632. Nur die bereits erlernte Auswahl verursacht keine neuen Lernkosten. Ungelernte Rezepte sind im Pfad gesperrt. Es gibt keinen pauschalen Erwerbspreis.
- `src/RouteModel.lua` verbindet lokale Bestände, Beschaffungsquellen, Trainingsränge und weitere Charaktere. `RoutePlanner.lua` vergleicht Wege begrenzt über mehrere Abschnitte. `RouteCosts.lua` bilanziert Materialien, `RouteRuntime.lua` hält laufende Entscheidungen an Kontrollpunkten stabil. Der isolierte Test nutzt den Suchkern mit eigener, getrennt geprüfter Preis- und Bestandsbilanz. Keine Übernahme fremder Charakterbestände oder Kauf-, Ausbildungs- und Herstellungsaktionen. Die pauschalen Chance-Annahmen aus `src/Economy.lua` werden nicht als Live-Wahrscheinlichkeiten exportiert.
- Im lokalen 71427-Archiv unter `Interface/AddOns/Blizzard_APIDocumentationGenerated` belegen `TradeSkillUITypesDocumentation.lua` und `TradeSkillUIDocumentation.lua` die Felder von ProfessionInfo, TradeSkillRecipeInfo, CraftingRecipeSchematic und CraftingRecipeRequirement. Relative Schwierigkeit 0/1/2/3 bedeutet optimal/mittel/leicht/trivial. Die Clientliste in `Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua` zeigt qualitative Symbole. Die Zahlen sind keine Prozentwerte. Die Rangansicht trennt skillLevel, maxSkillLevel und skillModifier. Die Cooldownprüfung folgt dem Aufruf in `Blizzard_ProfessionsTemplates/Blizzard_Professions.lua`, Funktion IsRecipeOnCooldown. Die Prüfung umfasst aktive Sperren, Tages- und Ladungsgrenzen sowie bekannte fehlende Werkzeuge, Orte oder Stationen.
- Der Client-Farbwert gilt am beobachteten Skill. Nur wenn eine alternative Rohreferenz am aktuellen Punkt passt, kann sie die ungeprüfte Schwellenreferenz ersetzen. Widersprüche blockieren die Projektion. 7183 hat die Referenz 1/55/75/95. Eine konkrete Steigerungswahrscheinlichkeit ist für keine Farbe aus dieser API abgeleitet. Aus einer Farbe folgt keine Garantie.
- [SkillData.lua](../tools/forever-ah-phase2/SkillData.lua) projiziert mit `page(skill)` jeweils nur den gewählten Beruf. Pro Profilaufnahme nutzt `observe` die bereits gelesene eindeutige Rezeptinfo. `enrich` prüft bis zu zwölf erlernte geeignete Einträge, jeweils höchstens einmal Schema, Anforderungen und Cooldown. Zwischenprodukte zu aktuell relevanten Rezepten erhalten Vorrang. Oberhalb der Grenze bleiben Zusatzinformationen unbekannt. Die Planung kann Katalogzutaten als Szenario nutzen. Dem Zwischenbestand wird nur die untere positive Ausgabemenge eines passenden nativen Item-Schemas gutgeschrieben. Unvereinbare IDs, Selbstverbrauch, ungeklärte Pflichtplätze oder mehrere mögliche Reagenzien verhindern spekulative Zuordnungen. Eine nicht gelesene Werkzeugprüfung bedeutet keine aktuelle Herstellbarkeitszusage. Nach einem Zustandswechsel den eigenen Beruf erneut erfassen.
- Keine neue Ereignisquelle, kein eigener Timer, keine zusätzliche AH-Anfrage und keine geänderte Produktdatenbank. Die Rang- und Lernhinweise sind innerhalb der Datenprojektion verfügbar. Wirtschaftliche Ergebnisse bleiben diagnostisch.

## NATIVE-510-LEARN · Spell 1251750

Im jüngsten Abschnitt des lokalen 5.11-Berichts vom 16.12.2026 um 00:20, SHA256 `E25E271722D2E8791032C3A6AE79C09D1ACE692928879DBBD8102822D4753ACF`, steht für 171 die vollständige Listenquelle GetAllRecipeIDs mit 194/195 gelistet, 3 positiv, 191 negativ, 1 offen. Der konkrete fehlende Eintrag lautet `1251750 | not_listed`. Das zeigt die Abwesenheit auf dieser Seite. Eine serverweite Entfernung ist daraus nicht ableitbar.

Gezielter lesender ID-Abgleich mit den bereits gesicherten Forever-Quellen für 71346, ohne neuen Datenimport:

- LibProfessionDB 1.10.2, `ProfessionDB/Data/Forever/_core/Alchemy.lua`, SHA256 des Archivs `A2BFD3575FE1D7419326D3F9D210C39BCAE17346DE6EAB0AC9D2ECF37E9A0B28`. 194 Spell-IDs. Einzige Mengendifferenz zum lokalen Alchimiekatalog mit 195 IDs ist 1251750.
- Recipe Registry Forever 0.2.5, `RecipeRegistry_Forever/Data/Metadata/RecipeMetadata_Generated.lua`, Archiv `FE4FAB2A829314A2492C1512F3DB5523329AD1FDDC7F716EC336905EBD617A76`. Der Datamining-Eintrag nennt `removed=true`, Produkt 250952, Rezeptitem 250996, Lernskill 180. Katalogzutaten sind 3369 × 2, 8845 × 3 und 8925 × 1. Ältere Hinweise aus `OneForAllSources.lua` auf Händler 248196 und 256729 sind keine bestätigten aktuellen Angebote.
- Keine unabhängigen Mehrheitsstimmen aus ähnlichen Quelldaten bilden. Der Befund bleibt für Build 71427 offen. Keine Löschung, keine künstliche Einstufung als „nicht erlernt“. Ein späterer eindeutiger aktueller Lernbeleg hat Vorrang.

## Nachweis

Im Repository mit Lua 5.1 ausführen. Für die Paketprüfung den entpackten Addonordner als erstes Argument anhängen.

```text
lua51 tools/forever-ah-phase2/VerifySkillData.lua
```

Der [Modelltest](../tools/forever-ah-phase2/VerifySkillData.lua) bestätigt mit den 5.11-Zahlen als Modellvorgabe die Lerntrennung, 75/75, Charakterwechsel, Farben, DE/EN, widersprüchliche Produkte, Werkzeug- und Cooldown-Sperren, Alternativreagenzien und die Matrix. Das Original enthält keine vollständigen Clientobjekte. Der Test rekonstruiert die Rezeptliste aus dem Katalog und dem einen dokumentierten fehlenden Eintrag. Der erste Modelllauf mit 477 gelernten Schneiderrezepten ließ den grauen Leinenstoffballen 2963 aus. Die priorisierte Auswertung berücksichtigt ihn jetzt mit insgesamt zwölf Schemaaufrufen.

Zusätzliche lokale Windows-Lua-5.1-Messung, je 120 Durchgänge im geladenen Quellmodell mit leeren Schemaantworten, ohne native Wartezeit. Alchimie 75/75 mit drei erlernten Rezepten benötigte im Mittel 2,342 ms je vollständiger Modellerfassung und 0,367 ms je Seitenprojektion. Lederverarbeitung 160/225 mit synthetisch 603 erlernten Einträgen benötigte 3,292 und 1,967 ms. Gesamt-Heap des geladenen Testmodells vor den Projektionen 11.958 bzw. 11.970 KiB. Zusätzliche gehaltene Seite nach GC 260,7 bzw. 808,5 KiB. Das sind isolierte Messungen aus dem Testprozess. Reale Clientkosten der neuen Schemaabfragen, Lernzugang, Werkzeugstatus und aktiver Rangaufstieg bleiben live offen.
