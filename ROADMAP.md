# CraftDeja — nächste Schritte

Stand: 29.11.2026. Funktionsstand: PROJECT_STATE.md.
Priorisierte Planung; Abnahmekriterien und Belege: [docs/OPEN_ITEMS.md](docs/OPEN_ITEMS.md).

## Arbeitsfolge nach dem Addon-Scan vom 29.11.

Basis: development, e0808fe, 3.9.0-beta.28. Statische Sichtung aller 63 Lua-Dateien unter src, vertiefte Prüfung von Ereignissen, Guide, Händler und Zielbeständen. Der Vergleich identischer Acht-Zeilen-Blöcke ab 250 Zeichen zwischen verschiedenen Laufzeitmodulen (ohne Datentabellen, äußere Leerzeichen entfernt) ergab keine Treffer. Mehrfach ausgeführte Arbeit entsteht hier auch durch verschiedene Aufrufwege. Die Laufzeitwirkung ist noch zu messen.

| Reihenfolge | Aufgabe und Codebeleg | Abnahme |
|---|---|---|
| 1 | Ausgangswert in WoWLua erfasst. Mit aktiver Auffüllung 40 Angebotsabfragen in zehn Sekunden Leerlauf, ohne Auffüllung 0. Beide Varianten rufen dabei die Guide-Ansicht zehnmal auf. | Teilkauf und Händlerwechsel korrekt. Vollständige Messreihe unter [Testnachweise](TEST_RESULTS.md). Vergleich mit üblichem Addonset in Forever offen (PERF-MERCHANT). |
| 2 | Händlerangebot einmal pro gültigem Angebotsstand lesen. In StockRefill.lua durchsuchen checkMerchant, vendorPurchasePlan und refreshNextStep über merchantStock dasselbe Sortiment. Run.lua ruft vendorBuyTick auch im Sekundentakt auf. Nur die Angebotsdaten wiederverwenden. Taschenbestand, Bedarf und Kaufbestätigung getrennt aktuell halten. | Nach dem ersten Einlesen null weitere vollständige Angebotsscans beim unveränderten Händler im Leerlauf. Preis-, Verfügbarkeits- und Händlerwechsel erkennen. Ziel 20 bei Bestand 12, Teilkauf und volles Inventar liefern weiterhin die richtige Aktion. Vor dem Kauf das konkrete Angebot erneut prüfen. |
| 3 | Guide-Aktualisierungen beim Händler bündeln. UnifiedUI.lua und StockRefill.lua fordern bei MERCHANT_SHOW beide eine erzwungene Aktualisierung an, wenn Auffüllen aktiv ist. Erst nach Verarbeitung des Händlerzustands die Anzeige einmal aufbauen. | Ein sichtbarer Endzustand pro unverändertem Ereignisschub. Kein verlorener Klick, keine Giftaktion im Ingenieursauftrag, kein automatisches Öffnen eines geschlossenen Guides. Bei nachgereichten Angebotsdaten weiter aktualisieren. |
| 4 | Weitere Kandidaten nachmessen. Run.lua prüft jede Sekunde mehrere Teilsysteme. Die Suche in StockRefill.lua durchläuft im erweiterten Suchmodus Taschen und Katalogzutaten. WorkshopStock.lua hält die Kandidaten bereits vor. Kaltes Öffnen, Tippen, neue Itemdaten und geschlossenen Guide getrennt messen. | Nur nachgewiesene Mehrarbeit ändern. Vorher/Nachher mit identischem Inventar prüfen. Neu gelernte Rezepte erscheinen, auch nach Berufswechsel. Während nativer Serien bleiben Vollscans aus. |
| 5 | Gesamtfluss absichern. Nach den gezielten Regressionen vollständige WoWLua-Suite im Release-Profil ausführen. In Forever zuerst Händler → Amboss → Herstellung und Kochkunst 225/225 → Quest 6610 → 225/300 prüfen. | Vergleichszähler, Testbericht und Live-Befunde getrennt dokumentieren. Den nächsten öffentlichen Build nach Freigabe als stabile Version paketieren. |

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
5. **Datenqualität (DATA-STATIONS, DATA-VENDORS):** Verifizierte Forever-Standorte und
   Quellenherkunft ausbauen. Wöchentlichen externen Händlerrezept-Diff erst mit belastbarer
   Datenquelle und fachlicher Freigabe einrichten. Kein globaler Ingame-Poll.
6. **Wirtschaftlichkeit (MODEL-VALIDATION):** Skillchancen und komplette Routen mit echten
   Beobachtungen/unabhängigen Referenzfällen validieren. Noch fehlende Rang-/Reise-/Werkzeugkosten
   sowie optionale riskante AH-Verkaufserlöse gesondert konzipieren.
7. **Produkt und Rückmeldungen:** Werkstattbanner von Option D einbinden (PROMO-HERO). Neues Logo/Icon aus docs/assets/branding/2026-11-17/ bei gewünschter
   Übernahme passend exportieren und getrennt prüfen (BRAND-LOGO). Echte Durchlaufaufnahme, strukturierte Nutzerfälle und
   verständliche Preis-/Quellennachweise priorisieren; keine unbelegten Rankings/Ersparnisse.

Übergabestruktur und Projektcheck sind umgesetzt; technische Prüfung: docs/PROJECT_CONTEXT.md.
Der Guide-Teststand ist lokal als Release-Profil zur Live-Abnahme installiert.
Frühere Wünsche bleiben im [Archiv](docs/archive/2026-11-17-handoff/ROADMAP.md).
Bei Wiederaufnahme mit Code abgleichen: alte Checkboxen können inzwischen teilweise erfüllt sein.
