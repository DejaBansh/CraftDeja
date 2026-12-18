# 5.14H.1 · Methode und Reproduktion

Stand 18.12.2026. Nur isolierte Entwicklung im technischen Worktree. Die [Ergebnisse](PHASE514H1_RESULTS.md), [API-Matrix](PHASE514H1_MATRIX.md) und [Übergabe](PHASE514H1_HANDOVER.md) gehören zusammen.

## Vergleichsbasis

Direkt bei DejaBansh/CraftDeja zuerst development 9bfc9c065871e1b4e552eb19753d5e51c8198175, dann codex/craftdeja-4x-phase514-start 86d9eac1fcd7c5012a70a3979568a9b2dfba6726 und main 711d463af4c17f1e711248bb409f1dd5fecfe303 gelesen. Keine Differenz zur Vorgabe. Technischer Arbeitsbaum anfangs sauber und synchron. Keine Integration einer anderen Linie.

H aus 1c52c0a18d99692d4cdb0f9c5afd32ace414b64b mit unverändertem entpacktem Original, ZIP und Manifest. Der Vergleich variiert zuerst allein den Build beim identischen gültigen Fall. Erst danach Fehler-, Kontext- und Grenzfälle. Die Sollmatrix in Check514H1.py wird extern festgelegt und gegen das Manifest sowie die tatsächlich aus dem ZIP geladene Funktion geprüft. Verify514H1.lua prüft die fachlichen Ergebnisse unabhängig davon.

## Quellen

Wow.exe und lokaler Installationsstand ergeben 1.60.1.71542. WoWLua meldete beim Projektlauf den Bezug des Camelot-UI-Codes aus dieser Installation. Verglichen wurden zwei abgeschlossene lokale Extrakte unter `~/.wowlua/cache/blizzard-ui/camelot-installed-1.60.1.<Build>/Interface/AddOns`, jeweils 71427 und 71542. Die [Hashliste](evidence/forever-phase5-14h1-api.tsv) dokumentiert die untersuchten Primärdateien und beide Abweichungen. Die Quellen selbst bleiben lokal.

Audit514H1.py verglich 2.783 gegen 2.784 Lua-Dateien. Alle 643 generierten API-Dateien sind bytegleich. Index-SHA-256 in beiden Fällen `65f58124ff3815c1d29977a34451f9c986bf62912ff5e84541173bea9140a6ae`. Nur Languages.lua wurde verändert und Camelot/InterfaceUtilOverrides.lua ergänzt. Sprache und Store-/Abonnementoberfläche ändern keinen untersuchten Vertrag. Diese Aussage erfasst weder nativen C-Code noch Serververhalten. GetBuildInfo deklariert den Typ des Interfaces. Der konkrete Wert 16001 für den gestarteten 71542 ist offline nicht unabhängig bestätigt.

Das lokale Suchinventar erfasst 95 untersuchte Dateien einschließlich der 41 Eingaben und 535 Trefferzeilen. Heuristische Klassifizierung mit fachlicher Prüfung der relevanten Stellen ergibt 252 Herkunft/Version, 224 Test, 27 Identitäts- oder Freigabestellen, 21 Paket/Export und 11 Historie/Kommentar. SkillPlan, Workshop, ProfitTest, SkillSales und Watch verwenden Buildangaben u. a. für Datenherkunft. WatchView zeigt Beobachtungen. Die historischen Angaben in Queue und Adapter stellen keine Erlaubnis für weitere Clients dar. Die Exporterkennung des zusätzlichen Versionssegments wurde mit echtem synthetischem CDJS unter Windows PowerShell geprüft.

## Entscheidung und Reichweite

Statt verteilter Listen verwendet das bereits früh geladene Market.lua eine kleine funktionsbezogene Positivliste. Die drei Builds sind einzeln benannt. Eine Version oder eine bekannte Quelle allein genügt nie. Bei Altclients bleiben numerische Buildwerte auf die früher erlaubten Markt- und Transportpfade beschränkt. Fehlende alte Projektkonstanten sind dort toleriert, explizite Widersprüche gesperrt. 71542 erfordert beide Konstanten. Kein zusätzliches Modul und keine Hintergrundabfrage. Client.lua prüft auch den direkten Start und die Versandvorbereitung. Guide und SkillView unterscheiden die passive Ansicht in DE/EN. Der automatische Verkaufslistener bleibt auf dem Ziel inaktiv.

SkillAccess trennt Besuche und historische Hinweise. Ein passender Build erlaubt keine Übernahme aus einem früheren Besuch. Für 71542 müssen zusätzlich aktuelle Referenz, Revision, NPC und Kontext passen. SkillResale trennt Wert und Zugang. SkillAttempts prüft vor der Erfassung und Bestätigung auf den zugehörigen Build. NativeAHPriceStore wird zu PriceStore.lua im Paket. Frühere Detaildatensätze ohne Build bleiben erhalten, gelten aber auch auf Altclients nicht mehr als belegte aktuelle Preise. Dies ist eine bewusste Einschränkung der Datenwiederverwendung, keine neue Clientberechtigung. Auf 71542 steht das Detailbuch für aktuelle Preise generell nicht zur Verfügung. Client.lua stammt aus CraftDejaForeverAHPhaseTwo. Die historischen Paketvarianten nutzen ihre festgelegten Quellstände. Das [Manifest](evidence/forever-phase5-14h1.json) ordnet die Eingaben über die Git-Blobs und die Ausgabe über Dateihashes zu.

## Wiederholung

Windows, PowerShell 7.7 mit .NET 11 für den Build, Windows PowerShell 5.1 für den Export, Git 2.56, Python 3.12.16 ohne -O, Lua 5.1.5 und WoWLua 0.13.14. Aus dem technischen Worktree mit den lokalen historischen Referenzen aus [H](PHASE514H_METHOD.md). $lua und $py sind absolute Pfade zu den jeweiligen Interpretern. Einen neuen leeren Ausgabebereich wählen. Keine alten Ordner überschreiben.

```powershell
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
$s='tools/forever-ah-phase2'
$hc='457ee93c8597249c209af66ca214969bb1c20222'
$out='reports/tests/forever-phase5-14h-1'
$t="$out/recheck-"+(Get-Date -Format yyyyMMddHHmmss)
if(Test-Path $t){throw 'occupied'}
$null=New-Item -ItemType Directory -Path $t
$cache="$HOME/.wowlua/cache/blizzard-ui/camelot-installed-1.60.1."
& $py -B "$s/Audit514H1.py" ("${cache}71427/Interface/AddOns") ("${cache}71542/Interface/AddOns") $t
foreach($part in 'final','repro'){
    & "$s/Build-Phase2.ps1" -Phase5 -Commit $hc -OutputDirectory "$t/$part"
}
& $py -B "$s/Check514H1.py" $t $hc $lua
& "$s/Test-514H1.ps1" -Lua $lua -Candidate "$t/final" -Output "$t/accept"
$name='CraftDejaForeverAHPhaseFive'
$h="reports/tests/forever-phase5-14h/final/exact/$name"
$r="$t/final/exact/$name"
$g="reports/tests/forever-phase5-14h/reference/exact/$name"
& $py -B "$s/Measure514H1.py" $lua $h $r "$t/perf"
$PSNativeCommandUseErrorActionPreference=$false # Matrix kontrolliert auch erwartete Fehlercodes selbst
& "$out/matrix.ps1" $lua $py $r $g "$t/verified"
& ./tools/Test-CraftDeja.ps1 -Profile release -SkipBuild
```

matrix.ps1 ist eine lokale Ausführungskopie der H-OFFLINE-ROUTINES.txt ab Invoke-PackageCase bis vor dem optionalen Projektlauf. Parameter für Interpreter, Paketpfade und Logs sowie Kennung H.1 angepasst. Die H-Bezeichnung in Vergleichslogs meint dabei den Kandidaten. SHA-256 der lokalen Kopie `B027654B3690E1EE41BACA0E6F5777DA84FE11BA8AF00D7D75B051A8841F0CEC`. Sie setzt wie H die lokalen Vergleichspakete und synthetischen Testdateien voraus. Neue Prüfer und der Kandidatenbau sind versioniert. Die unveränderten H-Originaldateien einschließlich des entpackten H-Verzeichnisses sind für den direkten Rotvergleich erforderlich.
