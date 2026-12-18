# Windows PowerShell 7, project root. Only synthetic data and separate output.
param([Parameter(Mandatory)][string]$Lua,[Parameter(Mandatory)][string]$Output,[string]$Candidate='reports/tests/forever-phase5-14h-1/final')
$ErrorActionPreference='Stop'
if(Test-Path $Output){throw 'Use an empty output path'}
$null=New-Item -ItemType Directory -Path $Output
$d='tools/forever-ah-phase2'
$addon='CraftDejaForeverAHPhaseFive'
$r="$Candidate/exact/$addon"
$old="reports/tests/forever-phase5-14h/final/exact/$addon"
function Invoke-LuaCase($id,$file,[string[]]$parameters){
    & $Lua "$d/$file.lua" @parameters *> "$Output/$id.log"
    if($LASTEXITCODE){Get-Content "$Output/$id.log" -First 6;throw $id}
    "PASS $id"
}
Invoke-LuaCase red Verify514H1 @($old,'H')
Invoke-LuaCase green Verify514H1 @($r,'H1')
Invoke-LuaCase commands Verify @($r,'phase5',"$Output/diagnostic.lua",'-','passive')
foreach($lang in 'deDE','enUS'){
    $t="$Output/$lang"
    foreach($part in 'seed','migration','wallet','restore','pages','event D','event C','event E','event reverse','event late','reserve D','batch same','batch mixed','batch close','batch logout','batch missing','negative onlyMoney','negative missing','negative npc','negative currency','negative late','rotate 341'){
        $role,$option=$part.Split(' ')
        if(!$option){$option='0'}
        Invoke-LuaCase "$lang-$role-$option" Verify514H @($r,$t,$lang,$role,$option,'2','-','71542')
    }
    $ps="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    foreach($suffix in '341','D','reserveD'){
        $path=& $ps -NoProfile -ExecutionPolicy Bypass -File "$d/Export-TestReport.ps1" -SavedVariables "$t.$suffix.lua" -OutputDirectory "$t-report-$suffix"
        if($LASTEXITCODE -or !(Test-Path $path)){throw "export $suffix"}
        $txt=Get-Content -LiteralPath $path -Raw -Encoding utf8
        foreach($k in '1.0.0-phase5.14H.1','71542','nativeSends=0','uiPeakUs='){if(!$txt.Contains($k)){throw "$lang $suffix $k"}}
        if($suffix -eq '341' -and !$txt.Contains('maxBlockNs=30000000')){throw 'peak'}
        "PASS $lang CDJS $suffix"
    }
}

foreach($b in '71346','71427','71542','71543'){
    foreach($lang in 'deDE','enUS'){Invoke-LuaCase "load-$b-$lang" Load514H1 @($r,$b,$lang)}
}
foreach($lang in 'deDE','enUS'){
    foreach($b in '71427','71542'){
        foreach($task in 'seed','colors','replay'){
            Invoke-LuaCase "modes-$b-$lang-$task" Verify514G @($r,"$Output/modes-$b-$lang",$lang,$task,'0','2','-',$b)
        }
        $rows=Get-Content "$Output/modes-$b-$lang-colors.log"|Where-Object {$_ -match '^COLOR\s'}
        if ($rows.Count -ne 150){throw 'color count'}
        if ($b -eq '71427'){$ref=$rows}
        elseif(Compare-Object $rows $ref -SyncWindow 0){throw 'color mismatch'}
    }
}
