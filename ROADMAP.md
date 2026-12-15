# CraftDeja — nächste Schritte

**15.12.2026 · Phase 5.10.** Persönliche Wirtschaftlichkeit und Marktbeobachtung im separaten Testaddon installiert. Historie ausdrücklich nur lokal zum Testen. Als Nächstes praktische Abnahme und erst danach 5.11 mit 7/30-Tage-Bereichen, Ausreißern und erklärbaren Hinweisen. Kein automatischer Kauf, keine Absatzableitung. Die nachstehende ursprüngliche Beschlussfassung bleibt als historische Grundlage erhalten. [Bericht](docs/AH_NATIVE_FOREVER_PHASE5_10.md)

Stand: 15.12.2026. Funktionsstand und Quellenzuordnung: [PROJECT_STATE.md](PROJECT_STATE.md).
Priorisierte Planung; Abnahmekriterien und Belege: [docs/OPEN_ITEMS.md](docs/OPEN_ITEMS.md).

## Native Forever-Testlinie: beschlossene Folgeplanung vom 15.12.2026

Tim hat Favoriten, Kategorien, Marktbeobachtung und spätere trendgestützte Kaufhinweise als Erweiterung angenommen. Die Umsetzung folgt auf die Live-Abnahme von Phase 5.9. Diese Planungsentscheidung ändert weder den installierten Teststand noch die aktuell deaktivierte Historie oder produktive Preisverwendung.

### Aktueller Haltepunkt: Phase 5.9

Der gemeldete lokale Stand und die noch offene GitHub-Zuordnung stehen in [PROJECT_STATE.md](PROJECT_STATE.md). Laut Übergabe ist `1.0.0-phase5.9` installiert; die positive Live-Prüfung des Lernprofils und der Bestandsanrechnung steht aus.

1. Im betreffenden Charakter den eigenen erlernten Beruf öffnen und die vollständige Rezeptliste abwarten.
2. Einmal `/cdj-ahphasefive profile` ausführen und die Profilansicht als Screenshot sichern.
3. Profil gemeinsam auswerten und ein geeignetes, bestätigt erlerntes Rezept mit tatsächlich vorhandener Zutat auswählen.
4. Erst danach den gezielten weiteren Live-Test anhand der passenden Phase-5.9-Anleitung festlegen. Bis zur Profilauswertung keinen neuen AH-Scan starten.
5. Positiven Taschenabzug an einer realen Planberechnung bestätigen; ein bloßer Bestandswert oder ausschließlich Nullbestände genügen dafür nicht.

Offene Abnahmen: NATIVE-59-PROFILE und NATIVE-59-STOCK in [docs/OPEN_ITEMS.md](docs/OPEN_ITEMS.md).

### Folgepaket A: Favoriten und Marktbeobachtung

Ein zusammenhängendes, nutzbares Entwicklungspaket nach der Phase-5.9-Abnahme:

- Einzelgegenstände und bei Bedarf genaue Varianten als Favoriten speichern; normale handelbare Gegenstände sind unabhängig von Rezepten auswählbar.
- Die tatsächliche AH-Kategoriehierarchie des installierten Forever-Clients verwenden. Jede Ebene ist auswählbar und umfasst ihre Unterkategorien, beispielsweise Waffen, Einhandwaffen und Einhandäxte, soweit dies dem Clientbaum entspricht.
- Gespeicherte Filter, zunächst insbesondere Qualität und Stufenbereich, sowie eigene benannte Gruppen aus Einzelgegenständen und Kategorien anbieten.
- Favoriten standardmäßig kontoweit speichern; Marktbeobachtungen nach Markt und vergleichbarer Gegenstandsvariante trennen. Mehrfachzugehörigkeit führt nicht zu Doppelabfragen.
- Die bestehende native Warteschlange wiederverwenden. Rezept- und Gegenstandsziele teilen sich höchstens 29 tatsächlich gesendete Detailabfragen; 0,50 Sekunden Zusatzpause und 128 Ergebniszeilen bleiben erhalten.
- Breite Kategorien liefern Kandidaten. Geprüfte, zurückgestellte und ausgeschlossene Positionen sowie die tatsächliche Abdeckung sichtbar ausweisen.
- Auswahl, Filter, Gruppen und Wiederöffnen erzeugen keine AH-Sendung. Keine zusätzlichen dauerhaften Hintergrundabfragen und keine verdeckte Folge von Scanbatches.
- Im beauftragten Paket eine begrenzte Beobachtungshistorie ergänzen und prüfen. Qualifizierte Daten aus regulär vom Nutzer gestarteten Scans erfassen, während die spätere Trendbewertung noch entwickelt wird.
- Zeitpunkt, Markt, Scanherkunft, bestätigte Vergleichsidentität, Preisbasis, Angebotsmenge und Datenqualität speichern. Unklare Preise, insbesondere `multi_price_unknown`, ergeben keinen numerischen Verlaufspunkt; fehlende Beobachtungen sind keine Nullpreise.
- Kompakte Kennzahlen und Tagesaggregate mit begrenztem Speicher und begrenzter Bereinigungsarbeit nutzen. Vorhandene Daten erneut anzuzeigen erzeugt keine neue Beobachtung. Übersichtshinweise und bestätigte Detailpreise bleiben unterscheidbar.
- DE/EN, übersichtliche Münzwerte, Datenalter und konkrete Gründe erhalten.

Abnahme: Favoriten und jede Kategorieebene lassen sich wiederherstellen und korrekt auflösen; identische Ziele werden dedupliziert; Budget und bisherige Preis-/Variantenprüfungen bleiben wirksam; UI-Bedienung erzeugt keine zusätzlichen Sendungen; Historie trennt Märkte, Varianten und Qualitätszustände und bleibt im Speicherrahmen. Modell- und Live-Belege getrennt ausweisen.

### Folgepaket B: Verläufe und begründete Kaufhinweise

Während echte Beobachtungen entstehen, die Auswertung als nächstes zusammenhängendes Paket entwickeln:

- Zunächst 7- und 30-Tage-Ansichten, beobachtete Preisbereiche, Angebotszahl, Streuung, Beobachtungstage, Lücken und Aktualität anzeigen.
- Tagesbeobachtungen sinnvoll gewichten; viele Scans an einem Tag ersetzen keine Wochenhistorie.
- Vergleichbare Einzelgegenstände bewerten. Kategorien zeigen ihre Mitglieder; ein durch wechselnde Zusammensetzung verzerrter Durchschnitt aller Waffen ist keine Preiszeitreihe eines Gegenstands.
- Aktuelle, eindeutig geprüfte Angebote mit einem nachvollziehbaren historischen Vergleichsbereich vergleichen. Ein Aufwärtstrend allein genügt keiner Kaufempfehlung.
- Hinweise begründen, beispielsweise „unter Vergleichsbereich“, „Aufwärtstrend beobachtet“ oder „zu wenig Vergleichsdaten“. Gebühren und bestehende Preisunsicherheiten in Szenariorechnungen berücksichtigen.
- Angebotshistorie nicht als nachgewiesene Verkaufshistorie behandeln. Verschwundene Auktionen beweisen für sich genommen keinen Verkauf; Verkaufsgeschwindigkeit und künftiger Erlös bleiben ohne passende Belege unbekannt.
- Vorläufige Einordnung nach etwa sieben unterschiedlichen Beobachtungstagen und längere Vergleiche nach zwei bis vier Wochen als zu prüfende Startregeln betrachten. Die tatsächliche Datenqualität entscheidet; seltene Gegenstände können länger unbewertbar bleiben.
- Keine garantierten Gewinne, unbelegten Verkaufswahrscheinlichkeiten oder automatische Käufe ableiten.

Abnahme: Datenlücken, veraltete Preise, einzelne Ausreißer, dünne Märkte, Variantenwechsel und widersprüchliche Preisbezüge führen zu nachvollziehbaren Einschränkungen. Simulierte Verläufe dienen der Funktionsprüfung; eine Live-Trendfreigabe benötigt geeignete echte Beobachtungen.

### Nächster Astra-Auftrag: vollständig sichern und synchronisieren

Der nächste fachliche Auftrag umfasst ausdrücklich die Sicherung und normale Synchronisierung des zugehörigen Entwicklungsstands. Für das zusammenhängende Paket wird Codex/Astra mit hoher Denkstufe empfohlen.

1. Arbeitsordner, Repository, tatsächliche Fetch-/Push-Remotes, Branch, HEAD und offene Änderungen prüfen; den aktuellen GitHub-HEAD von `development` erneut abrufen.
2. Die Herkunft der gemeldeten Phase-5.9-Commits `f55e58d` und `5d89ee7` sowie ihre Beziehung zum abrufbaren GitHub-Stand nachvollziehen. Den lokalen 4.x-Stand nicht durch den älteren 3.9-Stand ersetzen.
3. Vor der Synchronisierung den vollständigen zugehörigen lokalen Entwicklungsstand einschließlich benötigter nicht versionierter Projektdateien wiederherstellbar sichern. Private Spielstände, Addonbackups und Zugangsdaten geschützt lokal bewahren.
4. Quellcode, Tests, reproduzierbare Testdaten, aktuelle Projektdokumentation und geeignete Prüfnachweise gemeinsam versionieren. Große lokale Pakete und Backups gemäß Projektregeln erhalten; ihre Pfade und Prüfsummen im Übergabenachweis führen.
5. `ROADMAP.md`, `PROJECT_STATE.md`, `DECISIONS.md`, `CONTINUE.md`, `TEST_RESULTS.md` und den Nachweisindex nach tatsächlichem Befund konsistent pflegen. Die jetzt beschlossene Planung übernehmen; Implementierung und Live-Abnahme nicht vorwegnehmen.
6. Den eindeutig zugeordneten Entwicklungsstand committen und nach normalem Abgleich auf `development` pushen. Falls die Historien nicht direkt zusammenpassen, den vollständigen lokalen Stand zunächst über eine passende vorhandene oder zusätzliche Sicherungsreferenz bewahren und die Abweichung dokumentieren. Keine erzwungene Überschreibung oder eigenständige Zusammenführung verschiedener Entwicklungslinien.
7. Nach dem Push den Remote erneut lesen: vollständigen Commit, Branch, relevante Dateiinhalte und Version prüfen. Lokale Sicherung, Commit, erfolgreicher Push und Remote-Prüfung einzeln ausweisen. Ein fehlgeschlagener Push bleibt ein offener Punkt.
8. Diese Sicherungsfreigabe umfasst keine Release-Tags, CurseForge-Veröffentlichung, Zusammenführung nach `main`, eigenständige Live-Ausführung oder produktive Preisfreigabe.

Der Quellenabgleich ist unter NATIVE-SOURCE-SYNC in [docs/OPEN_ITEMS.md](docs/OPEN_ITEMS.md) erfasst. Die nachfolgenden Planungen der 3.9-Linie bleiben als bestehender Projektkontext erhalten; sie ersetzen den aktuellen Haltepunkt der nativen Testlinie nicht.

## Priorität 1 · Forever-Lehrerdaten und Navigation

1. **Import und Zielwahl sind im Arbeitsstand.** Rang- und Rezeptangebote aus 17 Forever-Builds liegen mit Quelle und Zuordnung vor. Im Spieler-Guide hat das exakte Angebot im offenen Lehrerfenster Vorrang. Die Karte bleibt bei einer Stufensperre geschlossen. Ungeprüfte Fernziele erfordern einen Klick. [Quellenprüfung](DATA_SOURCES.md#forever-trainer-database-source-audit-2026-12-01)
2. **Live-Abnahme bei Eunice.** Kochkunst 75/75 unter und ab Charakterstufe 10 prüfen. Nach dem Lernen muss der Guide bei 75/150 fortsetzen. Einen Alliance-Lehrer und einen Rezeptlehrer mit eigener Standortreferenz dazunehmen. [Offene Abnahmen](docs/OPEN_ITEMS.md)
3. **Offene Angebote und Zugänge abgleichen.** Zuerst Rangwechsel ohne gesicherte Quelle pro Fraktion prüfen, dann Lehrrezepte ohne importierten Standort. Bestehende Quellen und gezielte Trainerfenster zum Abgleich heranziehen. Buch-, Quest- und Spezialisierungswege gesondert nachvollziehen. [Abdeckungsbericht](docs/evidence/forever-trainer-coverage.json)

## Vor dem Performance-Durchgang

- **Messingkonsole im Forever-Client abnehmen (GUIDE-BRASS).** Entwurf A ist im lokalen Testbuild. Hauptaktion, Münzfarben und lange Texte bei kompakter und aufgeklappter Ansicht prüfen. Beim Wechsel auf eine neue verfügbare Aktion den einmaligen Sprite-Impuls prüfen.

## Anschließend im Guide

- **Abschnittsgrund und Kochstellen-Einblendung abnehmen (GUIDE-SECTION-REASON).** Beim nächsten Kochlauf nach AH-Scan Beschriftung und Folgerezept prüfen. Vorhandenes Feuer und eigenes Lagerfeuer für Schließen und erneutes Öffnen des Fensters nutzen.
- **Rezeptumwege abnehmen (RECIPE-TRAVEL).** Kochkunst 20 in Undercity mit Glitschhautmakrele prüfen. Einen Vergleich mit belegtem Preisvorteil und eine Rezeptquelle mit günstigem AH-Angebot prüfen. Entscheidung, Kartenaufruf und einmaligen Sprite-Impuls im Forever-Client abnehmen.
- **Berufswechsel mit vorhandener Route abnehmen (GUIDE-PROFESSION-SWITCH).** Auf Deja Buh von Ingenieurskunst 75/75 zu Kochkunst 1/75 wechseln, den Kochschritt bis zum Feuer prüfen und anschließend zur Ingenieursroute zurückkehren.
- **Händlerkarte im Forever-Client abnehmen (NAV-VENDOR-MAP).** Automatische Karte, Ausschnitt, Zielmarker und manuelles Wiederöffnen sind im Emulator geprüft. Beim Händlerbesuch und Mengenänderungen soll die Karte geschlossen bleiben.
- **Fortsetzung nach dem Stufenhinweis abnehmen (RANK-LEVEL-ALERT).** Die Rangmeldung ist bei Ingenieurskunst 75/75 und Kochkunst 225/225 im Forever-Client geprüft. Fortsetzung ab der jeweiligen Charakterstufe bleibt offen.

## Arbeitsfolge nach dem Addon-Scan vom 29.11.

Basis: development, e0808fe, 3.9.0-beta.28. Statische Sichtung aller 63 Lua-Dateien unter src, vertiefte Prüfung von Ereignissen, Guide, Händler und Zielbeständen. Der Vergleich identischer Acht-Zeilen-Blöcke ab 250 Zeichen zwischen verschiedenen Laufzeitmodulen (ohne Datentabellen, äußere Leerzeichen entfernt) ergab keine Treffer. Mehrfach ausgeführte Arbeit entsteht hier auch durch verschiedene Aufrufwege. Die Laufzeitwirkung ist noch zu messen.

| Reihenfolge | Aufgabe und Codebeleg | Abnahme |
|---|---|---|
| 1 | Ausgangswert in WoWLua erfasst. Mit aktiver Auffüllung 40 Angebotsabfragen in zehn Sekunden Leerlauf, ohne Auffüllung 0. Beide Varianten rufen dabei die Guide-Ansicht zehnmal auf. | Teilkauf und Händlerwechsel korrekt. Vollständige Messreihe unter [Testnachweise](TEST_RESULTS.md). Vergleich mit üblichem Addonset in Forever offen (PERF-MERCHANT). |
| 2 | **Lokal abgeschlossen.** Guide und Auffüllung teilen den Angebotsstand des geöffneten Händlers. Beim Kauf werden Preis und Verfügbarkeit erneut geprüft. | Im WoWLua-Vergleich bei aktiver Auffüllung 40 → 0 Angebotsabfragen in zehn Sekunden Leerlauf und 36 → 6 bei drei Updates. Teilkauf, Angebotswechsel, volle Taschen und Händlerwechsel geprüft. Live-Vergleich offen. [Testnachweise](TEST_RESULTS.md) |
| 3 | **Lokal abgeschlossen.** Der Guide baut pro Händler-Ereignisfolge eines Frames nur den gemeinsamen Endzustand auf. Die Zielbestandsvorschau folgt im selben Frame. | WoWLua prüft Händlerwechsel, Preisänderungen in derselben Ereignisfolge, nachgeladene Daten, Teilkauf und Sichtbarkeit. Die Ingenieursaktion bei Daniel Bartlett und der echte Giftauftrag bleiben verfügbar. Live-Abnahme offen. [Testnachweise](TEST_RESULTS.md) |
| 4 | **Lokal abgeschlossen.** Erweiterte Zielbestandssuche prüft Katalogzutaten einmal pro Item-ID und Listenaufbau. Die periodische Suche nach der Auctionator-Kaufansicht läuft bei geöffnetem AH. | Im WoWLua-Suchtest mit 96 Rezepten sinken die Katalogabfragen pro Aufbau von 192 auf 2. Kaltes Öffnen, Tippen, Itemdaten, Rezeptlernen, Berufswechsel und native Herstellung sind separat geprüft. [Testnachweise](TEST_RESULTS.md) |
| 5 | **Aktueller Stand akzeptiert.** Testbuild `d0b1208f` installiert. Rangmeldungen bei Ingenieurskunst 75/75 auf Stufe 1 und Kochkunst 225/225 auf Stufe 28 live geprüft. | Vollständige Live-Nachtests bleiben unter LIVE-24 und COOK-6610 offen. Beide Abläufe bestehen in WoWLua. [Testnachweise](TEST_RESULTS.md) |
| Hochgeladen | **Stabiler Release 3.9.2.** GitHub Actions erfolgreich. CurseForge-Datei 9933249 angenommen, CDN-ZIP per SHA256 geprüft. | Öffentliche Dateianzeige prüfen. Die Beschreibung wird separat in der Author Console gepflegt. [Release-Workflow](https://github.com/DejaBansh/CraftDeja/actions/runs/46458136476) |

Für die Bearbeitung: Sol · Mittel für Messungen und isolierte Änderungen, Hoch für Käufe mit zeitversetzten Ereignissen und widersprüchliche Guide-Zustände.

- **Beschaffung und Serien (PROC-27)** im Forever-Client abnehmen. Beim Händler und im AH dieselbe Rezeptvorschau mit dem aktiven Beruf prüfen. Beim grünen Zauberstab und bei Kochkunst den Einkauf und die tatsächlich vorbereitete Serie vergleichen.

- **Zielbestände im Hauptfenster (STOCK-UI):** Berufsübergreifende Liste, neue Rezepte,
  `/reload`, Charakterwechsel und verfügbare Bezugswege in Forever prüfen. Einen
  Auffüllauftrag beenden und den Wechsel zwischen Materialwahl und Optionen nachstellen.

1. **Live-Abnahme beta.26 (ENG-300-LIVE, GUIDE-DEV):** Kauf/Post/Händler/Craft, den
   Übergang 75/75 → 75/150 und eine Herstellung ohne Skillpunkt im Forever-Client
   gegen die Checkliste in TEST_RESULTS.md prüfen. Für die höheren Ränge bei Bedarf
   einen passenden Testcharakter einsetzen.
2. **Materialquellen (LIVE-25):** Bank/AH-Auswahl, Post und native Zwischenherstellung
   unter echten Forever-Bedingungen prüfen.
3. **Kompatibilität (LIVE-24, UI-LIVE):** Undercity-Gesamtfluss, Giftzugang, Bank mit TSM
   sowie Workshop/Guide mit realem Addonset und Skalierungen abnehmen.
4. **Release-Nachpflege (PUB-DESC):** Option D mit aktuellen Live-Medien vorbereiten und die freigegebene Seite zu einem separaten Auftrag
   in der Author Console übernehmen. Öffentliche Vorschau und Kurzbeschreibung prüfen.
5. **Datenqualität (DATA-STATIONS, DATA-VENDORS, NAV-TRAINER-MAP):** Verifizierte Forever-Standorte und
   Quellenherkunft ausbauen. Wöchentlichen externen Händlerrezept-Diff erst mit belastbarer
   Datenquelle und fachlicher Freigabe einrichten. Kein globaler Ingame-Poll.
   Abgleich der wirksamen Quellenkategorien vom 30.11.2026: **466 von 466** Lehrrezepten haben mindestens einen hinterlegten Lehrerstandort. Die elf ursprünglichen Lücken sind im Arbeitsstand geschlossen. Im Forever-Client folgen die Abnahmen der Waffenschmied-Lernschwellen und Camping-101-Schritte. Für weitere Datenarbeit können anschließend Quellen pro Rezept sowie Händler- und Stationsstandorte einzeln abgeglichen werden. [Quellen und Prüfumfang](DATA_SOURCES.md#weaponsmithing-and-camping-101-follow-up)
   Der Stationsabgleich enthält 64 aktive Amboss- und Schmiedepunkte für sechs Fraktionshauptstädte und acht weitere Orte. Normale Kochstellen und Lagerfeuer erhalten einen Hinweis mit freier Feuerwahl. Ergänzungen priorisieren ortsgebundene Stationen, Zephras Isle und Belege für Zugang und Instanzebene. Nächster Live-Nachweis: vorhandene Kochstelle und eigenes Lagerfeuer, mehrere Schmieden in einer Stadt, Kupferrohr am Amboss in Undercity und das richtige Alchemielabor. [Stationsquellen](DATA_SOURCES.md#city-and-town-station-references-2026-11-30)
6. **Wirtschaftlichkeit (MODEL-VALIDATION):** Skillchancen und komplette Routen mit echten
   Beobachtungen/unabhängigen Referenzfällen validieren. Noch fehlende Rang-/Reise-/Werkzeugkosten
   sowie optionale riskante AH-Verkaufserlöse gesondert konzipieren.
7. **Produkt und Rückmeldungen:** Werkstattbanner von Option D einbinden (PROMO-HERO). Echte Durchlaufaufnahme, strukturierte Nutzerfälle und
   verständliche Preis-/Quellennachweise priorisieren; keine unbelegten Rankings/Ersparnisse.

Übergabestruktur und Projektcheck sind umgesetzt; technische Prüfung: docs/PROJECT_CONTEXT.md.
Der Guide-Teststand ist lokal als Release-Profil zur Live-Abnahme installiert.
Frühere Wünsche bleiben im [Archiv](docs/archive/2026-11-17-handoff/ROADMAP.md).
Bei Wiederaufnahme mit Code abgleichen: alte Checkboxen können inzwischen teilweise erfüllt sein.
