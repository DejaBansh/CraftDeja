# CraftDeja — geltende technische Entscheidungen

## 18.12.2026 · Phase 5.14H.1 · Live-Abnahme auf 71542

Die spätere separate Freigabe galt für vier manuelle Einzelversuche und ist verbraucht. [Beobachtungen und Grenzen](docs/PHASE514H1_LIVE.md) bleiben buildbezogen. Der Punkt zählt zum Startskill 78. Aus 1/4 folgt keine Skillchance. Die passive Prüfung mit null AH-Sendungen begründet keine Transportfreigabe.

## Historischer Offline-Stand · 18.12.2026 · Phase 5.14H.1 · Forever 71542

Die [Funktionsprüfung in Market.lua](docs/PHASE514H1_METHOD.md) ist getrennt von der Herkunft der Datensätze. 71542 erhält nur passive Pfade, keine AH-Sendeberechtigung. Keine Übernahme früherer Angebote, Detailpreise ohne Buildbeleg oder alter Versuche als aktuelle 71542-Belege. Historische Daten bleiben gespeichert.

## 18.12.2026 · Phase 5.14H · Projektbilanz und Materialreserve

Projekt je Charakter, Fraktion, Markt, Build, Beruf und Ziel. Schema 1 mit 24 Projekten und je 16 letzten Bewegungen. Keine rückwirkenden Ausgaben. Übereinstimmende Geld- und Warenbewegungen dürfen einen plausiblen Einkauf zeigen. Ohne eindeutige Quittung bleibt die Buchung offen. Der Restplan verwendet den neuen freien Taschenstand. Simulation, Verkaufsbuch und beobachtete Herstellung bleiben getrennt. Nur vollständige Serien mit belegtem Verbrauch zählen, Einzelpunkte nur bei Einzelbeleg.

Keine höheren Suchgrenzen. Wiederverwendung einer Kurzbewertung nur innerhalb derselben vorbereiteten Preisgrundlage. UI-Aufwand separat vom Sitzungsmaximum. Manuelle Fensterposition hat Vorrang. Neue Position und Projekte sind Zusatzfelder der isolierten Testdaten. Die produktive Addonlinie und die Ersteinrichtung bleiben unverändert.

[Ergebnisse](docs/PHASE514H_RESULTS.md) · [Methode](docs/PHASE514H_METHOD.md) · [Matrix](docs/PHASE514H_MATRIX.tsv) · [Nächster Schritt](docs/PHASE514H_HANDOVER.md)

## 17.12.2026 · Phase 5.14G · Spielerführung und Messwerte

Eine gültige Planversion für Übersicht und Reiter. Auch bei raw_match keine Ableitung zukünftiger Farbbänder aus einem einzelnen Konfliktpunkt. Letzter Anbieter ist nur Orientierung. NPC-Vergleich, Kapitalbedarf und bestätigte Einnahmen getrennt. Sitzungsmaximum vor Verdrängung in ganzen ns speichern, erste Gleichstandsstelle behalten. Keine Rekonstruktion historischer Maxima aus Teildaten.

[Prüfergebnisse](docs/PHASE514G_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514G_METHOD.md)

## 17.12.2026 · Phase 5.14F · Persönlicher Berufsberater

Der Berater projiziert den abgeschlossenen, aktuell gültigen Skillweg einmal pro Auftrag. Übersicht und Reiter verwenden dieselbe Generation. Nur der eigene Beruf mit expliziter Rezeptbestätigung erlaubt eine unmittelbare Herstellangabe. Andernfalls wird zwischen Materialdeckung und offener Prüfung unterschieden. Das +1-Modell bleibt von Reserven hypothetischer Chancen getrennt.

Die Gewinnstrategie schützt bei Konkurrenz um Platz drei den günstigsten belegten finanzierbaren Brutto-Präfix an diesem Platz. Keine zweite Suche. Die Breite bleibt sechs, das gemeinsame Budget 1.600 Expansionen. Der reine NPC-Vergleich berücksichtigt nur eingesetzte eigene Ware und passende Reste. Er ist keine Marktpreisfreigabe. Echte Zahlungseingänge erfordern weiterhin einen eigenen Beleg.

[Prüfergebnisse](docs/PHASE514F_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514F_METHOD.md)

## 17.12.2026 · Phase 5.14E.1 · Händlerankauf und Planverlauf

Für 71427 gelten Leerstring und die konkret beobachtete Kennung `INVTYPE_NON_EQUIP_IGNORE` für zulässige ungebundene Standardstapel. Bei ungeklärten Varianten, Kontext oder Preis erfolgt keine Gutschrift. Bestandswert, Erlös der neu geplanten Menge, Gebindezahlung, wirtschaftlicher Verbrauch und verbuchter Zufluss bleiben getrennt. Nur belegte Mindestwerte lassen die genaue Gewinnrechnung offen. Der Detailring bleibt bei 16 Blöcken, eine eigene Spur hält bis zu 48 zusammengefasste Kurzstände. Keine zusätzliche AH-Sendung.

[Prüfergebnisse](docs/PHASE514E1_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514E1_METHOD.md)

## 17.12.2026 · Phase 5.14E · Verkauf und Nettokosten

Erst das Skillziel erreichen. Im optionalen Modus `profit` beeinflusst nur eine geeignete Verwertung die Wegwahl. Die Differenz des bewerteten Endbestands zwischen zwei Zuständen verhindert, dass ein später verbrauchtes Produkt zugleich als verkauft zählt. Überschuss ohne Fortschritt darf die Strategie nicht künstlich verlängern. Offene Eingänge finanzieren keine Beschaffung. Ohne vollständige Belege bleibt die Nettosumme offen. Eine Preiszeile oder ein Goldereignis genügt nicht für eine Projektbuchung. Begrenztes Buch je Charakter, Markt und Build. Volle offene Bereiche sperren neue Einträge. Keine neue AH-Abfrage durch Anzeige oder Bilanz. Die Breite sechs und das gemeinsame Budget von 1.600 Expansionen bleiben erhalten. Die Näherung kann bessere Alternativen verlieren.

[Prüfergebnisse](docs/PHASE514E_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514E_METHOD.md)

## 17.12.2026 · Phase 5.14D · Skillweg unter Unsicherheit

Die geschützte Ein-Punkt-Route erhält Vorrang im gemeinsamen Budget von 1.600 Expansionen. Der optionale Zustandsgraph wählt vor dem Zufallsergebnis und berücksichtigt die wirtschaftliche Folge eines Fehlversuchs. Gebühren werden nur am erreichten Erwerb verbucht. Reserven entstehen über gemeinsame Pfade. Nur geprüfte Regeln oder qualifizierte Schätzungen können eine finanzierbare nächste Modellaktion in die Planung bringen. Die ausdrücklichen 50/75-Prozent-Szenarien bleiben von echten Bestellungen getrennt. Beobachtete Farben und Summen liefern keine Wahrscheinlichkeiten. [Verfahren und Quellen](docs/PHASE514D_METHOD.md) [Technischer Bericht](docs/PHASE514D_RESULTS.md)

## 17.12.2026 · Phase 5.14C.1 · Herstellung und Skillziel

Ab C.1 bezeichnet die Sitzung die Herkunft. Identische fachliche Kontexte dürfen über Sitzungen beschreibend verglichen werden. Unbekannte Modifikatoren und das Ende des Skillstands beim ersten Gewinn sperren eine Prognose. Schema 1 bleibt erhalten. Nur abgesicherte Einzelwerte gelangen in Schema 2 ins Histogramm. Serien gewinnen keine künstlichen Einzelwerte. Berechnen bestätigt ein Ziel. [Technischer Bericht](docs/PHASE514C1_RESULTS.md)

## 17.12.2026 · Phase 5.14C · Skillchancen und Reserven

Farbe, canSkillUp und numSkillUps liefern keine freigegebene Prozentformel. Getrennte Beobachtungen je Kontext und Sitzung. Wilson-Intervalle rein diagnostisch. Nur zugeordnete Abschlüsse zählen. Unklare Serien und Abbrüche getrennt führen. Gesamtquantil und Materialdeckung unterscheiden. Beim Einkauf den gesamten Bedarf je Item bepreisen, einmalige Gebühren einmal belasten. Eine Reserve bleibt eine freiwillige Modellansicht.

[Technischer Bericht und gemeinsamer Lesetest](docs/PHASE514C_RESULTS.md)

## 17.12.2026 · Phase 5.14B.2 · Robuste Gesamtwegsuche

Erlernte Intervalle mit identischer Kostenrechnung vor optionaler Suche sichern. Budget über die Restdistanz verteilen. Breitenkürzung kennzeichnen. Keine Wertuntergrenze aus Preislücken. Bei Gleichstand weniger Freischaltungen. Privater Standardexport unter Dokumente/CraftDeja-Testberichte.

[Belege und gebündelter Live-Test](docs/PHASE514B2_RESULTS.md)

## 16.12.2026 · Phase 5.14B.1 · Lokales Korrekturpaket

Lehrer-Produktlinks über den Ausgabeindex und unabhängige Kontextmerkmale auflösen. Keine Freischaltung aus Produkt, fehlendem Listeneintrag oder historischem Angebot allein. Aktueller Gebindepreis vor statischer Annahme. Bei lückenhafter Bewertung werden Zahlungsdeckung, Fehlmengen und wirtschaftlicher Wert getrennt behandelt. Bedienzustand überlebt eine fachliche Neuberechnung. Kompakte Sitzungssummen bleiben unabhängig von Detailrotation erhalten. Standardexport der letzten abgeschlossenen Sitzung, Archiv bei Bedarf mit --archive.

[Prüfergebnisse, Grenzen und Live-Test](docs/PHASE514B1_RESULTS.md)

## 16.12.2026 · Phase 5.14B · Erwerb und Ausbildung

Aktive Besuchsbelege von statischen und historischen Hinweisen trennen. Keine Namenszuordnung oder ungeprüfte Übernahme früherer Rabatte. Verzicht auf das Rezept, Ersatz des konkreten Angebots und Finanzierbarkeit getrennt über vollständige Wege bewerten. Trainingskosten einmal pro neuem Rang. Keine Erhöhung des Laufzeitbudgets.

[Technischer Bericht, Prüfnachweis und Testanleitung](docs/PHASE514B_RESULTS.md)

## 16.12.2026 · CDJ-514A · Vorrang des Berechnungskerns

Einrichtung einfrieren. A bis F aus der aktuellen Roadmap hat Vorrang. Die produktive Routensuche bleibt getrennt. Das isolierte Testaddon verwendet ein gemeinsames Rechenbudget für Baseline, Freischaltungen und Kaufgrenzen. Nur gleiche zukünftige Bestände, Verpflichtungen und Kosten dürfen zusammengeführt werden. Jede Kürzung kennzeichnen. Eine Modelllösung belegt keine tatsächliche Skillchance.

Fünftelkupfer für Verbrauch, ganze Kupfer für Zahlungen. Anfangskapital ohne Erlöse. Je Vorlage die strikte Preisgrenze unabhängig vom Geldbeutel berechnen. Unsichere Quellen liefern Hinweise. Nur positive Eigenbestands- und Zugangsbelege erlauben die jeweilige Nutzung. Keine neuen Scans durch Planung.

[Entwicklungsbericht und Testanleitung](docs/PHASE514A_RESULTS.md) · [Auftrag](docs/PHASE514A.md)

## Historischer Stand vor 5.14A

**16.12.2026 · Skillplanung im Testaddon** · Der unveränderte Routensucher wird isoliert an den persönlichen Materialbedarf gebunden. Die Gesamtrechnung konsumiert Bestände und Preisstaffeln nur einmal. Nur bestätigte Ausgaben liefern Zwischenprodukte. Keine erfundenen Skillchancen, Rangkosten oder Einkaufsreichweiten. Ein Auftrag für offene Schlüssel verwendet denselben manuellen AH-Zugang und dessen Limits. Die Historie bleibt getrennt. Das Spielerpaket bezieht daraus keine Preise.

[Technischer Bericht 1.0.0-phase5.13](docs/AH_NATIVE_FOREVER_PHASE5_13.md) · [Bedienung und Rückkehr](docs/PHASE513_LIVE.md)

## Stand bis Phase 5.11 · frühere Prioritäten und offene Prüfungen

**5.11** · Darstellung in Guide und WatchView, Historie und Trendwerte in Trends, bestehende manuelle AH-Queue. Zwei Sitzungen bis zur belastbaren Abgrenzung von Altantworten. Lokale Detailbeobachtungen getrennt nach Markt, Vollkey, Variante und Preisbasis. Gleiche Tagesgewichtung, keine Auffüllung und keine Kaufempfehlung. Frühere Stilvorgaben sind aufgehoben.

[1.0.0-phase5.11 · 15.12.2026 · Technischer Bericht](docs/AH_NATIVE_FOREVER_PHASE5_11.md) · [Bedienung und Rückkehr](docs/PHASE511_LIVE.md)

Stand: 15.12.2026. Dauerhafte Gründe und Grenzen; aktuelle Ergebnisse stehen in TEST_RESULTS.md.
Die vollständige Entscheidungshistorie bleibt im [Archiv](docs/archive/2026-11-17-handoff/DECISIONS.md).

## 15.12.2026 · Favoriten, Marktbeobachtung und Trends

**Produktpriorität.** Günstiges Berufsleveling ist der primäre Einstieg. Herstellung, Handel und Marktanalyse ergänzen den Skillpfad. Die [Roadmap](ROADMAP.md) legt die Reihenfolge fest.

**Designentscheidung vom 15.12.2026.** CraftDeja erhält ein eigenständiges, professionelles Erscheinungsbild und später ein eigenes Logo. Die bisherige Goblin-Optik und Option D sind als Designvorgaben aufgehoben. Vorhandene Grafiken bleiben bis zum bewussten Austausch erhalten. Konkrete Gestaltung im Designbereich entwickeln, freigegebene Entscheidungen für die technische Umsetzung dokumentieren. Bestehende Funktionen erhalten, Darstellung modular von Berechnung und Transport trennen.

- **Favoritenmodell:** Einzelgegenstände/Varianten, gespeicherte Kategorien auf jeder Ebene und eigene Gruppen. Eltern umfassen ihre Unterkategorien; gleiche Detailziele werden zusammengeführt. Tatsächliche Forever-Kategorien und DE/EN verwenden.
- **Gemeinsame Infrastruktur:** Rezept- und beliebige Gegenstandsziele verwenden dieselbe native Queue mit dem bestehenden gemeinsamen Detailbudget. Filter und Darstellung lösen keine zusätzlichen AH-Sendungen aus.
- **Beobachtung vor Bewertung:** Begrenzte qualifizierte Historie mit dem Favoritenpaket ergänzen, damit während weiterer Entwicklung echte Beobachtungstage entstehen. Markt, Variante, Preisbasis und Datenqualität bleiben getrennt. Unklare Preise erzeugen keinen numerischen Trendwert.
- **Aussage der Daten:** Beobachtete Angebote belegen keine allgemeinen Verkäufe. Ein Preisanstieg allein genügt keiner Kaufempfehlung. Aktuelle Unterbewertung nur gegenüber einem nachvollziehbaren Vergleichsbereich anzeigen; fehlende Daten, Ausreißer und unbekannte Verkaufbarkeit bleiben sichtbar.
- **Geltungsumfang:** Die Planungsfreigabe aktiviert keine Funktion im installierten Build. Produktive Preisfreigabe und automatische Käufe folgen daraus nicht.
- **Quellen.** Der gesicherte 4.x-Stand ist in [PROJECT_STATE.md](PROJECT_STATE.md) verankert. Vor jedem Auftrag development und die zugehörige technische Basis abgleichen. Keine eigenständige Zusammenführung oder Veröffentlichung.

## Bestehende technische Entscheidungen

- **Zielbestandssuche.** Die Prüfung von Katalogzutaten gilt pro Listenaufbau. Beim nächsten Aufbau werden Namen und Typen erneut aus dem Client gelesen. Beim Tippen wird die vorhandene Kandidatenliste gefiltert.

- **Händlerangebote.** Guide und Auffüllung übernehmen den Angebotsstand aus den Händlerereignissen. Der Bestand wird weiterhin separat ausgewertet. Vor einem Materialkauf wird das konkrete Angebot erneut gelesen, damit Preis, Menge und Verfügbarkeit zum bestätigten Klick passen.

- **Guide bei Händlerereignissen.** Die Transaktion wird synchron verarbeitet. Die Vorschau übernimmt den letzten Zustand der Ereignisfolge beim nächsten UI-Frame. Ein Händlersignal löst allein kein erneutes Einlesen der Berufsliste aus. Dafür gelten die nativen Berufs- und Datenereignisse.

- **Rezeptbücher im Auktionshaus.** CraftDeja öffnet die Angebote und zeigt beobachtete Preise oder Händlergrenzen als Orientierung. Spieler wählen und bestätigen den Kauf im Blizzard-AH. Eine Kaufmeldung wird über die beobachtete Auktions-ID zugeordnet. WoW Forever 71139 blockiert den Aufruf von CraftDeja aus dem Rezeptfenster.

- **Spezialisierte Lernrezepte.** Den Lernzugang über die aktuell gelernte Spezialisierung im Client prüfen. Lernschwelle und Skillfarben getrennt pflegen. Für Camping 101 gelten die Quest-IDs pro Beruf und Fraktion. Eine angenommene Quest verwendet den belegten Abgabe-NPC. Direkte Lehrangebote werden als eigene Bezugsquelle geführt.

- **Lehrerwahl.** Ein eindeutig identifiziertes Angebot im offenen Lehrerfenster steuert die Aktion. Beim Rang verwenden wir die Kombination aus Beruf und Rangobergrenze. Kauf und Preis werden beim Spielerklick erneut am konkreten Angebot geprüft. Nur bei einem bekannten NPC mit passendem Rangangebot kann bei fehlendem Link der eindeutige Name aus den Zauberdaten des Clients herangezogen werden. Historische Fernziele bleiben auf ausdrücklichen Kartenaufruf beschränkt. Der Import übernimmt Beobachtungen mit Herkunft. Fehlende Zeilen beweisen keine Entfernung des Angebots.

- **Mehrmenge bei AH-Einzelauktionen.** Ein größeres Los kommt infrage, wenn kein Angebot innerhalb der benötigten Menge und des Preislimits verfügbar ist. Der Gesamtpreis muss in das Budget der offenen Stücke passen. Die Aktion zeigt die tatsächliche Kaufmenge und den Gesamtpreis. Die Bestätigung derselben Auktions-ID bucht die gesamte Kaufmenge zur Post.

- **Kompakter Guide und Optionen.** Beide Ansichten verwenden dieselbe Kopfzeile, Materialpalette und Texttasten. Das Werkstattpult wird als beschrifteter Eintrag im Zahnradmenü angeboten. Die reguläre Itemgrafik bleibt beim Rezept sichtbar.

- **Meisterpult im Addon (23.11.2026).** Die freigegebene Vorschau verwendet dunkles Walnussbraun für Fensterflächen (`#34271F`), Sattellederbraun für die Haupttaste (`#65412B`), mattes Messing für Kanten (`#C3A672`) und Creme für Text (`#F2EBDD`). Griffmulde und Präzisionsschieber ergänzen die Haupttaste. [Designreferenz](docs/assets/mockups/meisterpult/index.html)

- **Nachvollziehbare Kosten:** Kosten pro erwartetem Skillpunkt, Materialverbrauch und zusätzlicher
  Goldbedarf getrennt. Eigener Bestand ist wirtschaftlich nicht kostenlos. Händler-Mindestwert nur
  mit bestätigter Ausbeute; negative Netto-Schätzungen sind kein Gewinnversprechen. Unbekannt bleibt
  unbekannt, Lerngebühren einmalig. Kein uneingeschränktes globales Routenoptimum behaupten.
- **Stabile Aufträge:** Snapshot-basierter begrenzter Routenvergleich; vollständiger Vergleich am
  Rezept-/Rangwechsel oder ausdrücklich, keine Wiederholung nach jedem Bag-/Preisereignis.
  Intermediates reservieren, keinen Verkauf später verbauter Zutaten anrechnen.
- **Leichte Aktualisierung:** Native Craftserie erhält gezielte Fortschrittsupdates. Preisbursts
  zusammenführen, Metadateninteresse indizieren, unmögliche Kandidaten früh ausschließen.
  Keine schweren Vollscans oder neuen permanenten Diagnose-/Marktscan-Schleifen.
- **Explizite Materialwahl:** Eigenbestand/AH, native Alternativzutaten und bestätigte eigene
  Konversionen je Abschnitt/Produktionsauftrag. AH-Wahl reserviert alten lokalen Bestand.
  Keine erfundene Austauschbarkeit, variable Ausbeute oder unbewiesene Konversionskette.
- **Native Bestätigung:** Geschützte Herstellung über Originalbutton; Käufe pro bestätigter
  Aktion frisch prüfen, keine Doppelanfrage nach Timeout. Manuelle AH-Mengen bleiben erhalten;
  Auctionator nur über öffentliche APIs, eigene unveränderte Listeneinträge synchronisieren.
- **Berufs-/Rangidentität:** Ranglimit vor Zielabschluss, Fortsetzung erst nach nativ erhöhter Grenze.
  Aktiver Auftrag vor Giftangeboten; Gifte nur Schurke plus native Freischaltung.
  Keine Rezept-/Rangzuordnung aus Namensähnlichkeit. Mot-Fallback nur belegte Kombination
  11071/7771/6345 plus exakte Clientidentität ohne Mehrdeutigkeit, Gebühr live beobachten.
- **Quellen und Orte:** Rezeptlehrer brauchen Rezeptbeleg; Nähe/Rang allein reicht nicht.
  Für Trainerziele sind NPC, einzelne Lernleistung und deren Voraussetzungen belegpflichtig. Ein passendes aktuelles Angebot im geöffneten Fenster hat Vorrang. Historische und abgeleitete Quellen bleiben erkennbar.
  Nächsten bekannten geeigneten Punkt aus vergleichbaren Daten wählen, keine kürzeste Reisezeit
  versprechen. Stationen nur passend zur nativen Anforderung/Karte/Ebene/Instanz; fehlende Daten
  sichtbar. Referenzdaten, tatsächliche Besuche und Herkunft/Lizenzen unterscheiden.
  Optionale Rezeptumwege mit gelerntem Weg bis zum selben Skillziel am zusätzlichen Geldabfluss messen. Betrachte einen ohnehin nötigen Händlerbesuch als gemeinsamen Stopp. Bis zu 15 Prozent Aufpreis im AH sind bei ersparter Reise möglich. Eine optionale Reise braucht eine Wahl im Guide, bevor die Karte aufgeht.
  Gewöhnliche Kochstellen und Lagerfeuer nur als de/en Popup-Hinweis behandeln. Die Feuerwahl liegt beim Spieler. Die native Rezeptbereitschaft entscheidet über den nächsten Schritt.
- **Konten/Gilde/Bank:** Aufträge realm-/fraktionsgebunden; eigene Twinks mit Rezept-/Skillbeleg.
  Gilde opt-in, begrenzte kanonische Zwischenprodukte, bestätigte Konditionen/Zusage, keine Bestands-
  oder Golddaten im Protokoll. Persönliche Banktransfers explizit, Mengen beidseitig bestätigen;
  Account-/Gildenbank nicht stillschweigend einschließen. Anzeigeunterdrückung ändert keinen Auftrag.
- **Ansichten:** Hauptfenster/kompakter Guide projizieren denselben Auftrag. DE/EN, konkrete CTA,
  optionale Details, proportionale Assets. Einmaliger sichtbarer Bereitschaftsimpuls; kein Dauerblinken.
  Einkaufs- und Herstellabschnitte zeigen ihren tatsächlichen Begrenzungsgrund in einer kurzen Beschriftung. Die Kochstellen-Meldung animiert das Fenster einmal pro Öffnung.
  Im kompakten Guide hat der zuletzt eingelesene eigene Beruf Vorrang vor gespeicherten Routen für andere Berufe desselben Charakters. Die Route bleibt gespeichert und kann beim Zurückwechseln weiterlaufen.
- **Zielbestände:** Ein Ziel je fertigem Gegenstand und Charakter. Fehlmenge zählt bestätigte
  Taschenstücke. Händlerstapel und feste native Rezeptmengen runden die nächste Aktion.
  Alte Giftziele erst nach bestätigter Ausgabe zuordnen. Einmalige Zusatzproduktion bleibt getrennt.
  Die Liste speichert clientbestätigte Rezepte pro Charakter. Berufszauber sind Hinweise
  und werden über Lernstatus, Berufszuordnung und Ausgabe geprüft. Vollständigkeit und
  tatsächliche Herstellbarkeit folgen aus dem geöffneten Berufsfenster.
- **Release:** Spielerpakete release-only ohne Dev-Runtime/automatische Instrumentierung.
  Exakte Tags und versionierte DE/EN-Texte nach passendem tatsächlich veröffentlichtem Vorgänger.
  Offizielle Upload API, keine blinden POST-Retries. Hauptbeschreibung manuell über Author Console.
- **Datenpflege:** Wöchentlicher externer Händlerrezept-Diff benötigt Herkunfts-/Lizenzprüfung.
  Siebentägige lokale Lernkostengültigkeit ist kein globaler Händlerabgleich.
- **Übergabe:** Kurzer aktueller Einstieg, eindeutige Dokumentzuständigkeiten, strukturierte Belege.
  Historie archivieren statt aktuelle Zustände mehrfach kopieren. Code/Git/Hashes vor Notizen prüfen.

## 23.11.2026 · Materialreserve und Rezeptbeschaffung

Skillchancen bestimmen den erwarteten Einkauf. Zusätzliche Reserve und eine längere native Serie brauchen jeweils eine Spielerentscheidung. Bei Rezepten ist der AH-Aufpreis auf 15 % gegenüber einem belegten Händlerpreis begrenzt. Ein ohnehin anstehender Besuch beim selben Anbieter lässt den Aufpreis entfallen. Die Vorschau bis 300 führt einen eigenen Vergleich und ändert das laufende Auftragsziel nicht.

## 21.11.2026 · Gestaltung der CurseForge-Projektseite

Die damalige [Designreferenz D](docs/assets/marketing/2026-11-21-curseforge/D/desktop.html) bleibt als historischer Beleg erhalten. Die Designentscheidung vom 15.12.2026 ersetzt die bisherige Stilvorgabe.

## 26.11.2026 · Synchroner Bankscan durch dirty-Debounce ersetzt und geschlossen geprüft

Bei geöffneter Bank führt `BAG_UPDATE_DELAYED` und jedes andere Zustandsänderungsereignis nur noch `state.dirty = true`; kein Ereignis setzt das Debounce-Intervall zurück. Der eigentliche Scan läuft über den bestehenden 0,3-Sekunden-Debounce in `inventoryTick`. `BANKFRAME_CLOSED` und `PLAYER_LOGOUT` sind unmittelbare synchron geschaltete Pfade (`captureInventory` direkt), damit Bankbestände beim Schließen nicht veraltet oder verloren gehen; `BANKFRAME_OPENED` geht dagegen über das Debounce wie die übrigen Ereignisse. Der Debounce-Scan konsumiert die ausstehende Anfrage zu Beginn (`dirty = false`, `elapsed = 0`); ein während des Scans neu ausgelöster dirty bleibt erhalten, statt am Ende des Captures überschrieben zu werden. Keine Einschränkung von `state.tracked` und keine Veränderung anderer Performance-Bereiche. Regressionstests (InventoryDebounceSuite) decken Burst, Bank schließen mit und ohne API-Verfügbarkeit, Logout, Missed-Capture, Craft-Busy-Defer, voller Dispatch-Pfad, Bank-open-Pfad sowie Mixed-Event-Cadence und den Re-Dirty-Fall ab.

## Historische Notiz des Sicherungsstands 5.10

**15.12.2026 · Phase 5.10.** Für diesen Test autorisierte isolierte accountweite Favoriten und begrenzte Beobachtungshistorie. Markt, Schlüssel, genaue Variante und Mengenbasis trennen. Keine Übersicht als Detail, keine Preisfreigabe. 35 UTC-Tage, 512 Reihen, keine zusätzlichen historischen Abrufe. Verbrauch in Fünftelkupfer, Zahlung in ganzen Kupfern. Aktuelles eigenes Lernprofil entscheidet. GitHub-Sicherung getrennt, kein Zusammenführen divergierender Linien. [Bericht](docs/AH_NATIVE_FOREVER_PHASE5_10.md)
