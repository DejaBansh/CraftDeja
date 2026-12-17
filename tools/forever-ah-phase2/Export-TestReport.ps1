param(
    [string]$SavedVariables,
    [string]$OutputDirectory,
    [switch]$Archive,
    [switch]$Reveal
)
$ErrorActionPreference='Stop'
if (!$OutputDirectory) {
    $docs=[Environment]::GetFolderPath('MyDocuments')
    if (!$docs) { throw 'Windows-Dokumenteordner nicht gefunden. Bitte OutputDirectory angeben.' }
    $OutputDirectory=Join-Path $docs 'CraftDeja-Testberichte'
}
function Show-ReportFile([string]$Path) {
    $Path
    if ($Reveal -and !$env:CDJ_EXPORT_NOPAUSE) {
        Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList ('/select,"'+$Path+'"')
    }
}
if (!$SavedVariables) {
    $root=Join-Path ${env:ProgramFiles(x86)} 'World of Warcraft\_forever_\WTF\Account'
    $files=@(Get-ChildItem -Path "$root\*\SavedVariables\CraftDejaForeverAHPhaseFive.lua" -File)
    if ($files.Count -ne 1) { throw 'Bitte genau eine CraftDejaForeverAHPhaseFive.lua auf die Export-CMD ziehen.' }
    $SavedVariables=$files[0].FullName
}
$source=(Resolve-Path -LiteralPath $SavedVariables).Path
# SavedVariables are data. Never load them as a script. Lua may serialize
# named fields in any order, so group by session id and sort by sequence.
function Convert-Record([string]$Text){
    $Text.Replace('%09',"`t").Replace('%5C','\').Replace('%22','"').Replace('%25','%')
}
$groups=@{}
$visits=[Collections.Generic.List[string]]::new()
$depth=0
foreach($line in [IO.File]::ReadLines($source)){
    if($line.Contains('CDJS|') -and $line -cmatch '^\s*(?:\[\d+\]\s*=\s*|\["summary"\]\s*=\s*)?"CDJS\|(\d+-\d+)\|([a-z]+)\|(\d+)\|([^"]*)"'){
        $id=$Matches[1];$area=$Matches[2];$seq=[int]$Matches[3];$body=Convert-Record $Matches[4]
        if(!$groups.ContainsKey($id)){$groups[$id]=[Collections.Generic.List[object]]::new()}
        $list=$groups[$id]
        $list.Add([pscustomobject]@{area=$area;seq=$seq;pos=$list.Count;body=$body})
    }
    # Pre-session 5.14B has one separate, undated-by-session NPC snapshot.
    if($line -cmatch '^\s*\["skillVisits"\]\s*=\s*\{'){$depth=1;continue}
    if($depth -gt 0){
        if($line -cmatch '^\s*(?:\[[^\]]+\]\s*=\s*)?\{'){$depth++}
        if($line -cmatch '^\s*\}'){$depth--}
        if($line -cmatch '^\s*\["(npc|trainer|vendor|kind|name|slot|location|zone|build|at|profession|state|fee|cost|required|item|spell|pack|stock|material|met|shape|linkType|product|mapping|left|bind|extended)"\]'){
            $visits.Add($line.Trim())
        }
    }
}
$sessions=@(foreach($id in $groups.Keys){
    $rows=$groups[$id]
    $end=@($rows | Where-Object {$_.area -ceq 'summary' -and $_.body -cmatch '^END \d+ \| omitted=\d+'})
    $start=@($rows | Where-Object {$_.area -ceq 'header' -and $_.body.StartsWith('START | ',[StringComparison]::Ordinal)})
    $completed=$start.Count -eq 1 -and $end.Count -eq 1
    [pscustomobject]@{id=$id;serial=[long]($id.Split('-')[1]);complete=$completed;rows=$rows}
})
$ordered=@($sessions|Sort-Object serial)
$lastClosed=$ordered|Where-Object complete|Select-Object -Last 1
function Format-Session($s){
    "=== Sitzung $($s.id) | Abschluss=$($s.complete) ==="
    if(!$s.complete){'UNVOLLSTAENDIG - kein eindeutiger Start/Abschluss'}
    if($s.rows | Where-Object {$_.area -ceq "summary" -and $_.body.Contains("measuredBlocks=")}){
        'Planungsbloecke ganze Sitzung | measuredNs/maxBlockNs in ns | peakContext = Version/Beruf/Abstand/Ausloeser/Strategie/letzte Phase | above8 >8ms | atLeast16 >=16ms | UI separat'
    }else{'Sitzungsmaximum aller Planungsbloecke unbekannt. Detailmaxima koennen unvollstaendig sein.'}
    'Skill offer: Slot | Spell | Vorlage/Material | Status | Preis/Gebuehr | Gebinde | Bestand | Rest | Beruf | Rang | Skill | Berufstext | Name | Bindung | Zusatzkosten | Linktyp | Produkt | Bedingung | API-Form | Zuordnung | Materialberufe | kaufbar'
    foreach($area in 'header','summary','errors','scan','trainer','vendor','history','actions','craft','sales','compact','plans'){
        $rows=@($s.rows|Where-Object {$_.area -ceq $area}|Sort-Object seq,pos)
        if(!$rows.Count){continue}
        $label=@{header='Uebersicht';summary='Statistik und Auslassungen';errors='Fehler und Abbrueche';scan='AH und Rueckbau';trainer='Lehrer';vendor='Haendler und Material';history='Fruehere skillVisits';actions='Ausloeser und Bedienung';craft='Passive Herstellung und Nachweis';sales='Verkauf und Zahlung (Zuordnung pruefen)';compact='Planverlauf | runs = Anzahl, plans = Berechnungen, lastDetail = letzte Detail-ID, us = aktive Zeit';plans='Ergebnisse und Performance'}
        "--- $($label[$area]) ---"
        if($area -eq 'plans' -and ($rows.body -match '^Skill \| advisor \|')){
            'advisor = Schema | Planversion | Aktion | Grund | Rezept | sofort | Bedarf extern gesamt | Ziel-ID | Menge | Zahlung | Fehlbetrag. Modell +1 ohne Garantie. npc_compare = Eigene Materialien + Zukauf - Produkt - Gebinderest = Mehraufwand in Kupfer. Kein Zahlungseingang.'
        }
        if($area -eq 'compact'){
            'npc = Haendler/Item:Ankauf je Stueck oder Grund:Taschen:Zukaufbedarf:geplant[:pack=Anzahl x Groesse + Rest]. gross5 in Fuenftelkupfer. Untergrenze ohne exakten Gewinn. Differenz nur bei Verwertung, kein Geldeingang.'
        }
        foreach($row in $rows){"$($row.seq) [$($row.area)] $($row.body)"}
    }
}
if($ordered.Count -and !$Archive){
    $lines=@(
        if(!$lastClosed){Format-Session $ordered[-1]}
        else{
            if($lastClosed.id -cne $ordered[-1].id){'Neuere Sitzung ohne Abschluss. Export der letzten abgeschlossenen Sitzung.'}
            Format-Session $lastClosed
        }
    )
}else{
$lines=@(foreach($line in [IO.File]::ReadLines($source)) {
    if($line -cmatch '^\s*(?:\[\d+\]\s*=\s*)?"CDJ5\|([^"]*)"') {
        $Matches[1].Replace('%09',"`t").Replace('%5C','\').Replace('%22','"').Replace('%25','%')
    }
})
if(!($lines -cmatch '^START ') -and !$ordered.Count){throw 'Keine CraftDeja-Testberichte gefunden.'}
# Preserve every raw line. Select the most recent attempt, plus its preceding
# full scan only when the persisted overview timestamp and market match.
$starts=@(for($i=0;$i -lt $lines.Count;$i++){if($lines[$i].StartsWith('START ')){$i}})
if($starts.Count){
$last=$starts[-1]
$latest=@($lines[$last..($lines.Count-1)])
$first=$last
if($starts.Count -gt 1 -and ($latest -cmatch '^Filter hybrid')){
    $marker=@($latest -cmatch '^Basis.bersicht ')|Select-Object -First 1
    for($i=$starts.Count-2;$marker -and $i -ge 0;$i--){
        $prior=$lines[$starts[$i]..($starts[$i+1]-1)]
        if($prior -cmatch ('^Markt.bersicht gespeichert \| nur Vorauswahl \| '+[regex]::Escape(($marker -split ' ',2)[1])+'$')){
            $first=$starts[$i]
            break
        }
    }
}
$summary=@('=== Letzter Test ===')
foreach($idx in $starts){
    if($idx -lt $first){continue}
    if($idx -ne $first -and $idx -ne $last){continue}
    $end=if($idx -eq $last){$lines.Count-1}else{$starts[[array]::IndexOf($starts,$idx)+1]-1}
    $run=@($lines[$idx..$end])
    $summary+=@($run -cmatch '^(OFFLINE-SIMULATION|START |Startkontext |Filter |ENDE |Rohpr.fung |Endstand |Replicate \| gelesen|Schl.ssel \||Blockzeit |Nach Antwort |FPS |Abschnitt |ID-Bilanz |Markt-IDs |Markt.bersicht gespeichert |Planzeiten |Vorauswahl |Katalog |Detailplan |Detailgrenze |TEILERGEBNIS |Detailbefunde |Handelsdaten |Einzelmarkt |Einzelplan |Abfragebudget |Abfragebilanz |Planentscheidungen |Vorschau |Taschenplan |Wirtschaft |Gebinde |Watch |Historie |Migration |Schema |OHLC\s|Trend\s|UI |Skill |Favoriten |Lernl.cke |Berufsfenster |Bedienung |Preisbezug |Einzelauktion |Lua-Heap |Details voll|Rezeptabdeckung |Profitzeit |Berichtsfehler |Planfehler |report.reason\s)' |ForEach-Object {'  '+$_})
    if(!($run -cmatch '^ENDE ')){$summary+='  Kein Abschlussbeleg'}
    $profit=$run -cmatch '^Treffer \d+/'
    if($profit){$summary+='  '+@($profit)[0]}
}
$lines=$summary+@('=== Rohdaten ===')+$lines
 }
if($visits.Count){$lines+=@('=== skillVisits | separater letzter Speicherstand, keine Sitzungszuordnung ===')+$visits.ToArray()}
foreach($s in $ordered){$lines+=@(Format-Session $s)}
}
[void][IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory))
$folder=(Resolve-Path -LiteralPath $OutputDirectory).Path
# Repeated double-click on an unchanged export returns the existing file.
foreach ($priorFile in (Get-ChildItem -LiteralPath $folder -Filter 'CraftDeja-Testbericht-*.txt' -File | Sort-Object LastWriteTimeUtc -Descending)){
    $reader=[IO.File]::OpenText($priorFile.FullName)
    $same=$true
    try {
        foreach($line in $lines){
            if(![string]::Equals($reader.ReadLine(),$line,[StringComparison]::Ordinal)){$same=$false;break}
        }
        if($same -and $reader.EndOfStream){Show-ReportFile $priorFile.FullName;return}
    } finally {$reader.Dispose()}
}
$target=Join-Path $folder ("CraftDeja-Testbericht-"+(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+".txt")
[IO.File]::WriteAllLines($target,[string[]]$lines,[Text.UTF8Encoding]::new($true))
Show-ReportFile $target