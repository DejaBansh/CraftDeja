# Phase 5.14E.1 · Wie ein Händlerankauf in den Plan kommt

Stand 17.12.2026 · Technischer Zweig · Isoliertes Phase-5-Testaddon für Forever 1.60.1.71427, Interface 16001

## Befund am ursprünglichen Paket

Der private TXT-Bericht der manuellen E-Abnahme wurde lokal vollständig gelesen und gegen die vorgegebene SHA256 und Sitzungskennung geprüft. Der Bericht erfasst die Ablehnung, aber keinen Rohwert des Ausrüstungsplatzes. Die gesonderte manuelle API-Abfrage bei Kor'geld lieferte für 5997 einen warmen Cache, Stapelgröße 20, `INVTYPE_NON_EQUIP_IGNORE`, Preis 5 und Bindung 0. Der Tooltip zu 16 Stück zeigte 80 Kupfer. Nur diese Stückbewertung ist hier live doppelt belegt. Für 765, 2447 und 3371 fehlte ebenfalls ein aktiver Ankaufspreis. Der alte Export erlaubt keine sichere Einzeldiagnose dieser drei Fälle.

E verlangte in `SkillResale.vendor` den leeren String im neunten Rückgabefeld. Ein warmer Cache und manuelles Neuberechnen ändern diesen Vergleich nie. Der alte Test stellte nur die leere Form bereit. Der neue Test A scheitert am entpackten E mit `observed nil`. Der erste Lauf erfolgte vor Änderung des Laufzeitcodes.

## API-Vertrag und Prüfgrenzen

Lokale Quellen sind die archivierten Blizzard-Deklarationen zum installierten 71427, insbesondere `ItemDocumentation.lua` bei `C_Item.GetItemInfo` und `ITEM_DATA_LOAD_RESULT` sowie `MerchantFrameDocumentation.lua`. Zusätzlich wurden die konkreten Leser in SkillAccess, SkillPlan, SkillPaths, SkillResale, SkillPolicy, SkillView, ItemAuctions, Client und Watch geprüft.

|Rückgabe ohne pcall|Bedeutung und Prüfung|
|---|---|
|1, 2|Nichtleerer Name und Itemlink mit identischer numerischer ID. Ein Fehler oder eine leere Rückgabe liefert keinen Wert.|
|3, 4, 5|Qualität, Basisstufe, Mindeststufe. Kein Ersatz für die konkrete Variantenprüfung.|
|8, 9|Ganzzahliger Stapel größer eins. Nur Leerstring oder exakt `INVTYPE_NON_EQUIP_IGNORE`. Kein implizites nil, unbekanntes Enum oder Ausrüstungsplatz.|
|10, 11|Icon und Händlerankauf je Einheit. Nur Feld 11, endlicher ganzzahliger Wert ab null. Null ist ein übermittelter Wert und keine Zusage, dass der Händler kostenlose Ware annimmt.|
|12, 13, 14|Klasse, Unterklasse und Bindung. Nur numerisch ungebunden (0).|

`pcall` liefert ein separates Erfolgsflag vor diesen Feldern. Meldet die vorhandene Cache-API etwas anderes als einen booleschen Wert, bleibt die Bewertung offen. Ohne Cache-API ist die vollständige gültige Rückgabe erforderlich. Linkfelder außer der ID und den beiden Darstellungsfeldern 9/10 dürfen nur leer oder null sein. Fremd-ID, Zusätze und Mehrfachlinks werden verworfen. Unbekannte Linkerweiterungen können konservativ zu einem offenen Ergebnis führen. Die Regel bewertet nur die normale Vorlage eines stapelbaren Produkts. Konkrete Tascheninstanzen werden weder inspiziert noch verkauft. Das Modell trennt vorhandene Stücke von der zusätzlichen Produktion.

Der Händlerverkauf an den Spieler nutzt dagegen das Händlerangebot mit Preis pro Gebinde, Menge, Bestand und Zusatzkosten. Die Schablone aus den Händlerdaten entspricht dem beobachteten Fünfergebinde. Bei den übrigen geprüften Lesern wurde kein weiterer belegter Positionsfehler entdeckt. Die strengeren Vollkey-, Einzelauktions- und Bindungsprüfungen bleiben erhalten. Einen Preis aus einer unbekannten Rückgabeform leitet E.1 nicht ab.

## Lebensdauer und Kosten

1. SkillAccess prüft den Besuch gegen NPC, aktuellen Besitzer und Zeit. Für die laufende Planung werden Markt und Auflösungszustand beim Besuch und beim Preislesen verglichen. Eine nicht vorhandene Marktübersicht allein verhindert keinen unabhängigen Händlerwert. Ein erkannter Markt- oder Regelkonflikt sperrt ihn. Die aktiven Marktdaten dieses Besuchs werden nicht in die Händlerhistorie kopiert. Ein anderer Charakter, ein falscher Build, eine zukünftige Zeit oder mehr als 600 Sekunden seit Erfassung liefern keine aktive Gutschrift. Die vorhandene Gültigkeitsprüfung während der Berechnung bleibt aktiv.
2. SkillPaths liest pro Planung jede relevante ID einmal in `m.prices`. Es gibt keinen neuen dauerhaften Preiscache. Referenz und aktuelle Verwertbarkeit bleiben getrennt. `variant` und `multi_price_unknown` haben Vorrang. Ein offener oder geschlossener Händler ändert keine bestätigten Verkaufseingänge.
3. Bei sichtbarem Skillfenster und aktivem Besuch kann nach Abschluss der Planung ein fehlender Cache für Material oder Produkt der bevorzugten Route und ihrer Alternative gezielt angefordert werden. Höchstens 12 unterschiedliche IDs pro erfasstem Besuchsstand, je einmal. Der Status steht vor dem Aufruf auf wartend. Auch eine synchrone Rückmeldung ist so zuordenbar. Nur ein erfolgreicher passender Ladehinweis im gleichen Besuch stößt die bestehende gebündelte Neuberechnung an. Nach Fehlschlag bleibt die manuelle Berechnung möglich. Kein Polling, keine Katalogrunde, keine neue AH-Anfrage.
4. Eine Angebotszeile wird nur einmal aufgeteilt. Eigenverbrauch, Weiterverarbeitung und Reservierungen stehen für den Verkauf nicht zur Verfügung. Händler und AH teilen sich den freien Rest, der Händler bekommt keine zweite Gutschrift für der AH zugeteilte Stücke. Die bisherige Tasche zählt in den Zusatzprodukten mit null. `npc_inventory` zeigt den separaten theoretischen Bestandswert und die rechnerische Summe für den Vergleich.
5. Bei gewinnorientierter Bewertung zählt für eigene eingesetzte Rohstoffe der höhere belegte Wert aus Wiederbeschaffung und der Summe aus anteilig verbrauchtem Zukauf und entgangener Händleralternative. Beide Alternativen werden niemals addiert. Liegt nur ein Live-Ankaufswert ohne vollständige Wiederbeschaffung vor, bleibt der genaue Nettoaufwand offen. Auch die stochastische Bewertung gibt dann keine exakte Zahl für diesen Zweig frei. Synthetisch vollständig gesetzte Opportunitätswerte der alten Vergleichsmodelle bleiben als explizite Modellannahme erhalten.
6. Ganze Händlergebinde belasten die Kasse sofort. Reststücke sind kein Erlös. Startkapital umfasst auch einmalige Zahlungen und gegebenenfalls gebundene Mittel. Nur bei bekanntem Zukauf und vollständig vorgesehener reiner Händlerverwertung zeigt die Verkaufsseite zusätzlich die Geldflussdifferenz. Sie lässt wirtschaftliche Kosten des eigenen Bestands außer Betracht. Die persönliche Bilanz bucht daraus nichts. `SkillSales` und das Suchverfahren bleiben unverändert.

## Diagnose und Begrenzung

`npc` enthält ID, konkreten Status, Cache, Stapel, Slot, Bindung, Stückwert, aktiven Wert und Build. Namen, Links und Exceptiontexte werden dafür nicht übernommen. Ein nichtnumerischer oder ungültiger Preis erscheint als Typ, gültige Null als Zahl. Unter anderem werden `vendor_closed`, `vendor_stale`, `vendor_changed`, `vendor_owner_mismatch`, `vendor_market_mismatch`, `unsupported_build`, `item_cache_missing`, `item_cache_invalid`, `item_info_unavailable`, `item_link_mismatch`, `variant_conflict`, `invalid_stack`, `unsupported_equip_location`, `unsupported_binding` und fehlende bzw. ungültige Preise unterschieden. `npc_flow` und `npc_inventory` dokumentieren die wirtschaftliche Trennung. Die Detailausgabe begrenzt Material- und Produktlisten weiterhin auf je 24 Positionen.

Die bestehende Grenze liegt bei 16 vollständigen Planblöcken mit jeweils maximal 520 Zeilen und 1.024 Zeichen vor Kodierung pro Zeile. `omitted.plans` zählt entfallene Zeilen einschließlich verworfener Überlängen. `plansRotated` zählt entfernte Blöcke. Der alte Test hat 21 Abschlüsse, 16 erhaltene Pläne und 303 fehlende Zeilen. Die Inhalte der ersten fünf vollständigen Pläne sind aus der Datei nicht rekonstruierbar.

Die neue Spur `compact` enthält bis zu 48 Einträge je Sitzung. Die vier vorhandenen Sitzungsplätze bleiben unverändert. Sie enthält Planbereich, Wiederholungen, Zeitfenster, aktive Mikrosekunden, letzte Detail-ID, Beruf, Start/Ziel, Modus, Auslöser, Simulation, erste Rezeptwahl, Aktionen, Geld, Zukauf, Kapital, Verbrauch in Fünftelkupfer, Händler, maximal sechs Material- oder Produktkurzwerte, Untergrenze und Nettozustand. Ein Fragezeichen kennzeichnet einen offenen oder nicht anwendbaren Wert. Der Export erklärt die Reihenfolge der Kurzwerte.

Zusammengefasst werden direkt aufeinanderfolgende gleiche Kurzstände. Eine vollständige Identität sämtlicher Detailzeilen wird damit nicht behauptet. Händler- und Ladewechsel, unvollständige Wege und längere Listen bleiben separat. Fehler unterbrechen die Zusammenfassung und werden wie bisher separat gespeichert. Bei Verdrängung bleiben die erste Zusammenfassung und die jüngsten acht geschützt. Ältere reguläre Einträge weichen vorrangig vor Zustandswechseln. `compactMerged` zählt zusammengefasste Berechnungen, `omitted.compact` die entfernten Zeilen und `compactLostPlans` die dadurch nicht mehr dargestellten Berechnungen. Bei langen Sitzungen sind Verluste bewusst möglich und abzählbar. Kein Schemawechsel an Preisen, Beobachtungen, Lernstand oder Verkaufsbuch.

[Prüfergebnisse und Live-Test](PHASE514E1_RESULTS.md)
