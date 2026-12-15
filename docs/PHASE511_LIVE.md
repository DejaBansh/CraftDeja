# Phase 5.11 · Installation, Live-Probe und Rückkehr

## Bedienung für Tim

**Vor der ersten Abfrage** nur das isolierte CraftDeja Forever AH Phase 5 sowie Blizzard-Module laden. Automatische AH-Aktionen anderer Addons ausschließen. Version 1.0.0-phase5.11 prüfen. CDJ unter der Minikarte oder `/cdj-ahphasefive` öffnet die Übersicht. Ohne Klick auf einen Scan bleibt der AH-Transport aus.

1. Unter **Markt & Verlauf → Archiv** die bisherigen Reihen prüfen. Gleicher Markt und unveränderte 5.10-Daten vorausgesetzt zeigen Silberblatt und Kupferbarren die Minima 14/198 K, Mediane 21/250 K, Mengen 9624/9654 und 34/65 Zeilen. Bei offenem Markt oder fehlender Zuordnung dieselbe AH-Seite öffnen. Ein einzelner Tag genügt nicht für einen Trend.
2. Unter **Favoriten & Gruppen** beide Gruppen, aktive Auswahl, doppelte Mitgliedschaft von Silberblatt und Einhand prüfen. Name oder ID eingeben, Itemlink einfügen oder Taschenitem ins Suchfeld ziehen. **Suchen** verwendet lokale Daten. **\* Favorit** speichert den Gegenstand, **\* Link exakt** bindet die Variante. Plus am Baum klappt auf, Zeile und Favoritentaste speichern die Ebene. Gruppenname ins Feld neben **+ Gruppe** schreiben. Für bestehende Favoriten die Zugehörigkeit ankreuzen. Gold, Silber und Kupfer getrennt eingeben. Null hebt die Grenze auf. Änderungen vor dem Scan kontrollieren. Für den Vergleich die bisherige Gruppe mit 765 und 2840 wählen.
3. **Erste Sitzung.** Beim selben AH nach mindestens 15 Minuten seit dem letzten accountweiten Vollscan, auch auf anderen Clients, leere Kaufen-Ansicht und Bereitschaft abwarten. Bei Unsicherheit warten. Über **Status** aktualisieren. **Marktübersicht aktualisieren** einmal klicken. Keine anderen AH-Aktionen auslösen. Auf gespeicherte Übersicht und vollständigen Rückbau warten. WoW regulär vollständig beenden.
4. **Zweite Sitzung.** Innerhalb von 15 Minuten nach Erstellung der Übersicht mit demselben Charakter neu einloggen. Eigenes Alchimiefenster öffnen und laden lassen. Unter **Beruf & Rezept wählen** die Erfassung kontrollieren und 7183 anklicken. Bei Bedarf bei geöffnetem Beruf erneut manuell erfassen. 1251750 bleibt bei fehlendem Listeneintrag offen. Über **Übersicht** zurückkehren, beim selben AH leere Kaufen-Ansicht abwarten und einmal **Persönlichen Scan starten**. Favoriten werden im selben Budget geprüft. **Favoriten prüfen** ist ein alternativer Auftrag in einer frischen Sitzung.
5. Während des Scans **Markt & Verlauf** öffnen und auf den aktualisierten letzten Plan achten. Zurück zur **Übersicht** für Fortschritt und Abbruch. Unter **Ergebnisse anzeigen** die Mengen 1/5/21/22 und Max. bezahlbar prüfen. Aktuelle Bestände und Preise verwenden. 21 ist ein Referenzwert für das festgelegte Replay. Marge und ROI sind Schätzungen. Bei fehlenden Daten keine Kauffreigabe ableiten.
6. WoW regulär beenden. Am Desktop **CraftDeja Testbericht exportieren** doppelklicken. Den neuesten TXT-Bericht im 4.x-Projekt prüfen. Bei späterer regulärer Nutzung nach UTC-Tageswechsel den Verlauf erneut ansehen. Keine zusätzlichen Scans nur für die Historie.

Bei Fremdverkehr, falschem Markt, unbestätigter Zuordnung, Lua-Fehler, Disconnect oder unklarem Rückbau stoppen und Bericht sichern. **Scan abbrechen** oder `/cdj-ahphasefive stop`. Kein automatischer Folgeversuch. Bei Teilabschluss zählen nur gültige Einzelbelege.

## Installationsnachweis

Installiert am 15.12.2026 bei geschlossenem Forever 1.60.1.71427, Interface 16001. Prozessliste einschließlich Nachprüfung geprüft. WowUp-CF ist der Addonmanager. Der Installer ersetzte ausschließlich die Dateien unter `_forever_/Interface/AddOns/CraftDejaForeverAHPhaseFive`. 14/14 alte Dateien und beide Kontodateien gesichert und verifiziert, 16/16 neue Dateien gegen das Manifest geprüft. Alle 93 Dateien von CraftDeja unverändert. Kein Schreibzugriff auf Spielstände. Die erste echte Migration erfolgt beim Addonzugriff. Kein Live-Start durch Codex.

Die private Sicherung liegt unter `reports/install/forever-phase5-11/backup/Forever`. Vorheriges ZIP unter `reports/tests/forever-phase5-10/package`, neues unter `reports/tests/forever-phase5-11/final`. Sicherungsmanifest `backup.sha256` und lokaler Installationsnachweis `INSTALLATION.json` bleiben privat.

## Rückkehr zu 5.10

WoW vollständig schließen und Prozessliste prüfen. Den inzwischen aktuellen Addonordner und seine SavedVariables samt .bak zuerst separat datiert sichern, damit neuere Beobachtungen erhalten bleiben. Das Sicherungsmanifest für 5.10 gegen die Kopien prüfen. Den 5.11-Ordner außerhalb von AddOns aufbewahren. Aus backup/Forever den ursprünglichen vollständigen Addonordner und ausschließlich die beiden gleichnamigen Dateien CraftDejaForeverAHPhaseFive.lua und .lua.bak unter dem gesicherten relativen WTF-Pfad wiederherstellen. Keine anderen Kontodaten oder Ordner überschreiben. Alle 16 gesicherten Dateien erneut abgleichen. Schema 2 gehört zu 5.11. Für 5.10 die gesicherte Version 1 verwenden. Kein automatischer Rückexport.

## Reproduzierbarer Bau im 4.x-Sicherungszweig

In PowerShell 7 am Repository-Stamm mit Git und Lua 5.1 einen freien Ausgabeordner verwenden.

```powershell
$dest = 'reports/tests/rebuild-511'
& ./tools/forever-ah-phase2/Build-Phase2.ps1 -Phase5 -Commit HEAD -OutputDirectory $dest
$m = Get-Content "$dest/PACKAGE.json" -Raw | ConvertFrom-Json
if ((Get-FileHash "$dest/$($m.package)").Hash -ne '455178BEFBD90613AA383269BF0EDD3A85B754F9D84ED645CB590F0CF3794291') { throw 'ZIP' }
Expand-Archive "$dest/$($m.package)" "$dest/exact"
lua51 tools/forever-ah-phase2/Verify.lua "$dest/exact/CraftDejaForeverAHPhaseFive" phase5 "$dest/watch.lua" none watch
```

Der letzte Befehl nutzt anonymisierte Preisstaffeln und Modelle. Der optionale sechste Parameter nach dem Skriptnamen darf nur eine eigene vertrauenswürdige private 5.10-SavedVariables-Kopie sein. Vollständige private Live-Journale verbleiben lokal. [Technischer Bericht](AH_NATIVE_FOREVER_PHASE5_11.md).
