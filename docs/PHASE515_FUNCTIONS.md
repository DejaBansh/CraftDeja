# Funktionskarte für die spätere Gestaltung · Stand 5.14H

Arbeitsgrundlage für den Design-Chat. In H gelten fünf Strategien, fünf Skillreiter, manuelle Entscheidungen, DE/EN, dieselben Sicherheitsgrenzen und die getrennte Diagnose. Die folgende Karte beschreibt Funktionen unabhängig von der späteren Anordnung. [Befundmatrix](PHASE514H_MATRIX.tsv) und [Beobachtungsgrenzen](PHASE514H_METHOD.md) gehören dazu.

|Bereich|Hauptentscheidung|Details und Datenquelle|Bei fehlenden Belegen|Aufwand|
|---|---|---|---|---|
|Übersicht|Was ist mein nächster Schritt?|Eigener Beruf, bestätigtes Ziel, Handlung und verfügbare Menge aus Guide und SkillView|Beruf öffnen oder Ziel bestätigen|Erste erforderliche Planung, gültiges Ergebnis beim Wechsel nutzen|
|Berufserfassung|Welche Kenntnis ist belegt?|Eigene Liste, Skill, Maximum, Lern- und Farbnachweis aus SkillData und Client|Fremde, gefilterte oder widersprüchliche Zustände nicht als erlernt einstufen|Gebündelte Ereignisse und manuelle Erfassung|
|Ziel und Strategie|Welche Zielstufe und welches Kriterium?|Bestätigtes Ziel je Beruf, Profil und Stand aus SkillAttempts und SkillView|Entwurf getrennt, offene Ausbildung zeigt Teilweg|Bei geänderter Eingabe Suche invalidieren|
|Skillweg|Was könnte ich jetzt herstellen?|Nächste vollständige Aktion, Taschenreichweite, Menge im Weg, Fortschritt, Einzelnachweise und Serien aus SkillPlan|Keine Chance aus einer kleinen Stichprobe, Konflikte sperren|Begrenzte gemeinsame Suche|
|Material und Reservierung|Was brauche ich zusätzlich?|Je ID Bestand, reserviert, frei, Verbrauch, Rest, Preisstaffel, Gebinde und Wiederholungsrisiko|Fehlmenge auch bei offenem Preis zeigen|Bei geändertem Bestand neu planen, Seiten aus Cache|
|Vergleich|Weshalb dieser Weg?|Hauptweg, Alternative, Kriterien, Materialdifferenzen aus SkillPaths. Unteransicht Quellen und Konflikte über SkillAccess|Letzter Besuch mit Zeitpunkt, aktuelle Verfügbarkeit offen|Ergebnisse derselben Suche, Zeilengruppen beim Anzeigen vermessen|
|Preisbedarf|Welcher fehlende Preis beeinflusst die Bewertung?|Material, Produkte, Alternativen, Vollkey und übernommener Marktstand|Keine geeigneten Ziele oder kein bereites AH klar begründen|Nur bewusste Freigabe über bisherigen Scanner, keine Sendung durch Anzeige|
|Verkauf & Bilanz|Was hat sich seit Beginn geändert, was würde der Rest kosten?|Projekt, letzte Bewegung, eigene Materialien, geplanter Absatz, Restgebinde, Kapital, NPC-Vergleich, SkillResale und SkillSales|Korrelation plausibel oder offen. Bestätigte Markteingänge nicht pauschal dem Projekt zurechnen|Begrenztes Journal und ereignisbezogene Stichprobe|
|Modelle und Simulation|Welche Zusatzmengen ergäben andere Annahmen?|Minimum, Mittelwert, P80/90/95, Aus/50/75 %, SkillChance und SkillPolicy|Unbelegte Verteilung offen, Mittelwert für Stücke aufrunden|Nur bei geänderter Auswahl, kein Übertrag in die reale Liste|
|Markt und Status|Welche Preise kann ich beurteilen?|Übersicht, Detailstand, Quelle, Alter, Abbruch, Teilabschluss und gemeinsames Budget|Teilstände sichtbar halten, kein abgesicherter Gewinn|Vollscan und Details nur auf ausdrückliche Aktion|
|Favoriten und Gruppen|Was beobachte ich?|Watch und WatchView, Item, exakte Variante, Kategorie, Gruppe, Preislimit|Unklare Kategorie oder Identität anzeigen|Überlappungen deduplizieren, sichtbare Zeilen verwenden|
|Verlauf|Wie aussagekräftig sind bisherige Beobachtungen?|Markt, Vollkey, Preisbasis, Beobachtungstage, Lücken und Trends|Keine aufgefüllten Tage oder Verkaufsannahmen|Lokale verdichtete Reihen, keine Zusatzabfragen|
|Einstellungen|Wie behalte ich meinen Arbeitsstand?|Persönliche Präferenz, Ziel, Position, Reserven der Sitzung|Ungültige Position zurücksetzen, frühere Schemata schützen|Lokale Änderungen. Ersteinrichtung eingefroren|
|Diagnose|Warum fehlt ein Wert oder war ein Schritt langsam?|Journale, Ursache, Kontext, UI- und Planzeit, Export nach regulärem Ende|Unbekannt bleibt offen, Rotation ausweisen|Begrenzte Detail- und Kompaktzählung, kein Dauerprofil|

## Die fünf Auswahlkriterien

Verbrauch günstig bevorzugt den Materialeinsatz mit Gebühren. Wenig Zukaufgeld minimiert erforderliche Zahlungen. Sichere Farben bevorzugt weniger grüne, dann weniger gelbe Schritte, ohne Punkte zu garantieren. Wenige Aktionen vergleicht die Schrittzahl im +1-Modell. Gewinnbringend bewertet den Nettoaufwand mit verfügbaren Informationen und Anfangskapital. Keine Finanzierung aus ungesicherten späteren Erlösen. Datenlücken und Gleichstand erklären, weshalb verschiedene Strategien denselben Vorschlag liefern können.

## Kurze Nutzerwege

1. Eigenen Beruf öffnen, Übersicht aufrufen, Ziel lesen, Skillweg ansehen. Den Sofortschritt und die Menge im Zielweg vergleichen. Die Planung muss auch ohne Marktchart funktionieren.
2. Material auswählen, reservierte Stücke prüfen, bei Bedarf fehlende Mengen und Gebinde lesen. Beim Schließen eines Händlers den letzten Hinweis behalten und das aktuelle Angebot ausblenden.
3. Im Vergleich erst die Materialabweichung prüfen. Quellen und Konflikte nur für die Lernfrage öffnen. Zur bisherigen Seite zurückkehren.
4. Eine Reserveannahme einschalten, die zusätzliche Stückliste lesen, wieder ausschalten. In der Bilanz von der Geldänderung über die Zuordnung zum Bedarf ab jetzt gehen.
5. Favoriten oder Verlauf lokal prüfen. Preisbedarf und Markt als gesonderte Aktionen behandeln. Kein Händler-, Auktions- oder Herstellungsvorgang durch Navigation.

## Vorschläge für 5.15, noch nicht beschlossen oder gebaut

Eine dauerhafte schmale Fläche für den nächsten Schritt und eine ausklappbare Quellenspalte könnten die langen Lehrerlisten entzerren. Bei wenig Platz hätte der freie Blick auf die Blizzard-Schaltflächen Vorrang vor einer zweiten Spalte. Eine getrennte Projektzeitleiste könnte plausible und belegte Vorgänge leichter vergleichbar machen. Vor Festlegung erst native Schrift, Bildschirmmaße und reale Klickwege prüfen. Stile, Logo und mögliche klassische Goblin-Gestaltung bleiben Aufgabe des Design-Chats. Keine Grafik-, Chart- oder Handelsentwicklung in dieser Übergabe.
