param(
    [string]$SavedVariables,
    [string]$OutputDirectory
)
$ErrorActionPreference='Stop'
if (!$OutputDirectory) { $OutputDirectory=Join-Path $PSScriptRoot '../..' }
if (!$SavedVariables) {
    $root=Join-Path ${env:ProgramFiles(x86)} 'World of Warcraft\_forever_\WTF\Account'
    $files=@(Get-ChildItem -Path "$root\*\SavedVariables\CraftDejaForeverAHPhaseFive.lua" -File)
    if ($files.Count -ne 1) { throw 'Bitte genau eine CraftDejaForeverAHPhaseFive.lua auf die Export-CMD ziehen.' }
    $SavedVariables=$files[0].FullName
}
$source=(Resolve-Path -LiteralPath $SavedVariables).Path
$lines=@(foreach($line in [IO.File]::ReadLines($source)) {
    if($line -cmatch '^\s*(?:\[\d+\]\s*=\s*)?"CDJ5\|([^"]*)"') {
        $Matches[1].Replace('%09',"`t").Replace('%5C','\').Replace('%22','"').Replace('%25','%')
    }
})
if(!($lines -cmatch '^START ')){throw 'Keine CraftDeja-Testberichte gefunden.'}
# Preserve every raw line. Select the most recent attempt, plus its preceding
# full scan only when the persisted overview timestamp and market match.
$starts=@(for($i=0;$i -lt $lines.Count;$i++){if($lines[$i].StartsWith('START ')){$i}})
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
$folder=(Resolve-Path -LiteralPath $OutputDirectory).Path
# Repeated double-click on an unchanged export returns the existing file.
$priorFile=Get-ChildItem -LiteralPath $folder -Filter 'CraftDeja-Testbericht-*.txt' -File | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
if($priorFile){
    $reader=[IO.File]::OpenText($priorFile.FullName)
    $same=$true
    try {
        foreach($line in $lines){
            if(![string]::Equals($reader.ReadLine(),$line,[StringComparison]::Ordinal)){$same=$false;break}
        }
        if($same -and $reader.EndOfStream){$priorFile.FullName;return}
    } finally {$reader.Dispose()}
}
$target=Join-Path $folder ("CraftDeja-Testbericht-"+(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+".txt")
[IO.File]::WriteAllLines($target,[string[]]$lines,[Text.UTF8Encoding]::new($true))
$target