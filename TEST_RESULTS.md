# CraftDeja — Testnachweise

## 18.12.2026 · Phase 5.14H.1 · Live-Abnahme auf 71542

[Live-Nachweis A–D](docs/PHASE514H1_LIVE.md) zum Übergabestand `fa8c1a2ced880213b1b33eef667eed873d456c56`. Vier Originalexporte per SHA-256 geprüft. 32 Starts, 29 Abschlüsse, drei Abbrüche, null Fehlschläge. 442 gemessene Blöcke mit maximal 2,5740 ms. Vier Einzelherstellungen mit einem Punkt. Der [Nachweisindex](docs/evidence/index.json) dokumentiert unter `forever-phase5-14h1` den damaligen Offline-Stand vor dieser Live-Auswertung. Keine neuen Laufzeittests.

## Historischer Offline-Stand · 18.12.2026 · Phase 5.14H.1 · Forever 71542

[H.1-Ergebnisse](docs/PHASE514H1_RESULTS.md) · [Manifest](docs/evidence/forever-phase5-14h1.json) · [API-Matrix](docs/PHASE514H1_MATRIX.md). Build 457ee93c8597249c209af66ca214969bb1c20222. Zwei bytegleiche Builds. 73/73 H.1-Prüfschritte, H-Regressionsmatrix und getrennter Windows-Basislauf 805/805 bestanden. Keine Addition überlappender Profile und keine Live-Prüfung.

## 18.12.2026 · Phase 5.14H · Projektbilanz und Materialreserve

Basis 5165d6a430614233cd95439a111538528a50b10f. Build 1c52c0a18d99692d4cdb0f9c5afd32ace414b64b. [Paket- und Quellidentität](docs/evidence/forever-phase5-14h.json). 38 Standardfälle am extrahierten H-Paket bestanden. Weitere Reihen separat ausgewertet, darunter die synthetischen H-Ereignisse, 7048 wirtschaftliche Eingaben mit identischen Ergebnissen in G und H, 100 warme Lehrerzyklen und 420 + 120 Lastmodelle pro Version. Windows-Spielertests 805/805, Queue 545, Adapter 165. Exporter in Windows PowerShell 5.1 geprüft. Keine H-Liveabnahme.

[Ergebnisse](docs/PHASE514H_RESULTS.md) · [Methode](docs/PHASE514H_METHOD.md) · [Matrix](docs/PHASE514H_MATRIX.tsv) · [Nächster Schritt](docs/PHASE514H_HANDOVER.md)

## 17.12.2026 · Phase 5.14G · Spielerführung und Messwerte

Build 27ba7f6fb71fd525588ec6d07e824526def0daf8. 38 Kandidatenfälle, 805/805 unveränderte Windows-Spielertests, A und B1–B17, A–W, G-Farbvergleich, Händlerwechsel, Journal, PowerShell-Export und synthetische Zustände A–E geprüft. F/G je 420 warme und 120 Fokusläufe, maximal 3 ms im Modell. Wirtschaftliche Ergebnisse für 3200 + 3200 + 648 identisch. Keine G-Liveabnahme. Quellidentitäten und SHA256 im [Manifest](docs/evidence/forever-phase5-14g.json).

[Prüfergebnisse](docs/PHASE514G_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514G_METHOD.md)

## 17.12.2026 · Phase 5.14F · Persönlicher Berufsberater

Build `e2be2fc0a90fecc8a5310d8f68060db72c57b67f`, Basis `c21427221c96a7afb30064e23f4bc9a135e2762b`. ZIP `C729ACA5D8B53129FC3F956C2BD6B39EB24D418347D2524E68EFC5ABF4979B03`. [41 Git-Blobs und 29 Paketprüfsummen](docs/evidence/forever-phase5-14f.json). Manifest SHA256 `407F86A3D0B04EDDB3D591DD43BE44E4733F3E1E8E724F7D22DA74692F4E4AE1`.

F offline mit Referenz A und B1–B17, 38 nativen Standardfällen und getrennten Fachgruppen. Je 2.696/2.700 Referenzminima in zwei Reihen mit je 500 weiteren offenen Modellen. 600 neue kleine Modelle und 48 Varianten am Minimum. 420/420 vollständige, suchbegrenzte Modellwege je Stand. P95 2 ms, F-Spitze im Hauptlauf 8 ms und bei Nachmessung 18 ms. Windows-Spielerstand separat 805/805 vor isolierten Änderungen. Die Abnahmematrix benennt Prüfumfang, offene Live-Punkte und überlappende Gruppen.

[Prüfergebnisse](docs/PHASE514F_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514F_METHOD.md)

## 17.12.2026 · Phase 5.14E.1 · Händlerankauf und Planverlauf

Basis `b295aac68d8e89eb78d6412563f117694a8209c1`, Build `92aaafa872fe4db3e77eb6c7f228ccd9437e6fc6`. ZIP `4E9793C494B5F6F696A7A4120A96C405E6786C62C0F57342C66BFEC1A3AB94D0`. [Dateiprüfsummen und Git-Eingaben](docs/evidence/forever-phase5-14e1.json), Manifest-SHA256 `F871230841E995FD3ABACA0312B08587760FE925D115FB448830E91692F9429A`. Zweifacher bytegleicher Nachbau. Neue Händlerfälle A–W und bestehende E-Fälle, zweimal 3.200 Modelle mit identischen Ergebnisdateien, 600 Verkaufsabläufe, D 2.000, C.1 1.000, 38 Standardfälle und Watch, Queue 545, Adapter 165, Windows-Spieler 805/805. Getrennte Gruppen mit Überschneidungen. PowerShell 5.1 und DE/EN geprüft. E.1 nicht live ausgeführt.

[Prüfergebnisse](docs/PHASE514E1_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514E1_METHOD.md)

## 17.12.2026 · Phase 5.14E · Verkauf und Nettokosten

Version 1.0.0-phase5.14E, technische Basis f08a08486a18b9153d34b7f447a71ed72e649306, Build 20c3bdcaf7ddcefd57c06a6004fa95846a8bd154. Zwei bytegleiche Bauten, 29 Dateien, 26 Lua-Module, 41 Git-Eingaben. ZIP F883A4DF30981CE91984FC2C392333AB0D5430245AFDEC34FA08167719ACBABF. [Manifest](docs/evidence/forever-phase5-14e.json) 40F974DD8B32B7F7546B5A8084723EECF47A30D0EC8FC7D6B5028F086BA91233. Spieler 805, Queue 545, Adapter 165, Standardprofil 38. A–W und 600 synthetische Verkaufsabläufe bestanden. Je 3.200 Eingaben mit Seeds 5141705 und 5141807. Je 500 offene Bewertungen. Bei 2.695 bzw. 2.696 von 2.700 bewertbaren Wegen Referenzminimum erreicht. Worst Case 110,5 bzw. 131 Kupfer. Alle vollständigen Grundwege erhalten. Einzelgruppen überlappen. D für die beobachtete Live-Folge bestätigt. E ist noch nicht installiert.

[Prüfergebnisse](docs/PHASE514E_RESULTS.md) · [Berechnung und Quellen](docs/PHASE514E_METHOD.md)

## 17.12.2026 · Phase 5.14D · Skillweg unter Unsicherheit

1.0.0-phase5.14D, Basis fadef6a7dc5aa4d3f8e375d92c9bbb9e3e5d9385, Build 17d9fa8ef14b9901cc32abc1e033bbd6797a0f1b. Zwei identische Builds mit 27 Dateien. ZIP 8FFA3F4FE277BD0D3760D30B56F3FF670E052105064DD73443F25415A0928117, [Manifest mit Quelldateien und Git-Blobs](docs/evidence/forever-phase5-14d.json) 526048C91D259C5845A2EA365C3E33BF00E22739420088DB35B5D79705429350. Spieler 805, Queue 545, Adapter 165 bestanden. Pflichtfälle A–P, 2.000 neue Modelle mit Seed 5141701, davon 1.461 vollständige Strategien und 4.383 passende Quantile. 140/140 Grundwege je Stand. C.1-Vergleich, Regressionen, Leistungswerte und offene Modellgrenzen im Bericht. Keine Addition überlappender Profile und keine Live-Abnahme von D. [Technischer Bericht](docs/PHASE514D_RESULTS.md)

## 17.12.2026 · Phase 5.14C.1 · Herstellung und Skillziel

Basis 51ce010c222dca9052d178f9fe8a1bc756e74608, Build 5f7737aef869e263560bedf9a54ab1d2a2cecd97. ZIP 256696AF40882E22F22CDE11BCD5FC422FB2CBAAE57F7EB53FF827FB167B6258 zweimal identisch, 26 Dateien. Seed 514031 mit 603 Einzelnachweisen, 200 Summen, 95 Beleglücken, 102 Unterbrechungen. Vier Lua-Prozesse, Export und UI DE/EN bestanden. Spieler 805, Queue 545, Adapter 165. Weitere getrennte Nachweise und Messgrenzen im Bericht. Kein Release. [Technischer Bericht](docs/PHASE514C1_RESULTS.md)

## 17.12.2026 · Phase 5.14C · Skillchancen und Reserven

Build 0d71a35bab473f9ec303a94f7299f39b7c638ad1 auf 4b1a3fe. ZIP EE5426BAB77E2E8B8234FE6E89C60E0B504D623019AA955640D103132492AFB2 zweimal identisch, 26 Dateien geprüft. 500 Wahrscheinlichkeitsmodelle gegen unabhängige Rekursion, 500 bisherige Suchmodelle, Ereignisse, DE/EN, Export 5.1, Replay 5.13 und B.2 bestanden. Queue 545, Adapter 165, Spieler 805/805. Profile getrennt im Bericht. Keine C-Live-Abnahme.

[Technischer Bericht und gemeinsamer Lesetest](docs/PHASE514C_RESULTS.md)

## 17.12.2026 · Phase 5.14B.2 · Robuste Gesamtwegsuche

Basis 65f26e879c517942196d2f2424b467a632e5d76c, Build 71484e8564553a82d41cf9f0a956d9e7ee2ee385, [Eingaben und Dateihashes](docs/evidence/forever-phase5-14b2.json). 805 Windows-Tests, 545 Queue, 165 Adapter, 400 exakte und 100 breitere Referenzvergleiche bestanden. Keine verlorenen Ziele im generierten Satz. Ältere zwölf Modelle weiterhin 11 kostengleich. Live ausstehend.

[Belege und gebündelter Live-Test](docs/PHASE514B2_RESULTS.md)

## 16.12.2026 · Phase 5.14B.1 · Lokales Korrekturpaket

Basis 93831593ab85ad13a42c4e5b379e4ab6f4798797, Build e94d95b0597b8e59adc94485c7d8f3a8f6126dbd. 1.0.0-phase5.14B.1 zweimal identisch gebaut. ZIP-SHA256 3811B3BD98A22E7480B08879D491683222AD16158D44B1C551512022CDA0B9C9. [36 Eingabeblobs und 24 Paketprüfsummen](docs/evidence/forever-phase5-14b1.json). Windows-WoWLua 805/805, neun Warnungen. Queue 545, Adapter 165, recent 43. Weitere überlappende Profile separat im Bericht. DE/EN-Modell 17/17 Lehrer, 6/6 Händler, 40 Kupfer, Seitenerhalt, 116 Starts je Lastlauf, Export unter Windows PowerShell 5.1 bestanden. Keine neue Live-Messung.

[Prüfergebnisse, Grenzen und Live-Test](docs/PHASE514B1_RESULTS.md)

## 16.12.2026 · Phase 5.14B · Erwerb und Ausbildung

Build 05875c67b2da2fd2ce5e5986e139521732bab520, Basis 602bf09dfee92f9c780961e8b85dce0d74fd3002. 805 Spielertests, 545 Queue, 165 Adapter, 43 im Hauptprofil, alle grün. Getrennte Erwerbs- und Rangmodelle, 32 zusätzliche Anbietergrenzen, 11/12 kostenidentisch zur größeren Offline-Suche. [Manifest und Quellidentitäten](docs/evidence/forever-phase5-14b.json). Kein Release.

[Technischer Bericht, Prüfnachweis und Testanleitung](docs/PHASE514B_RESULTS.md)

## 16.12.2026 · 1.0.0-phase5.14A · isoliert

Basis `465fcd16b63b6147d39aff851b6d3359c5fbd256`. Prüfcommit `2df1a2c2941762fde21b2f311e1da29d9792cfa9`. Kein Release. ZIP-SHA256 `80846FA1C8DD4AF4C2D2BF6BDECDAD7CF1BF2B9F7514239ED05F631931E663F3`. [Manifest mit 33 Input-Blobs und 23 SHA256-Dateihashes](docs/evidence/forever-phase5-14a.json).

Windows-Spieler 805/805 auf unveränderter Spielerbasis. Queue 545, Adapter 165, Scanplan 6, Profit 14, Aufträge 15 bestanden. VerifySkillData, VerifySkillPlan, Verify514, Watch/Guide und View grün. Hauptprofil recent 43 Fälle, überlappende Aufrufe separat. 32 deterministische Kleinmodelle je Modus gegen vollständige Referenzfolgen, vier 5.13-Vergleiche mit dokumentierten Eingaben. Zwei identische Paketbauten. [Messwerte und Befehle](docs/evidence/forever-phase5-14a-tests.md). Kein Live-Test.

[Entwicklungsbericht und Testanleitung](docs/PHASE514A_RESULTS.md) · [Auftrag](docs/PHASE514A.md)

## Historischer Stand vor 5.14A

**5.12 und 5.13** · Lokale Basis 12223ebd5a6d7c66fa4074e9c4f92d22a1fc7b7a, Build b84b9fe116e6369e926d0b56a7725b55c4b6bc19. [Manifest und Quellblobs](docs/evidence/forever-phase5-13.json) · [Prüfprotokoll](docs/evidence/forever-phase5-13-tests.txt). Windows 805/805 inkl. NativeAHSuite, Queue 545, Adapter 165. Live-Referenz 5.11 für die belegten Fälle bestätigt. 5.13 noch ohne Live-Lauf.

[Technischer Bericht 1.0.0-phase5.13](docs/AH_NATIVE_FOREVER_PHASE5_13.md) · [Bedienung und Rückkehr](docs/PHASE513_LIVE.md)

## Stand bis Phase 5.11 · frühere Prioritäten und offene Prüfungen

**5.11** · Basis 9f6edc22fdd0a95dc7df68b2134fa5384c6d01bb, Build 08aefbf029453f17f13a512ff2008a878d517295. [Eingabe-Blobs und Dateihashes](docs/evidence/forever-phase5-11.json), [Windows- und Modelltests](docs/evidence/forever-phase5-11-tests.txt). 805/805 inkl. NativeAHSuite, 545 Queue und 165 Adapter getrennt. 213 Preiszeilen im 5.10-Replay. Migration 6/6. Lokale Installation 16/16 Dateien auf 71427, 93 Spielerdateien unverändert. Keine Live-Ausführung von 5.11.

[1.0.0-phase5.11 · 15.12.2026 · Technischer Bericht](docs/AH_NATIVE_FOREVER_PHASE5_11.md) · [Bedienung und Rückkehr](docs/PHASE511_LIVE.md)

**15.12.2026 · 1.0.0-phase5.10.** Ausgang 5d89ee7, Build bf93451, SHA256 0255B159154788342476B8507B02F3036D719FF37E280A5518A4C768713DEB43. Windows 805/805 inkl. NativeAHSuite, Queue 545, Adapter 165. Am exakten ZIP zehn überlappende Regressionsläufe und 5.9-Preisreplay mit Markt- und Persistenztests. Installiert 14/14, 5.10 live offen. [Quellen](docs/evidence/forever-phase5-10.json) und [Prüfsummen](docs/evidence/forever-phase5-10-tests.txt). [Bericht](docs/AH_NATIVE_FOREVER_PHASE5_10.md)

## Stabiler Release 3.9.3 · 01.12.2026

Der getaggte Stand `v3.9.3` zeigt auf `3164d2e00920097c353925da125d256269e3b26c`. Das ist der Basiscommit des isolierten Release-Dry-Runs und der Quellcommit des Tag-Workflows. Der Dokumentationsstand auf `development` kann darüber hinausgehen.

WoWLua 0.13.14 meldet **744 bestanden, 0 Fehler, 0 übersprungen** über 330 Testdateien in 281,41 s. Zusätzlich bestanden 26 Prüfungen der Release-Pipeline. Das Paket enthält den exakten Versionsstand 3.9.3 im Release-Profil für Interface 16001. Der ZIP-Abgleich deckt jede Paketdatei ab. Lokaler ZIP-SHA-256 `2F2AFF5D7D85E4F8F2B31EBEEFD563480BDD72422F59F27E58C09D3163D4EFDD`. [Bericht](reports/tests/3.9.3-release-dry-run.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.3-release-manifest.json) · [Tag-Workflow](https://github.com/DejaBansh/CraftDeja/actions/runs/46610444186)

Der Projektcheck bestätigt die exakten Bytes in der isolierten Git-Kopie. Im Hauptarbeitsordner weichen 387 Dateien ausschließlich durch ihre Zeilenenden ab. Die Live-Freigabe des lokalen Kandidaten und offene gezielte Clientchecks stehen unter [DATA-TRAINER-P1](docs/OPEN_ITEMS.md).

CurseForge 9945102 ist als öffentlicher Forever-Release sichtbar. Alle **93 Nutzdateien** sind per SHA-256 gegen das lokal geprüfte Archiv abgeglichen. Der CDN-Container hat den SHA-256 `2C6C0E7CD3C1E7A3093A55EA310F62E885F174E60BB9BEC75C8B3678785A04E0`. Die öffentliche Beschreibung zeigt den DE/EN-Text und lädt alle vier Medien. [CDN-Abgleich](reports/tests/3.9.3-curseforge-comparison.json) · [Projektseite](https://www.curseforge.com/wow/addons/craftdeja)

## Forever-Lehrerimport und Guide-Zielwahl · 01.12.2026

Arbeits-HEAD und Testbasis `138205ebe56d5ca8872d95ca3c4ce61f96165126` auf `development` mit lokalem Arbeitsbaum. Paket `3.9.2-alpha+138205e` im Release-Profil. Der öffentliche Release-Commit zu `v3.9.2` ist `d6439cab4986c08a3b274642cec7372d294c3e82`. Die neuen Änderungen sind lokale Testkandidaten.

WoWLua 0.13.14 meldet in der vollständigen Suite **744 bestanden, 0 Fehler, 0 übersprungen** in 310,41 s. Vier neue Fälle prüfen den importierten Kochgesellen bei Eunice, die Stufensperre, den Vorrang exakter nativer Rangangebote für alle zwölf importierten Berufe, das Entfernen eines Fernmarkers und das konkrete Rezeptangebot im offenen Lehrerfenster. Die Ingenieursreise beginnt bei 1/75 und erreicht nach AH, Post, Händler, nativem Herstellen und allen drei bestätigten Rangwechseln Skill 300. Der Guide meldet dann „Fertig“. [Bericht](reports/tests/20261201-043209-534af2.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-forever-trainer-import-manifest.json)

Das Paket enthält 93 einzeln per SHA-256 abgeglichene Dateien. Interface 16001 und Release-Profil sind geprüft. ZIP-SHA256 `8B38B12EAF86D7D6836A5A07F75437A4AE42C4D3AC9AC7C1DD23F914687D4818`. Eunice ist durch Export und den eingereichten Forever-Screenshot belegt. Die Wirkung der neuen Auswahl im Client bleibt live abzunehmen. [Testbuild](reports/tests/20261201-043209-534af2/CraftDeja-3.9.2-Lehrer-Testbuild.zip)

Forever-Installation `26b66908` mit Übereinstimmung aller 93 Dateien und vollständigem Backup. Die vollständige Windows-Prozessliste zeigte bei der Nachprüfung keinen WoW-Client. Der automatische Abschlussbericht hing nach dem Kopieren. Der separate Bericht enthält die unabhängigen Dateiprüfungen. [Installationsnachweis](reports/install/forever-trainer-20261201-043824/VERIFY.json)

## Einkaufsabschnitt und Kochstellen-Einblendung · 30.11.–01.12.2026

Lokaler Arbeitsstand auf `development`, Basis und Arbeits-HEAD `138205ebe56d5ca8872d95ca3c4ce61f96165126` plus lokale Änderungen. Build `3.9.2-alpha+138205e` im Release-Profil. Der öffentliche Tag `v3.9.2` zeigt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

Forever-Logs: `#5528`–`#5545` zeigen Skill 20, nach dem AH-Scan Ziel 35 statt 45 und 15 Fische. Die konkrete Folgeempfehlung ist anhand dieses Logs offen. `#6395`–`#6402` zeigen die Schätzung von 36 Versuchen für 60–75 und die Reservierung von acht vorhandenen Fischen durch „Im AH kaufen“. `#6440` bestätigt einen Kauf über 36. `#6501` und `#6516` zeigen 34 anrechenbare Fische und 42 einschließlich Altbestand während der vorbereiteten 14er-Serie. `#7009`–`#7011` belegen Skill 75/75 und den Rangschritt. Das Abschlussbild zeigt sechs rohe Fische.

WoWLua 0.13.14 meldet über `tools/Test-CraftDeja.ps1 -Profile release -Evidence` **740 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 251,46 s. Geprüft sind der kurze Lernstopp bei 35, die Schätzung von 36 Versuchen, das Ausblenden der alten Mengenbegründung nach Abschluss sowie der animierte Kochstellen-Hinweis beim ersten und erneuten Öffnen. Eine gewöhnliche Guide-Aktualisierung löst keinen weiteren Impuls aus. Die Wirkung der Sprite-Animation im Forever-Client ist offen. [Vollständiger Bericht](reports/tests/20261130-235759-9061cb.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-guide-section-reason-manifest.json)

Installierbarer Testbuild mit 93 einzeln per SHA-256 abgeglichenen Dateien unter `CraftDeja/`. Interface 16001 und Release-Profil wurden geprüft. ZIP-SHA256 `8F6A1155F5CAB88CBFB3163A809BD6917CBB396A3C45352C6ADFC01FEA070FF4`. [Testbuild](reports/tests/20261130-235759-9061cb/CraftDeja-3.9.2-Kochstelle-Abschnittsgrund-Testbuild.zip)

## Rezeptumwege und Auswahl-Popup · 30.11.2026

Lokaler Arbeitsstand auf `development`, Basis und Arbeits-HEAD `138205ebe56d5ca8872d95ca3c4ce61f96165126` plus lokale Änderungen. Build `3.9.2-alpha+138205e` im Release-Profil. Der öffentliche Tag `v3.9.2` zeigt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

WoWLua 0.13.14 meldet über `tools/Test-CraftDeja.ps1 -Profile release -Evidence` **739 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 240,76 s. Die sechs neuen Fälle prüfen denselben Skillabschnitt mit Bruttokosten, Taschenbestand und Post, unbekannte Preise, AH-Grenze bei 115 Prozent, gemeinsamen Händlerstopp, notwendige Rezeptquelle, Wahl bis zum Abschnittsziel, Kartenaufruf nach Klick, Levelroute mit näherem Ziel und das kompakte Popup. Die WoWLua-Vorschau verwendet simulierte Angebote. Auswahl, AH-Pfad und Sprite-Darstellung im Forever-Client sind unter RECIPE-TRAVEL offen. [Vollständiger Bericht](reports/tests/20261130-232452-e091ef.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-recipe-travel-manifest.json) · [Popup-Vorschau](reports/tests/20261130-232452-e091ef/Travel-Popup-Vorschau.png)

Das installierbare ZIP enthält 93 einzeln per SHA-256 abgeglichene Dateien unter `CraftDeja/`. Interface 16001, Release-Profil und die Abwesenheit der Entwicklungsinstrumentierung wurden geprüft. ZIP-SHA256 `CB6B0F070B8DE477D814E294429EC56B10ED3400F5220F5F66F9E0B9350E5E30`. [Testbuild](reports/tests/20261130-232452-e091ef/CraftDeja-3.9.2-Reisevergleich-Testbuild.zip)

## Berufswechsel bei gespeicherter Route · 30.11.2026

Lokaler Arbeitsstand auf `development`, Basis und Arbeits-HEAD `138205ebe56d5ca8872d95ca3c4ce61f96165126` plus lokale Änderungen. Build `3.9.2-alpha+138205e` im Release-Profil. Der öffentliche Tag `v3.9.2` zeigt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

Im Forever-Log lesen `#4710`–`#4711` 132 Kochrezepte bei Skill 1 ein. `#4712` zeigt dennoch `route_profession`, und der Klick führt in `#4714` zu `OpenTradeSkill(202)` für Ingenieurskunst. WoWLua reproduziert den alten Vorrang der gespeicherten Route. Der gezielte Test besteht nach der Korrektur mit verspätet eintreffender Rezeptliste, Materialwahl, Kochstellen-Hinweis, Herstellen, AH-Besuch und Rückkehr zum selben Ingenieursauftrag. Die vollständige Suite über `tools/Test-CraftDeja.ps1 -Profile release -Evidence` meldet **733 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 272,65 s. Die Wiederholung auf Deja Buh im Forever-Client steht aus. [Vollständiger Bericht](reports/tests/20261130-224425-9c24da.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-profession-switch-manifest.json)

Der installierbare Testbuild enthält 93 einzeln per SHA-256 abgeglichene Dateien unter `CraftDeja/`. Interface 16001 und Release-Profil sowie die Abwesenheit der Entwicklungsinstrumentierung wurden geprüft. ZIP-SHA256 `10AAAC495F283D612A38AD25FA17C7CF4FA3C014C79F0A9DECE58874CF2AACF0`. [Testbuild](reports/tests/20261130-224425-9c24da/CraftDeja-3.9.2-Kochkunst-Berufswechsel-Testbuild.zip)

## Kochstellen-Hinweis · 30.11.2026

Geprüft wurde der lokale Build `3.9.2-alpha+138205e` im Release-Profil, auf `development` mit Basis und Arbeits-HEAD `138205ebe56d5ca8872d95ca3c4ce61f96165126` plus lokalen Änderungen. Der öffentliche Tag `v3.9.2` zeigt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

WoWLua 0.13.14 meldet über `tools/Test-CraftDeja.ps1 -Profile release -Evidence` **732 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 331,31 s. Geprüft sind der automatische deutsch- und englischsprachige Hinweis, Schließen und erneutes Öffnen, der Wechsel zu den Optionen, kein Kartenaufruf sowie der Übergang zu Herstellen nach nativer Freigabe und der Rückwechsel bei erneut fehlendem Feuer. Die Bereitschaft an einer stationären Kochstelle und an einem selbst gelegten Lagerfeuer bleibt im Forever-Client zur Abnahme offen. [Vollständiger Testbericht](reports/tests/20261130-215157-3ac6cf.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-cooking-fire-manifest.json)

## Stadtübergreifende Stationsreferenzen · 30.11.2026

Geprüft wurde der lokale Arbeitsstand auf `development` mit Basis und Arbeits-HEAD `138205ebe56d5ca8872d95ca3c4ce61f96165126` plus lokalen Änderungen. Der Build trägt `3.9.2-alpha+138205e` im Release-Profil. Der öffentliche Tag `v3.9.2` zeigt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

WoWLua 0.13.14 meldet über `tools/Test-CraftDeja.ps1 -Profile release -Evidence` **731 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 234,87 s. Die Tests prüfen unter anderem den Wechsel zwischen zwei Ambossen in Sturmwind, die Standorte für Schmieden und eine Kochstelle, den Zugriff beider Fraktionen auf Gadgetzan, den Ausschluss der gegnerischen Fraktion und die Trennung gewöhnlicher Stationen von speziellen Rezeptvoraussetzungen. Der Guide vergleicht nur Punkte auf derselben Karte, Ebene und Instanz. Die tatsächliche Erreichbarkeit und Reichweite bleiben im Forever-Client zu prüfen. [Vollständiger Testbericht](reports/tests/20261130-182119-1ab7f4.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-city-stations-manifest.json)

## Undercity-Stationsreferenzen · 30.11.2026

Arbeitsstand auf `development`, Basis `138205ebe56d5ca8872d95ca3c4ce61f96165126`, lokaler Build `3.9.2-alpha+138205e` im Release-Profil. Der öffentliche Tag `v3.9.2` zeigt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

WoWLua 0.13.14 unter `tools/Test-CraftDeja.ps1 -Profile release -Evidence` meldet **730 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 232,11 s. Die Tests prüfen die Schmiedewahl bei veränderter Spielerposition, die normale Kochstelle, die Trennung von Amboss, spezieller Schmiede, Lagerfeuer, Labor und Alchemietisch sowie Fraktion, Karte, Ebene und Instanz. Die bisherigen Tests decken das Öffnen eines Stationsmarkers und die Entfernung bei erfüllter Voraussetzung ab. Referenzobjekte und Wegführung bleiben im Forever-Client zu prüfen. [Vollständiger Testbericht](reports/tests/20261130-181157-457ff1.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-undercity-stations-manifest.json)

## Waffenschmied und Camping 101 · 30.11.2026

Geprüfter Arbeitsstand auf `development`, Basis `138205ebe56d5ca8872d95ca3c4ce61f96165126`. WoWLua 0.13.14 baut lokal `3.9.2-alpha+138205e` im Release-Profil. Der veröffentlichte Tag `v3.9.2` bleibt auf `d6439cab4986c08a3b274642cec7372d294c3e82`.

TrainerRoutingSuite, NavigationSuite und AcquisitionSuite melden **132 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 7,81 s. Die Tests prüfen Waffenschmiedzugang mit und ohne Spezialisierung, die getrennten Skillgrenzen, Camping-101-Questannahme und Abgabe, fraktionsgerechte Kartenpunkte und den direkten Lehrer als Bezugsweg. Der Klicktest in den Rezeptdetails prüft, dass der Marker nach `QUEST_ACCEPTED` vom Startpunkt zur Abgabe wechselt und nach `QUEST_TURNED_IN` verschwindet. Für alle 466 Lehrrezepte der Vergleichsmenge wurde mindestens ein Referenzstandort ermittelt. Die Forever-Abnahme bleibt unter DATA-TRAINER-GAPS offen. [Gezielter Testbericht](reports/tests/20261130-175437-ad0f1b.zip) · [Abdeckung](reports/recipe-registry-audit/craftdeja-trainer-coverage-after-camping.txt)

Der vollständige Lauf über `tools/Test-CraftDeja.ps1 -Profile release -Evidence` meldet **728 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 223,17 s. [Vollständiger Testbericht](reports/tests/20261130-175529-7c49b9.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-waffenschmied-camping101-manifest.json)

## Forever-Lehrerkatalog, 30.11.2026

Basis ist `development` auf `138205ebe56d5ca8872d95ca3c4ce61f96165126` plus lokale Änderungen. Der öffentliche Release-Tag `v3.9.2` zeigt weiterhin auf `d6439cab4986c08a3b274642cec7372d294c3e82`. Der lokale Build für die Prüfung trägt `3.9.2-alpha+138205e` im Release-Profil.

Die TrainerRoutingSuite meldet **32 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 7,08 s. Sie prüft die zwei Lederrezepte als Lehreraktionen für beide Fraktionen, einschließlich einer Position auf der gegnerischen Karte. Bei den zwei Bergbaurezepten prüft sie die Ziele in Donnerfels, Undercity und Loch Modan samt Kartenkoordinaten. Der Vergleich der wirksamen Quellenkategorien ergibt 455 → **459 von 466** Lehrrezepten mit mindestens einem Kartenstandort. Das konkrete Angebot und etwaige Zugangsbedingungen im Forever-Client bleiben für DATA-TRAINER-GAPS offen. [Gezielter Testbericht](reports/tests/20261130-173938-46e6db.zip) · [Abdeckung](reports/recipe-registry-audit/craftdeja-trainer-coverage-after.txt)

Die vollständige Suite mit WoWLua 0.13.14 unter `tools/Test-CraftDeja.ps1 -Profile release -Evidence` meldet **724 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 222,80 s. [Vollständiger Testbericht](reports/tests/20261130-174032-cb7ed2.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.2-forever-lehrerkatalog-manifest.json)

## Stabiler Release-Kandidat 3.9.2 · 30.11.2026

Der Tag `v3.9.2` auf `d6439cab4986c08a3b274642cec7372d294c3e82` hat in GitHub Actions **722 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 573,01 s. Der Uploadnachweis nennt CurseForge-Datei 9933249, Kanal `release` und Forever-Spielversions-ID 17053. Das CDN-ZIP stimmt bytegenau mit dem Uploadnachweis überein (SHA256 `3C6664E7EC49F1D670F21064395EA5224559FA5C7D8178ED4A885C8A0FE3454A`). Die Dateiseite lieferte beim Abruf HTTP 403. Die Hauptbeschreibung wartet auf die Übernahme in der Author Console. [Workflow](https://github.com/DejaBansh/CraftDeja/actions/runs/46458136476) · [Uploadnachweis](https://github.com/DejaBansh/CraftDeja/actions/runs/46458136476/artifacts/15398211916)

Öffentlicher Vergleichsstand ist GitHub-Tag `v3.9.1` auf `51cd410e164c975677710f9422d0d82b40464a31`. Alle 89 Dateien der CurseForge-Datei 9919318 stimmen mit dem reproduzierten Tag-Build überein. [Vergleichsbericht](reports/tests/curseforge-baseline-3.9.1/comparison.json)

| Vollständiger WoWLua-Lauf (0.13.14, Camelot, Release) | Git-Stand | Bestanden / fehlgeschlagen / übersprungen | Dauer |
|---|---|---:|---:|
| Lokaler Arbeitsbaum auf `development` | `51cd410e164c975677710f9422d0d82b40464a31` plus lokale Änderungen | 722 / 0 / 0 | 414,97 s |
| CurseForge-Dry-Run aus privatem Abzug | `db9668fc297e16720a3c942bb7dc60b7d2def648` | 722 / 0 / 0 | 408,42 s |

Das installierbare ZIP enthält 93 geprüfte Dateien unter `CraftDeja/`. Die TOC meldet Version 3.9.2, Interface 16001 und Release-Profil. Laufzeit, Texturen, Lizenzen und ZIP-Prüfsummen sind geprüft. Dev-Runtime und Laufzeitinstrumentierung sind im Paket abwesend. ZIP-SHA256 `9036AF3C469E5C933DAB629BCAD0F4A022C45EE437491DD773F5B9755773E447`. [ZIP](reports/tests/rc392/reports/dry392/artifacts/CraftDeja-3.9.2.zip) · [Dry-Run-Nachweis](reports/tests/rc392/reports/dry392/artifacts/release-evidence.json) · [Quell- und Testprüfsummen](docs/evidence/index.json)

`Test-ReleasePipeline.ps1` meldet 26 bestandene Prüfungen mit simulierter CurseForge-API. Die Dry-Run-Vorschau enthielt den Kanal `release`, Markdown-Patchnotes und Spielversion 1.60.1. Für diesen Kandidaten gab es keinen neuen Live-Lauf. Die vollständigen Forever-Abläufe für Kupferrohr und Quest 6610 bleiben offen. [Offene Abnahmen](docs/OPEN_ITEMS.md)

## Roadmap-Punkt 5 · Forever-Abnahme vom 30.11.2026

Installiert wurde `3.9.1-alpha+51cd410`, Release-Profil `d0b1208f`. Vollständige Prozessliste vor und nach der Installation geprüft. Alle 93 installierten Dateien und die 93 Dateien der Sicherung von `1d0734e5` stimmen mit den jeweils erwarteten Prüfsummen überein. [Installationsbericht](reports/install/roadmap5-20261130-153510-4043f5/INSTALLATION.json)

Im gestarteten deutschen Forever-Client `1.60.1.71139` beobachtet:

| Fall | Beobachtung | Fehlende Live-Abnahme |
|---|---|---|
| Ingenieurskunst 75/75, Charakterstufe 1 in Undercity | „Berufsrang gesperrt“ nennt Stufe 10 und Franklin Lloyd als Referenz. „Verstanden“ schließt das Fenster und der Guide zeigt die Stufensperre weiter an. | Einen aktiven Kupferrohr-Auftrag zu Daniel Bartlett führen, den Fluxus-Kauf bestätigen, am Amboss die Herstellung vorbereiten und im Berufsfenster auslösen. |
| Kochkunst 225/225, Charakterstufe 28 im Brachland | „Berufsrang gesperrt“ nennt aktuelle Stufe 28 und erforderliche Stufe 35. Nach „Verstanden“ bleibt die Aufgabe im Guide gesperrt. Beim Aufklappen der Details bleibt das Pop-up geschlossen. Die Details nennen Dirge Quikcleave in Tanaris bei 52,6 / 28,0. | Ab Stufe 35 die Zutaten über AH und Post vorbereiten, Dirge in Gadgetzan erreichen, Quest 6610 abgeben und den Rang 225/300 prüfen. |

Im Emulator erneut **37 Tests bestanden, 0 fehlgeschlagen, 0 übersprungen**. `UndercityFlowSuite` umfasst den zusammenhängenden Ingenieurslauf 1–300. `ProcurementSuite` umfasst Quest 6610 mit Materialbedarf, Post, Bank, Kartenführung und Rangwechsel. Der vollständige Release-Lauf für den installierten Build steht im anschließenden Prüfstand. [Gezielter Testbericht](reports/tests/20261130-162107-b4e5db.zip)

## Zielbestandssuche und regelmäßige Abfragen, 30.11.2026

WoWLua 0.13.14 auf `51cd410e164c975677710f9422d0d82b40464a31` plus lokalem Arbeitsbaum, Basisversion 3.9.1. Suchfixture mit identischen Taschen vor und nach der Änderung. Im Katalog verweisen 96 Rezepte auf dieselben zwei Zutaten. Der Test zählt die Namensabfragen für diese beiden IDs.

| Suchaktion | Listenaufbauten | Katalogabfragen vorher → nachher |
|---|---:|---:|
| Zielbestände erstmals öffnen | 1 | 0 → 0 |
| „Gegenstand hinzufügen“ öffnen | 1 | 192 → 2 |
| Vier Zeichenfolgen nacheinander tippen | 0 | 0 → 0 |
| Unbeteiligte Itemdaten treffen ein | 0 | 0 → 0 |
| Fehlender Name eines gelisteten Rezepts trifft ein | 1 | 192 → 2 |

Der nachgereichte Name wird im vorhandenen Suchfilter mit deutschem Umlaut gefunden. Bereits gelernte Rezepte, neue Rezepte und der Berufs- und Charakterwechsel werden in der StockRefillSuite geprüft.

| Guide-Zustand im Leerlauf | Dauer | Guide-Aktualisierungen | Abfragen zur Auctionator-Kaufansicht vorher → nachher |
|---|---:|---:|---:|
| Passiv geschlossen, gespeicherte Route wartet auf Berufsfenster | 10 s | 0 | 10 → 0 |
| Sichtbar unter sonst gleichen Bedingungen | 10 s | 10 | 10 → 0 |
| AH geöffnet | 1 s | 1 | 1 → 1 |

Kauf-, Post-, Händler- und Giftprüfungen sind im Leerlauf weiterhin Teil des Sekundentakts. Der Test misst Aufrufe, keine CPU-Zeit oder FPS. [Ausgangsmessung](reports/tests/20261130-152714-8cec7b.zip)

**81 gezielte Tests bestanden, 0 fehlgeschlagen, 0 übersprungen** in 68,03 s. StockRefillSuite, GuideIdleSuite, AHMailSuite und CraftPerformanceSuite. [Gezielter Testbericht](reports/tests/20261130-152801-6f50f2.zip)

Die vollständige Suite unter `tools/Test-CraftDeja.ps1 -Profile release` meldet **722 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 231,80 s. Der Basiskommit trägt den öffentlichen Tag `v3.9.1`. Die geprüften Änderungen liegen im lokalen Arbeitsbaum. [Vollständiger Testbericht](reports/tests/20261130-152746-1171da.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.1-zielbestandssuche-manifest.json)

Lokaler Testbuild `3.9.1-alpha+51cd410`, Release-Profil `d0b1208f`, Interface 16001. TOC, Assets, Lizenzen und Abwesenheit von Dev-Runtime und Instrumentierung geprüft. Alle 93 Archivdateien per SHA256 verglichen. Paket-SHA256 `6539C71CDDD31A05343CBD0AC9625A2CC1001C14119B08C5CB19C02293360FB3`. Forever-Abnahme offen. [Testbuild](reports/tests/CraftDeja-3.9.1-Zielbestandssuche-Testbuild.zip)

## Guide bei Händlerereignissen, 30.11.2026

WoWLua 0.13.14, Basisversion 3.9.1 auf `51cd410e164c975677710f9422d0d82b40464a31` plus lokaler Arbeitsbaum. Zwei Angebote, sichtbarer Guide, geschlossene Berufsansicht und aktive Auffüllung. Gemessen werden Aufrufe der Guide-Renderfunktion. Ein Ereignisschub liegt hier innerhalb desselben simulierten Frames.

| Phase | Vorher | Nachher |
|---|---:|---:|
| Händler öffnen (`MERCHANT_SHOW` und `MERCHANT_UPDATE`) | 5 | 1 |
| Drei weitere Händler-Updates | 6 | 1 |
| Teilkauf mit Bestandsbestätigung | 5 | 3 |
| Händler schließen und zweiten öffnen | 5 | 1 |
| Zehn Sekunden Leerlauf | 10 | 10 |

Bei zwei schnellen Preisänderungen baut der Guide nur das letzte Angebot für 56 Kupfer auf. Der Ausgangslauf zählt sieben Renderaufrufe. Schließen vor dem nächsten Frame entfernt den Kaufvorschlag. Der laufende Kauf bleibt bis zur Bestätigung geschützt. Bei abgeschalteter Auffüllung sinken Öffnen und drei Updates jeweils von 3 auf 1. Die Angebotsabfragen im Leerlauf bleiben bei 0. Die normalen periodischen Guide-Aufbauten werden unter Roadmap-Punkt 4 separat gemessen. [Ausgangsmessung](reports/tests/20261130-143301-a7cb91.zip)

**114 gezielte Tests bestanden, 0 fehlgeschlagen, 0 übersprungen** in 59,13 s. Geprüft sind unter anderem Restmenge 8 → 5, nachgeladene Angebote, aktuelle Werkstattvorschau und ein geschlossen bleibender Guide. Bei Daniel Bartlett bleibt „Schwacher Fluxus“ die Ingenieursaktion. Der Händler löst kein erneutes Einlesen aller Ingenieursrezepte aus. Ein natives Berufsereignis liest sie weiterhin ein. Der echte Giftauftrag und der Ingenieursdurchlauf bis 300 sind Teil der gezielten Prüfung. [Gezielter Testbericht](reports/tests/20261130-143623-42f7b8.zip)

Die vollständige Suite unter `tools/Test-CraftDeja.ps1 -Profile release` meldet **720 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 242,04 s. Der Basiskommit trägt den öffentlichen Tag `v3.9.1`. Die geprüften Änderungen liegen im lokalen Arbeitsbaum. [Vollständiger Testbericht](reports/tests/20261130-143610-482cf8.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.1-haendlerguide-manifest.json)

Lokaler Testbuild `3.9.1-alpha+51cd410`, Release-Profil `a08cdcf9`, Interface 16001, 93 Dateien im Archiv per SHA256 abgeglichen. Der Pakettest deckt TOC, Assets, Lizenzen und Abwesenheit der Dev-Runtime sowie der Instrumentierung ab. Paket-SHA256 `AC5D6976CDE6D73DBEFFC15268F698DBC3EBECC7BC3321A6BBAC12F4841E3AB4`. Forever-Abnahme offen. [Testbuild](reports/tests/CraftDeja-3.9.1-Haendlerguide-Testbuild.zip)

## Händlerangebote im Guide, 30.11.2026

Gemessen mit WoWLua 0.13.14 auf `51cd410e164c975677710f9422d0d82b40464a31` plus Arbeitsbaum, Basisversion 3.9.1. Jeweils derselbe Ablauf mit zwei Angeboten, sichtbarem Guide und geschlossenem Berufsfenster. Die Tabelle zählt Aufrufe von `readMerchantOffer` bei aktiver Auffüllung.

| Phase | Vorher | Nachher |
|---|---:|---:|
| Händler öffnen (`MERCHANT_SHOW` und `MERCHANT_UPDATE`) | 24 | 4 |
| Drei weitere Händler-Updates | 36 | 6 |
| Zehn Sekunden Leerlauf | 40 | 0 |
| Teilkauf mit Bestandsbestätigung | 18 | 2 |
| Händler schließen und zweiten öffnen | 24 | 4 |

Bei ausgeschalteter Auffüllung bleiben die Werte für Öffnen, drei Updates und Leerlauf bei 4, 6 und 0. Der Leerlauf ruft weiterhin zehnmal die Guide-Aktualisierung und zehnmal die Renderfunktion auf. Das Bündeln der Guide-Aktualisierungen bleibt der nächste Roadmap-Punkt. Die Zähler messen Angebotsabfragen, keine CPU-Zeit im Forever-Client. [Ausgangsmessung](reports/tests/20261130-133946-420786.zip)

StockRefillSuite, VendorSuite und UndercityFlowSuite zusammen **64 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 38,11 s. Geprüft sind Restbedarf 8 → 5 nach Teilkauf, volle Taschen, nachgeladene Daten, Händlerwechsel und Aktualisierung nach einem Preis- oder Angebotswechsel. Bei einem erst beim Klick erkannten Preiswechsel verlangt der Guide eine erneute Bestätigung. [Gezielter Testbericht](reports/tests/20261130-134559-b22543.zip)

Mit `tools/Test-CraftDeja.ps1 -Profile release` sind **719 Tests bestanden, 0 fehlgeschlagen, 0 übersprungen** in 226,61 s. Der Basiskommit ist der öffentliche Tag `v3.9.1`. Die geprüften Änderungen liegen im lokalen Arbeitsbaum. [Vollständiger Testbericht](reports/tests/20261130-134543-50e313.zip) · [Quell- und Testprüfsummen](docs/evidence/3.9.1-haendlerangebote-manifest.json)

Lokaler Testbuild `3.9.1-alpha+51cd410`, Release-Profil `1b6b7b85`, Interface 16001. 93 ZIP-Dateien per SHA256 abgeglichen, Addonordner, TOC, Grafiken, Lizenzen und Lua ohne Dev-Instrumentierung geprüft. Paket-SHA256 `F2741EA8A5598E356BC9531333E7930AA06FE2AAF825F7DA4031138360490D02`. Forever-Abnahme offen. [Testbuild](reports/tests/CraftDeja-3.9.1-Haendlerangebote-Testbuild.zip)

## Frühere Prüfstände

**Händlerkarte und Ranghinweis, 30.11.2026.** Arbeitsbaum auf 51cd410e164c975677710f9422d0d82b40464a31, Basis 3.9.1, lokaler Release-Profil-Build 37acc129. WoWLua 0.13.14 meldet **718 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 251,65 s. Geprüft sind Kartenebene, Zoom, Markierung, Mengenänderung und Scan ohne erneutes Öffnen, manuelles Wiederöffnen, Wechsel des Händlers und einmaliger Stufenhinweis bei blockierter Kochkunst. Forever-Abnahme offen. Alle 93 Paketdateien per SHA256 geprüft. Paket-SHA256 B991EC99A5156E5712779369E8BB995129A2C7C94FB96F7E539788710085D441. [Testbericht](reports/tests/20261130-133150-9e3197.zip) · [Testbuild](reports/tests/CraftDeja-3.9.1-Haendlerkarte-Ranghinweis-Testbuild.zip) · [Emulatoransicht](reports/tests/CraftDeja-Level-30-zu-35-WoWLua.png)

**Rezeptbuch im Blizzard-AH, 30.11.2026.** Arbeitsbaum auf 51cd410e164c975677710f9422d0d82b40464a31, Basis 3.9.1, lokaler Release-Profil-Build 0e560edb. WoWLua 0.13.14 meldet **716 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 222,45 s. Der Forever-Log 71139 belegt drei blockierte CraftDeja-Kaufversuche bei 76 Silber. Geprüft sind Öffnen und Suche für Item 6454, manueller Suchfallback, Preiswechsel ohne Kaufaufruf und Zuordnung der passenden nativen Kaufmeldung auch nach Schließen des AH. Echter Kauf im Forever-Client offen. Alle 93 Paketdateien per SHA256 geprüft. Paket-SHA256 5524CC0F02D92680D7F20085C664BC46B4A42163F2A0949049DEACE7CF63AFC6. [Testbericht](reports/tests/20261130-093907-0119f1.zip) · [Testbuild](reports/tests/CraftDeja-3.9.1-Rezeptbuch-Blizzard-AH-Testbuild.zip)

**Rezeptbuch im AH, 30.11.2026.** Arbeitsbaum auf 51cd410e164c975677710f9422d0d82b40464a31, Basis 3.9.1. Vollständige WoWLua-Suite im Release-Profil mit **715 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 215,93 s. Geprüft sind die Handbuchsuche aus dem Guide ohne frischen Materialscan, die Zuordnung zur Gegenstands-ID, geänderte Preise und die Post nach der passenden Kaufbestätigung. Forever-Abnahme offen. Alle 93 Dateien im Installations-ZIP per SHA256 geprüft. Paket-SHA256 ACCF6AB8812AFF2E82E934E4D4BC46B61A4BD9CB5B67D6262EFEBC532BAE7469. [Testbericht](reports/tests/20261130-083839-d98d2d.zip) · [Testbuild](reports/tests/CraftDeja-3.9.1-Rezeptbuch-AH-Testbuild.zip)

**Trainerkarte, 30.11.2026.** Arbeitsbaum auf `51cd410e164c975677710f9422d0d82b40464a31`, Basis 3.9.1. Vollständige WoWLua-Suite im Release-Profil mit **714 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 251,53 s. Geprüft wurden die getrennten Bezugswege in Erster Hilfe, die Kartenposition für belegte Quellen in neun Berufen und einmaliges Öffnen pro sichtbarem Lernschritt. Pan und Zoom wurden über die simulierte Karten-API geprüft. Forever-Abnahme offen. Alle 93 ZIP-Dateien per SHA256 geprüft. Paket-SHA256 `FABFC6EAD898A33072B7E667DD9C7F1D1C6BF288D66CEB885A6ACFC83E6E53D1`. [Testbericht](reports/tests/20261130-081654-1ecae1.zip) · [Testbuild](reports/tests/CraftDeja-3.9.1-Trainerkarte-Testbuild.zip)

**Messingdesign und Goblin-Logo, 30.11.2026.** Lokaler Arbeitsbaum auf `51cd410e164c975677710f9422d0d82b40464a31`, Basisversion 3.9.1. Release-Profil, WoWLua 0.13.14, **711 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 272,08 s. Die Rezeptbeschaffung bis Skill 300 prüft den Messingrahmen und die vorhandenen Kaufabläufe. Die deutsche WoWLua-Aufnahme zeigt das Fenster mit dem neuen Logo. Alle 93 Paketdateien per SHA256 geprüft. Paket-SHA256 `0AE6F8C26F4B79CA3A49154B3B49DA61909774580051F79D9CDE1D285D517062`. Forever-Abnahme offen. [Testbericht](reports/tests/20261130-080546-69a76c.zip) · [Ansicht](reports/tests/messingdesign-rezepte-bis-300.png) · [Testbuild](reports/tests/CraftDeja-3.9.1-Messingdesign-Testbuild.zip)

**Messingkonsole, 30.11.2026.** Lokaler Arbeitsbaum auf `51cd410e164c975677710f9422d0d82b40464a31`, Basisversion 3.9.1. Release-Profil, WoWLua 0.13.14, **711 bestanden, 0 fehlgeschlagen, 0 übersprungen** in 241,38 s. Geprüft wurden lange deutsche Beschriftungen, Münzfarben, kompaktes und aufgeklapptes Layout, Stufensperre und einmaliges Starten beziehungsweise Stoppen des Bereitschaftsimpulses. Die WoWLua-Aufnahmen zeigen feste Zustände. Wiedergabe des Flipbooks und Darstellung im Forever-Client sind offen (GUIDE-BRASS). 93 Dateien im Installations-ZIP per SHA256 gegen den Paketordner abgeglichen. Paket-SHA256 `B487C23AD64E12DFF568ACF4131F467A332A017A06E0E41CFE647446E3A24454`. [Testbericht](reports/tests/20261130-074420-b08bb0.zip) · [Prüfsummen](docs/evidence/3.9.1-messingkonsole-manifest.json) · [Testbuild](reports/tests/CraftDeja-3.9.1-Messingkonsole-Testbuild.zip)

**AH-Losgröße bei Einzelauktionen, 29.11.2026.** Lokaler Arbeitsbaum auf e0808fe14ee5ecab12400d8ff46539fab07c0f7f, Basis 3.9.0-beta.28. Release-Build und vollständige WoWLua-Suite mit 709 bestanden, 0 fehlgeschlagen, 0 übersprungen in 232,88 s. Fall aus dem Screenshot bei Bedarf 1 und Budget 42s 75c geprüft. Der Einzelkauf für 42s 98c bleibt außerhalb des Budgets. Das Los mit zwei Ruten für 38s 44c erscheint mit voller Menge und Gesamtpreis und wird nach Bestätigung mit zwei Stück zur Post gebucht. Echter Sofortkauf und Abholung in Forever offen. 82 Paketdateien gegen den lokalen Release-Build per SHA256 geprüft. [Testbericht](reports/tests/20261129-212533-5f9f92.zip) · [Prüfsummen](docs/evidence/beta28-ah-item-lot-manifest.json)

**Sofortkauf im Guide, 29.11.2026.** Lokaler Arbeitsbaum auf e0808fe14ee5ecab12400d8ff46539fab07c0f7f, Paketbasis 3.9.0-beta.28. WoWLua 0.13.14, Release-Build, 709 bestanden, 0 fehlgeschlagen, 0 übersprungen in 248,56 s. Gemischten Einkauf für Echtsilberrute und Arkanitrute mit passenden und unzulässigen Angeboten, Preisänderung, doppeltem Klick, unpassenden und doppelten Bestätigungen sowie Postabholung geprüft. Bestätigung und Bestand wurden simuliert. Das Forever-Log bestätigt bisher das Öffnen der Angebotsansicht. 82 Dateien im Testbuild per SHA256 mit dem Release-Build abgeglichen. [Testbericht](reports/tests/20261129-211403-68da6f.zip) · [Prüfsummen](docs/evidence/beta28-ah-item-buyout-manifest.json)

**Einzelauktionen für AH-Zutaten, 29.11.2026.** Lokaler Arbeitsbaum auf e0808fe14ee5ecab12400d8ff46539fab07c0f7f, Paketbasis 3.9.0-beta.28. WoWLua 0.13.14, vollständige Suite mit Release-Build, 709 bestanden, 0 fehlgeschlagen, 0 übersprungen in 226,25 s. Zwei Stapelwaren und eine Einzelauktion im selben Rutenauftrag getestet. Die Einzelauktion wird beim Öffnen nicht als Kauf verbucht. Der Emulator-Test simuliert den Eingang über den Taschenbestand. Echter Kauf und Abholung in Forever sind offen. 82 Dateien des lokalen Testpakets per SHA256 mit dem Release-Build abgeglichen. [Testbericht](reports/tests/20261129-210143-72813c.zip) · [Prüfsummen](docs/evidence/beta28-ah-item-material-manifest.json)

## Händlerabfragen, Ausgangsmessung vom 29.11.2026

3.9.0-beta.28 auf e0808fe14ee5ecab12400d8ff46539fab07c0f7f. WoWLua 0.13.14 mit zwei Angeboten, sichtbarem Guide und Berufsfenster geschlossen. Gezielt StockRefillSuite und GuideIdleSuite ausgeführt, **22 bestanden, 0 fehlgeschlagen, 0 übersprungen**. Die Werte zählen Aufrufe von `readMerchantOffer`, `refreshNextStep` und `renderNextStep` in dieser Reihenfolge. Der Aufruf der Renderfunktion zählt auch dann, wenn die UI den gleichen Zustand behält.

| Phase | Auffüllung an | Auffüllung aus |
|---|---:|---:|
| Händler öffnen | 24 / 5 / 5 | 4 / 3 / 3 |
| Drei Händler-Updates | 36 / 6 / 6 | 6 / 3 / 3 |
| Zehn Sekunden Leerlauf | 40 / 10 / 10 | 0 / 10 / 10 |
| Teilkauf und Bestandsereignis | 18 / 5 / 5 | |
| Händler schließen und zweiten öffnen | 24 / 5 / 5 | |

Der sichtbare Kaufbedarf wechselt nach drei gekauften Stück von 8 auf 5. Beim Händlerwechsel bleiben 5 offen und es erfolgt kein weiterer Kauf. Der erste Messlauf gibt die Zähler über gezielte Diagnosefehler aus, weil WoWLua die Ausgaben bestandener Tests ausblendet. Der anschließende erfolgreiche Lauf prüft dieselben Abläufe und verwendet die Messwerte als Obergrenzen. Quell- und Testprüfsummen stehen in der jeweiligen METADATEN.json. Live-Messung und Release-Build sind offen. [Messprotokoll](reports/tests/20261129-205702-23850f.zip) · [Bestandener Testlauf](reports/tests/20261129-205726-795c2e.zip)

**Beta.28 veröffentlicht, 28.11.2026.** Tag v3.9.0-beta.28 auf 109064c9b521cb21d3ac4f48b5ee51abdd0d375b. [Workflow](https://github.com/DejaBansh/CraftDeja/actions/runs/46095301431) erfolgreich. [CurseForge-Datei 9861342](https://www.curseforge.com/wow/addons/craftdeja/files/9861342) für Forever 1.60.1, Beta. 706 Tests bestanden. Alle 89 Dateien im CDN-Paket per SHA256 mit dem Release-Dry-Run abgeglichen. Die öffentliche Hauptbeschreibung wird separat in der Author Console gepflegt.

**Kochkunst 225 → 300, 28.11.2026.** Lokaler Build 3.9.0-beta.27 auf 776d0ce3b48a5c803fe22652a1b89ea21a79681f, Basis 2c50423. Release-Profil, WoWLua 706 bestanden, 0 fehlgeschlagen, 0 übersprungen. Bestandslücken, Teillieferung, fehlendes Angebot, Post, Bank, Kartenklick, Queststatus und neue Ranggrenze simuliert. Echter Kauf, Dialog und Rangbelohnung in Forever offen (COOK-6610). [Testbericht](reports/tests/20261128-024151-b65c86.zip) · [Quellprüfsummen](docs/evidence/beta27-cooking6610-manifest.json).

**Release 3.9.0-beta.27, 24.11.2026.** Tag v3.9.0-beta.27 auf 8d66c68050882d99cc49c9cdc9c7a3f52aa06fbd. [GitHub Actions](https://github.com/DejaBansh/CraftDeja/actions/runs/45334384376) erfolgreich. [CurseForge-Datei 9786102](https://www.curseforge.com/wow/addons/craftdeja/files/9786102) für Forever 1.60.1, Beta. 689/0/0 im Release-Dry-Run, 89 Dateien im öffentlichen CDN-Paket einzeln per SHA256 abgeglichen. Hauptbeschreibung separat für die Author Console vorbereitet.

**OneForAll-Quellen, 23.11.2026.** Installierter lokaler beta.27-Kandidat auf cf51214966014ccfb9123b262580a494246aec1e plus Arbeitsbaum. 3.138 Rezeptbeziehungen abgeglichen, 168 weitere Boss-Zuordnungen. Alle 4.125 Zutaten-Händler-Paare auflösbar. WoWLua 0.13.14: 689 bestanden, 0 fehlgeschlagen, 0 übersprungen (285,46 s). 89 installierte Dateien sowie Backup geprüft. Nächste Live-Abnahme: OFA-SOURCES, Rezept 7751 bei Lizbeth Cromwell und begrenzt verfügbares Rezeptangebot. [Bericht](reports/tests/20261123-210708-559a1e.zip) · [Installation](reports/install/oneforall-210708/Installationsbericht.zip).

Lokaler Hgarth-Kandidat beta.27 auf Basis cf51214966014ccfb9123b262580a494246aec1e plus Arbeitsbaum, 23.11.2026. 375 Lehrerlisten geprüft. WoWLua: 688 bestanden, 0 Fehler, 0 übersprungen in 217,79 s. Materialreserve vor der Anreise und verfügbare Lernschritte am Lehrer geprüft. 86 installierte Dateien und Backup per SHA256 verifiziert. Nächste Live-Abnahme: Packliste und Lernschritt bei Hgarth in Sonnenfels. Weitere Datenlücken unter DATA-TRAINERS. [Tests](reports/tests/20261123-203103-19c91f.zip) · [Installation](reports/install/hgarth-203103/Installationsbericht.zip).

**Godan und Verlaufsprotokoll**, 23.11.2026. Lokaler beta.27-Build auf `cf51214966014ccfb9123b262580a494246aec1e` plus Arbeitsbaum. WoWLua/Camelot: 687 bestanden, 0 fehlgeschlagen, 0 übersprungen in 244,94 s. Geprüft wurden Quellenwahl für Rezept 13637 und Gestaltung der Log-Aktionen beim ersten Öffnen. Der alternative Lehrer und die Darstellung im Forever-Client bleiben zur Live-Abnahme offen. [Testbericht](reports/tests/20261123-194415-07837e.zip).

**Münzfarben**, 23.11.2026. Release-Build beta.27, Basis `6daffa3fc5c27449e07a441cb6a75dccc178b5f0` plus Arbeitsbaum. 686 bestanden, 0 fehlgeschlagen, 0 übersprungen in 205,39 s. Geprüft wurden die Formatierung von 1g 2s 13c, negative und anteilige Kupferbeträge sowie das Preisangebot im Kaufbutton. [Bericht](reports/tests/20261123-175825-ec906d.zip).

**Händlerhinweis im kompakten Guide**, 23.11.2026. Lokaler Release-Build beta.27, Basiscommit `6daffa3fc5c27449e07a441cb6a75dccc178b5f0` plus Arbeitsbaum. In WoWLua/Camelot sind 686 Tests bestanden, 0 fehlgeschlagen, 0 übersprungen (210,60 s). Der Händlerfall prüft Item-ID 2880, Menge 10, Tooltip-Name und den Wechsel zwischen Guide und Optionen. [Testbericht](reports/tests/20261123-155412-2e49bd.zip). Die visuelle Abnahme im Spiel ist offen.

**BAG_UPDATE_DELAYED-Optimierung**, 26.11.2026. Lokaler Arbeitsbaum-Stand auf `34a90a60c33e3c33fae3bc0f396c5f6f0383909e` plus uncommittierte Änderung in `src/Inventory.lua` (synchroner Inventarscan bei geöffneter Bank durch das bestehende `dirty`-Debounce-Intervall ersetzt) und neue Suite `tests/InventoryDebounceSuite/inventory-debounce.test.wowlua`. Dev-Profil via `tools/Test-CraftDeja.ps1 -Profile dev`: **696 bestanden, 0 fehlgeschlagen, 0 übersprungen** (328 Dateien), 228,33 s. ZIP SHA256 `dec3f38a99741840968d289b7270820581d2f4c67937a0e2da4d143476b467f9`. 7 neue deterministische Tests: 5/7 schlagen mit dem bisherigen Code fehl (Fehlschlagsnachweis), 7/7 nach der Optimierung (4,80 s). Gemessene Reduktion bei 50 Delay-Events mit offener Bank: 50 Synchron-Scans → 1 Scan (98 %), 450 → 9 GetItemCount-Aufrufe (98 %). Basiscommit und änderungsführender Arbeitsbaum getrennt dargestellt; der Lauf ist kein Release/keine Release-Evidenz, deshalb bleibt der Release-Nachweis in docs/evidence/index.json unberührt. [Bericht](reports/tests/20261126-023618-f9e921.zip).

Stand: 23.11.2026. Maschinenlesbare Nachweise in [docs/evidence/index.json](docs/evidence/index.json).

## Beta.27 · Rezeptbeschaffung und Herstellserien

Zweite Meisterpult-Probe vom 23.11.2026, Basis `6daffa3fc5c27449e07a441cb6a75dccc178b5f0` plus Arbeitsbaum. Release-Build und vollständige WoWLua-Suite: 685 bestanden, 0 fehlgeschlagen, 0 übersprungen in 196,50 s. Geprüft wurden unter anderem Händlerguide mit Materialwahl, Optionen, Rückkehr und Werkstattpult-Navigation. [Bericht](reports/tests/20261123-154140-5bf06d.zip), [Quell- und Grafikprüfsummen](docs/evidence/beta27-meisterpult-v2-manifest.json). Installationsvergleich: 86 Dateien identisch. UI-27 bleibt zur Spielabnahme offen.

Der nachfolgende Meisterpult-Prüfstand vom 23.11.2026 basiert auf `6daffa3fc5c27449e07a441cb6a75dccc178b5f0` plus Arbeitsbaum. Vollständiger Release-Build und Camelot-Quellsuite mit 683 bestandenen, 0 fehlgeschlagenen und 0 übersprungenen Tests in 238,90 s. Nachweis `beta27-meisterpult-local-full` im Index. Separater Emulatorabruf des geöffneten Händlerguides mit 10 Fluxus. Lokale Forever-Installation per SHA256 bestätigt. Sichtprüfung durch den Spieler offen (UI-27).

Vollständige WoWLua/Camelot-Quellsuite mit Blizzard-UI, 683 bestanden, 0 fehlgeschlagen, 0 übersprungen, 219,87 Sekunden. Lokale Paketversion `3.9.0-beta.27-alpha+6daffa3`, Basis `6daffa3fc5c27449e07a441cb6a75dccc178b5f0` plus Arbeitsbaum. Der erste Zwischenlauf hatte einen Dateizugriffsfehler beim Laden einer Suite. Der abschließende Lauf prüfte den fertigen Quellstand. Bericht und SHA256-Quellmanifest stehen in [docs/evidence/index.json](docs/evidence/index.json), Eintrag `beta27-procurement-local-full`. Bericht `reports/tests/20261123-072955-849f50.zip`.

Die ProcurementSuite prüft sieben Fälle, darunter Kochkunst 219/225 mit sechs sicheren und 30 ausdrücklich gewählten Versuchen, grüne Materialreserve, unterschiedliche Rezeptwege, einen Händlerkauf mit verzögertem Eingang und den exakten AH-Sofortkauf samt Preisänderung und Beleg-ID. Die bestehende RodSuite prüft Werkzeugketten und die Rückkehr zum Hauptauftrag. Ungeklärt bleibt, welcher Clientzustand den gemeldeten Silberruten-Stillstand ausgelöst hat. Der kurze Forever-Test steht unter PROC-27.

## Ingenieurskunst 1–300, zusammenhängende WoWLua-Abnahme

**300/300 erreicht, „Fertig“ erst am Ziel.** WoWLua 0.13.14, Camelot, deutsche Guide- und
Client-Texte, simulierter Charakter auf Stufe 60. Lokaler Build
`3.9.0-beta.26-alpha+6daffa3` mit Release-Profil. Testbasis
`6daffa3fc5c27449e07a441cb6a75dccc178b5f0` plus neuer lokaler Test.
Addon-Laufzeitquellen und Build-Konfiguration stimmen mit dem Tag-Quellstand überein.

- Einzeltest **1/0/0** in 9,93 s. [Einzelbericht](reports/tests/20261121-044754-876855.zip).
- Gezielte Regressionen für Rang, Route, Guide, Undercity und Produktion **71/0/0**
  in 38,67 s, 39 Dateien. [Bericht mit Prüfsummen](reports/tests/20261121-044823-d557c7.zip).
- Die Simulation verwendet eine kontrollierte Kupferrohr-Variante mit festen Zutaten,
  Preisen und Skillchancen. Der vollständige native Rezeptkatalog pro Rang, echte
  Auctionator-Angebote und die Forever-Ökonomie sind nicht Bestandteil des Durchlaufs.
  AH-Preisstand und Kaufdialog kommen aus der Testumgebung. Die Auftrags- und Guide-Logik
  sowie die Ereignisverarbeitung stammen aus CraftDeja.

| Übergang im selben Auftrag | Auslöser | Ergebnis |
|---|---|---|
| 1/75, AH | Beruf öffnen, im Werkstattpult Route planen, AH-Suche | 74 Herstellungen, 148 Barren und 74 Fluxus. Zwei bestätigte Barren im Teilkauf lassen 146 im AH offen. |
| AH → Post → Händler | Kaufbestätigung, Post geöffnet, bestätigter Taschenzuwachs, Händler geöffnet | Postbedarf erst nach verbuchtem Bestand erledigt. Der Händler bietet 74 Fluxus an. |
| Händler → Herstellung | Kaufklick und Taschenupdate, danach Klick auf den nativen Herstellknopf | 74 Herstellungen verbrauchen die Zutaten, eine davon ohne Skillpunkt. Bei 74/75 plant der Guide genau eine weitere Herstellung mit zwei Barren und einem Fluxus. |
| 75/75 → 75/150 | Trainer öffnen, „Rang lernen“, Client bestätigt höhere Grenze | Genau ein bestätigter Trainingskauf, derselbe Auftrag fordert die nächste Materialmenge an. |
| 150/150 → 150/225 und 225/225 → 225/300 | „Lehrer zeigen“, manueller Kauf im simulierten Trainerfenster, höhere Grenze per Client-Ereignis | Guide setzt denselben Auftrag nach beiden Rangwechseln fort. Für diese Ränge fehlt der verifizierte Kauf anhand der Service-ID. |
| 300/300 | Bestätigter Herstellungserfolg | „Fertig“ ist deaktiviert. Beide simulierten Zutatenbestände sind aufgebraucht. |

Die anfänglichen Fehler des Testaufbaus betrafen die native Frame-Attrappe, den
Rangbalken und erlaubte AH-/Händler-Übergänge. Der bereinigte Lauf erreichte 300.
Der separate, frühere isolierte Guide-Test scheiterte an der anfänglichen
Sichtbarkeitsprüfung. Der Lauf der gesamten Undercity-Testdatei reproduzierte den Fehler
nicht. Die echte Sichtbarkeit bleibt Teil der Live-Abnahme.

**Forever-Checkliste:** An einem erreichbaren Rang einen Teilkauf bestätigen und Post
abholen. Händlerangebot und Restmenge prüfen und den originalen Herstellknopf am Amboss
verwenden. Bei einer Herstellung ohne Skillpunkt auf offenen Bedarf achten. Bei 75/75
prüfen, ob der Guide den passenden Lehrer zeigt und erst mit 75/150 weiterplant.
Für 150/150 und 225/225 den Rang im Lehrerfenster lernen und die Fortsetzung prüfen.
Der Abschluss bei Skill 300 kann mit einem höherstufigen Testcharakter abgenommen werden.

## Veröffentlichung von beta.26

- Exakter Tag `v3.9.0-beta.26`, Commit `e6cb2909067f41ebc2e3e9def59e3c0274c58606`.
  Lokaler Dry Run mit **675/0/0** in 219,90 Sekunden und **26/0** Pipeline-Prüfungen.
  [Lokaler Testbericht](reports/beta26-release-check/reports/local-dry-run/artifacts/TEST-REPORT.zip).
- [GitHub Actions](https://github.com/DejaBansh/CraftDeja/actions/runs/44815834310) mit
  **675/0/0**, erfolgreichem Beta-Upload als Datei 9722537 und vorbereiteter Projektbeschreibung.
  Die 81 entpackten Dateien des CI-Pakets entsprechen dem Dry Run. Die öffentlich
  heruntergeladene ZIP stimmt bytegenau mit dem Upload-Beleg überein.
- Der lokale Dry Run wurde in einem sauberen Klon ausgeführt. Die erfassten
  Test- und Eingabedateien stimmen nach Zeilenende-Normalisierung mit dem Arbeitsbaum überein.
  Rohprüfsummen beziehen sich auf den Klon. Der Nutzer hat den vorherigen Kandidaten im Spiel
  als gut laufend bestätigt. Die detaillierte Forever-Matrix bleibt offen.

## Berufsübergreifende Zielbestände und Guide, Kandidat vor Veröffentlichung

- Vollsuite mit WoWLua 0.13.14 und Camelot unter Windows, **675 bestanden,
  0 fehlgeschlagen, 0 übersprungen**, 325 Dateien, 216,40 Sekunden. Der
  [Bericht](reports/tests/20261120-213753-9e940a.zip) enthält Quellprüfsummen und Protokoll.
- Geprüft sind Quellenzusammenführung je Item-ID, Berufswechsel, Charakterwechsel,
  vorhandener Rezeptstand nach erneutem Initialisieren, neue Rezepte und der Händlerablauf
  von der Zeilenauswahl über Ziel 20 bei Bestand 12 bis zur bestätigten Auffüllung.
- Die Tests prüfen die Auftragsbearbeitung im Werkstattpult und den Wechsel aus der
  Materialwahl in die Optionen und zurück. Ohne Ausblenden der Materialaktion scheitert
  die isolierte [Gegenprobe](reports/stock-guide-views/20261120-213909/reports/tests/20261120-214011-1b8714.zip)
  an der Sichtbarkeitsprüfung. WoWLua-Ansichten in 1080p bei UI-Skala 65 % für
  [Zielbestände](reports/stock-guide-views/20261120-213909/stock.png),
  [Guide](reports/stock-guide-views/20261120-213909/guide.png) und
  [Optionen](reports/stock-guide-views/20261120-213909/options.png).
- [Installierbares ZIP](dist/packages/stock-guide-rc-20261120-213753-9e940a/CraftDeja-3.9.0-beta.25-Zielbestaende-Guide-RC.zip),
  Release-Profil `3.9.0-beta.25-alpha+b080727`. Alle 81 ZIP-Dateien mit dem Build
  abgeglichen. TOC, Forever-Interface, Grafiken, Lizenzen und Spieler-Runtime geprüft.
  SHA256 `56EF5AC4614BC111B78609A9DCBC4F4D838E72837F2A52E5ED9AC57871E00CF4`.
- Die Live-Abnahme in Forever bleibt offen. Die exportierten Forever-API-Dokumente 1.60.1.71037
  führen `GetProfessionSpells`, `GetProfessionInfoByRecipeID` und `NEW_RECIPE_LEARNED`.
  Der Reiter übernimmt nur individuell bestätigte Ausgaben. Wie viel der Client bei
  geschlossenem Berufsfenster tatsächlich liefert, gehört zur Live-Abnahme.

## Zielbestände im Hauptfenster, vorheriger Release-Kandidat

- WoWLua 0.13.14, Camelot unter Windows mit Blizzard-UI. Vollsuite **672 bestanden,
  0 fehlgeschlagen, 0 übersprungen**, 325 Dateien, 230,51 Sekunden.
  [Bericht mit Quellprüfsummen](reports/tests/20261120-210852-88c2a0.zip).
- Die StockRefillSuite deckt Namenssuche, Zieländerung, Giftmigration, anerkannte
  Teilbestände, verzögerte Händlerbestätigung, Rezept- und Händlerstapel ab. Die
  UndercityFlowSuite prüft Beruf, AH, Teilkäufe, Post, Händler, unterbrochene
  Herstellung und „Fertig“ innerhalb desselben Auftrags.
- Vier WoWLua-Ansichten bei 1920 × 1080 und 3440 × 1440 mit 65 % und 100 % UI-Skala
  sowie langem deDE-Testnamen. [Ansichten](reports/stock-workshop-matrix/20261120-210553/Zielbestaende-Matrix.png).
  Forever-Abnahme mit realem Addonset offen.
- [Installierbares ZIP](dist/packages/stock-ui-rc-20261120-210852-88c2a0/CraftDeja-3.9.0-beta.25-Zielbestaende-RC.zip)
  im Release-Profil `3.9.0-beta.25-alpha+b080727`. 81 ZIP-Dateien mit dem Build
  abgeglichen. Verifizierte TOC, Assets, Lizenzen und Laufzeit ohne Dev-Instrumentierung.
  SHA256 `24545B8918E19EA587E90BD4BF21BB2910D39827738F4A427782390A374D1320`.

## Guide und Zielbestände, lokaler Dev-Stand vom 20.11.2026

| Prüfung | Ergebnis | Nachweis |
|---|---|---|
| Vollständige Ausgangsmessung (beta.25, HEAD b080727) | 657/0/0, 205,31 s | reports/tests/20261120-193838-3b814e.zip |
| Zwei gezielte Gegenproben auf dem unveränderten Ausgangscode | 0/2/0: AH öffnet geschlossenen Guide, fertige Produktion fällt in Rezeptwahl | reports/guide-baseline-repro-20261120/source/reports/tests/20261120-195316-59381c.zip |
| Gezielte Prüfung Guide-, Händler-, Workshop- und Zielbestandsfälle | 65/0/0, 24,84 s | reports/tests/20261120-195711-923309.zip |
| Finale Vollsuite mit Dev-Build | **668/0/0**, 229,10 s, 325 Dateien | reports/tests/20261120-195751-596a7e.zip |
| Vollsuite des installierten Release-Profils | **668/0/0**, 205,63 s, 325 Dateien, Forever 1.60.1.71037 | reports/guide-install-20261120-201022/source/reports/tests/20261120-201109-7717f0.zip |
| Installation des lokalen Guide-Teststands | 77 installierte Dateien stimmen mit dem Build aus der Release-Vollsuite überein. Vorhandenes RAR gesichert und verifiziert. | reports/install/guide-test-verified-20261120-201506-bericht.zip |

Testumgebung: Windows, WoWLua 0.13.14, Camelot mit Blizzard-UI des installierten Clients
Forever 1.60.1.70959. Der erste Ausgangslauf scheiterte am Cachezugriff, bevor ein Test lief
(reports/tests/20261120-193733-70798b.zip). Nach Cache-Aufbereitung lief die Ausgangssuite vollständig.
Die erste geänderte Vollsuite wies alte Sichtbarkeitsannahmen in Händler-/Workshop-Fixtures
und fehlende Argumente im Login-Fixture aus. Die bestehenden Kauf- und Mengenassertionen wurden
beibehalten und die Fixtures verwenden einen ausdrücklichen Einstieg in den Guide.

Der neue Kupferrohrfall prüft eine Folge von 4+6 bestätigten Barren, Post in zwei Lieferungen,
5 Fluxus, native Rückkehr zum Beruf, Abbruch nach 2 und Fortsetzen mit 3 Versuchen bis 70.
Der native Abbruch-Payload wird kontrolliert an den registrierten Handler übergeben.
Der Bankablauf prüft Einlagern und Entnehmen einschließlich Teilbestand und vollem Zielcontainer.
Zielbestände testen Taschenbestätigung für Gifte, feste Mehrfachausbeute für ein Alchemie-Fixture,
direkte Kaufware, verspätete Angebote und Bag-Updates, Sitzungsstart, erneuten Bedarf, Gold und Taschenplatz.
Die Live-Klickfolge steht in docs/GUIDE_FULL_FLOW_DEV.md. Dev-Build `dev e91506af` in dist/dev/CraftDeja.

## Veröffentlichter Stand beta.25 vom 17.11.2026

| Prüfung beta.25 | Ergebnis | Nachweis |
|---|---|---|
| Lokale Vollsuite, release-Build | 657/0/0; 208,54 s | reports/tests/20261117-054821-3541b2.zip |
| Material-/Rangregressionen | 23/0/0; 7,58 s, emulierte Ansichten | reports/tests/20261117-054730-b4238e.zip |
| Kanonischer getaggter Checkout | 657/0/0; 200,99 s | reports/curseforge-beta25-local/source/reports/tests/20261117-055309-55a048.zip |
| Tatsächliches Actions CI | 657/0/0; 660,03 s; 26 Releasechecks | [Run 44020213463](https://github.com/DejaBansh/CraftDeja/actions/runs/44020213463) |
| UI-Matrix | 1920×1080 / 3440×1440, UI 65%/100%, je 14/0/0 | reports/workshop-matrix/20261117-054835/MATRIX.json |
| Installation / Veröffentlichung | 77 installierte / 81 Distributionsdateien geprüft | reports/install/beta25-20261117-055802-bericht.zip |

Gesamtbericht: reports/material-sources-beta25.zip. reports/-Pfade sind lokal und ignoriert;
in einem neuen Checkout können sie fehlen. Fehlend ist nicht bestanden.
Versionierte Quellen-/Test-/Inputhashes: docs/evidence/beta25-source-manifest.json.
Die lokale Vollsuite lief auf Basiscommit plus uncommittierter Implementierung; Manifest
nennt deshalb Test-Basiscommit und späteren Release-Commit getrennt. Die geprüften Bytes zählen.

Umgebung: Windows, wowlua 0.13.14, Camelot-/Blizzard-UI-Quellemulation, Forever 1.60.1/70938.
Simulation beweist keine FPS, echten Preise, geschützten Live-Aktionen oder Live-Grafikabnahme.
Bekannte W1034-/Testlocal-Warnungen sind keine Compilerfehler.

Windows-Addonprüfungen ausschließlich über tools/Test-CraftDeja.ps1 starten;
für Releaseprüfung -Profile release ausdrücklich setzen. Anleitung: docs/TEST_REPORTS.md.
Isolierte technische Prüfung des Projektchecks: docs/PROJECT_CONTEXT.md.
Keine neue vollständige Addonsuite für diese Übergabearbeit behaupten.
Ältere Zwischenläufe: [Archiv](docs/archive/2026-11-17-handoff/TEST_RESULTS.md).

## 26.11.2026 - PERF-001: Passive hidden guide

Periodic guide refresh is skipped only when the guide is hidden,
no profession is active, and the owner's active route waits for
a profession to open. Transaction and explicit refresh paths
remain unchanged.

Baseline: 79db8a149c184315c355a67e0aa43deba8b85ec5.
Changed: src/Run.lua.
Regression suite: tests/GuideIdleSuite/guide-idle.test.wowlua.
Local release build: passed.
Source emulator: 705 passed, 0 failed, 0 skipped (329 files).
WoWLua 0.13.14, 254.79 seconds.
Report: reports/tests/20261126-065943-c236fd.zip.
Live CPU verification and red baseline test remain open.
No installation or publication.
