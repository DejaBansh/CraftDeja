# 5.14H.1 · Lokale technische Übergabe

18.12.2026 · Technischer Branch codex/craftdeja-4x-phase514-start. Der Auftrag für den angehaltenen H-Austausch bleibt beendet. Installiert ist weiterhin G, im lesenden Abgleich 29/29 Dateihashes identisch. Keine Übernahme oder Ausführung echter SavedVariables. Die alte private Sicherung wurde nicht angerührt und ersetzt keine neue Vorprüfung.

## Entscheidungsstand

Die Sicherung auf GitHub kann nach eigener Freigabe und erneuter Prüfung der direkten Abstammung erfolgen. Der Kandidat ist ausschließlich für passive Tests vorgesehen. Keine Installation oder Live-Nutzung im aktuellen Auftrag. Die Freigaben für Sicherung, Installation, passive Abnahme und aktive Einzelprüfung bleiben getrennt. Auch eine erfolgreiche passive Abnahme würde keinen AH-Transport auf 71542 erlauben.

| Stand | Git-Commit |
|---|---|
| Ausgangspunkt H | 86d9eac1fcd7c5012a70a3979568a9b2dfba6726 |
| Laufzeit H.1 | d40da45d855d5bd53d5f29e365a2b10c464a033e |
| Paketbau H.1 | 457ee93c8597249c209af66ca214969bb1c20222 |
| Prüfungen | 8c2e760e01ef7836a7fe49687e27f7ddd0063287 |

Den Dokumentationscommit mit `git log -1 --format=%H -- docs/PHASE514H1_HANDOVER.md` ermitteln. Die Paketidentität ist an den Buildcommit gebunden.

## Paket und Belege

Lokaler Ordner `reports/tests/forever-phase5-14h-1/`. final und repro enthalten dieselben ZIP- und Manifestbytes. Keine Verteilung, keine produktive Preisfreigabe. Die Dateien in exact sind die aus dem jeweiligen ZIP verifizierten Testeingaben.

| Datei | SHA-256 |
|---|---|
| final/CraftDejaForeverAHPhaseFive-1.0.0-phase5.14H.1.zip | 2114E8CA1C05646B3352D2D9ADF9FDADCA3D3C8040160613CFCD0F2E4F694D2E |
| final/PACKAGE.json | 5F0488A1601BD802A3527BECBE928B8C6FEEA959100E888A5C8B2F0A82E4D35E |
| H-Original ZIP | 518241A02B34C737796F182D6FEEB0AE2BC64B6CF7E52EC2427F72A8FD1A0D7E |
| H-Original Manifest | 4AABD4695B95069B8BC9C64F7C7F7F432419CE55C1C6F16B90DDBB62CDB99F43 |

41/41 Git-Eingaben, 29 Dateien, davon 26 Lua-Module, zwei Lizenzen und eine TOC. Keine Datei hinzugefügt oder entfernt. Gleiche Modulfolge, erfolgreiche Syntaxprüfungen, Pfad-, Link-, Inhalts- und Hashkontrolle. CraftDejaForeverAHPhaseFivePrices, CraftDejaForeverAHPhaseFiveTests und CraftDejaForeverAHObservations bleiben erhalten. Interface 16001 ist Bedingung, liveBaseline ist 1.0.0-phase5.14G. [Manifest](evidence/forever-phase5-14h1.json) mit buildFeatures, targetStatus offline_only_passive_candidate, targetProject 18 und targetMaxSends 0. Die geerbten 29 Abfragen, 0,50 s Pause, 128 Detailzeilen und >900 s Vollscan-Sperre beziehen sich auf die bisherigen manuellen Altpfade. Keine Erhöhung der Limits.

Lokale Nachweise sind integrity.log, audit.log, Suchinventar.tsv, accept.log und accept/, matrix.log, retry2.log und retry3.log samt verified/, perf.log und perf/, legacy.log und windows.log. [Methode](PHASE514H1_METHOD.md), [API-Matrix](PHASE514H1_MATRIX.md) und [Ergebnisse](PHASE514H1_RESULTS.md) enthalten die prüfbaren Schlussfolgerungen. Historische Nachweise bleiben unverändert.

## Offene Tore

1. Erst nach Freigabe für eine rein lesende Prüfung auf dem unveränderten Client die Identität kontrollieren. Kein H-Paket installieren. Der minimale Befehl lautet `/run local v,b,_,i=GetBuildInfo();print(v,b,i,WOW_PROJECT_ID,WOW_PROJECT_CAMELOT)`. Erwartet werden 1.60.1, 71542, 16001, 18, 18. Bei Abweichung, nil oder Fehler stoppen. Typ und Identität prüft H.1 außerdem zur Laufzeit. Kein Umgehen der Sperre.
2. Erst nach eigener Installationsentscheidung alle WoW-Prozesse prüfen und bei laufendem Client warten. Installierten G-Stand, sämtliche zugehörigen SavedVariables und Sicherungsdateien frisch inventarisieren, privat sichern und alle Hashes vergleichen. Nur das freigegebene isolierte Testaddon über eine getrennte Bereitstellung austauschen. Installation, übrige Addons und Spielerdaten erneut vergleichen. Bei Fehler und geschlossenem Client den vorher gesicherten G-Ordner wieder einsetzen und verifizieren. Keine SavedVariables überschreiben.
3. Bei gesonderter passiver Freigabe Beruf und Übersicht öffnen. Ziel, Reserven und getrennte alte Beobachtungen prüfen. Händler und Lehrer jeweils nur öffnen und schließen. Wert, Besuch, Gebinde, Lernstatus und Rückkehr zur Historie kontrollieren. Bei falscher Zuordnung, automatischer Aktion, Lua-Fehler, neuer Zahlung oder unerwarteter Stichprobe sofort abbrechen. Keine Herstellung, kein Lernen, kein Kauf, kein AH-Scan. Export erst nach regulärem Beenden.
4. Eine tatsächliche Herstellungszuordnung braucht später eine eigene aktive Freigabe. Kein Versuch in dieser Phase. Eine Prüfung der AH-Übertragung wäre ein weiterer eigenständiger Auftrag.
