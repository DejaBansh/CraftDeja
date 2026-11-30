# CraftDeja — nächste Schritte

Stand: 30.11.2026. Funktionsstand: PROJECT_STATE.md.
Priorisierte Planung; Abnahmekriterien und Belege: [docs/OPEN_ITEMS.md](docs/OPEN_ITEMS.md).

## Vor dem Performance-Durchgang

- **Messingkonsole im Forever-Client abnehmen (GUIDE-BRASS).** Entwurf A ist im lokalen Testbuild. Hauptaktion, Münzfarben und lange Texte bei kompakter und aufgeklappter Ansicht prüfen. Beim Wechsel auf eine neue verfügbare Aktion den einmaligen Sprite-Impuls prüfen.

## Anschließend im Guide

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
| Freigegeben | **Stabiler Release 3.9.2.** Der öffentliche Vergleichsbuild 3.9.1 ist bytegenau abgeglichen. Die DE/EN-Texte und der im Dry Run geprüfte Build sind freigegeben. | Release-Workflow verfolgen und den Status der Datei belegen. Die Beschreibung wird separat in der Author Console gepflegt. [Release-Unterlagen](releases/3.9.2/REVIEW.md) |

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
   Katalogabgleich vom 30.11.2026: 429 von 494 als Lehrrezept eingestuften Einträgen haben mindestens einen hinterlegten Lehrerstandort. Ein separater Durchlauf mit den wirksamen Quellenkategorien nach Datenabgleich findet 455 von 466. Rezept- und NPC-Zuordnung der vier gefundenen Recipe-Registry-Kandidaten mit Karte, Zugang und Fraktion prüfen. [Quellen und Prüfumfang](DATA_SOURCES.md#recipe-registry-forever-comparison-2026-11-30)
6. **Wirtschaftlichkeit (MODEL-VALIDATION):** Skillchancen und komplette Routen mit echten
   Beobachtungen/unabhängigen Referenzfällen validieren. Noch fehlende Rang-/Reise-/Werkzeugkosten
   sowie optionale riskante AH-Verkaufserlöse gesondert konzipieren.
7. **Produkt und Rückmeldungen:** Werkstattbanner von Option D einbinden (PROMO-HERO). Echte Durchlaufaufnahme, strukturierte Nutzerfälle und
   verständliche Preis-/Quellennachweise priorisieren; keine unbelegten Rankings/Ersparnisse.

Übergabestruktur und Projektcheck sind umgesetzt; technische Prüfung: docs/PROJECT_CONTEXT.md.
Der Guide-Teststand ist lokal als Release-Profil zur Live-Abnahme installiert.
Frühere Wünsche bleiben im [Archiv](docs/archive/2026-11-17-handoff/ROADMAP.md).
Bei Wiederaufnahme mit Code abgleichen: alte Checkboxen können inzwischen teilweise erfüllt sein.
