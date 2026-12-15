param(
    [Parameter(Mandatory)][string]$Fixtures,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$OriginalLiveReport
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5) { throw 'Use Windows PowerShell 5.1.' }
if (Test-Path -LiteralPath $OutputDirectory) { throw 'Output directory must be new.' }
$out = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
$reader = Join-Path $PSScriptRoot 'Read-Phase1Report.ps1'
$v5 = '1.0.0-offline.5'
$manual = 'Manuelle Pruefung erforderlich'
$open = 'Ressourcenfreigabe offen oder fehlgeschlagen'
$count = 0

function Read-Case([string]$Case,[string]$Path,[string]$Version,[string]$Verdict,[string]$Reason) {
    $sourceHash = (Get-FileHash -LiteralPath $Path).Hash
    $result = & $reader -Path $Path -ReportVersion $Version -OutputDirectory (Join-Path $out $Case)
    if ($result.Auswertung -cne $Verdict -or $result.Grund -cnotlike $Reason -or $result.Phase1LiveAbgenommen -ne $false -or
        $result.SHA256 -cne $sourceHash -or (Get-FileHash -LiteralPath $result.Bericht).Hash -cne $sourceHash -or
        (Get-FileHash -LiteralPath $Path).Hash -cne $sourceHash) {
        throw "$Case unexpected verdict or hash: $($result | ConvertTo-Json -Compress)"
    }
    if ($Version -ceq '1.0.0-offline.5' -and $Verdict -ceq $manual -and $result.Rueckbau -ceq 'complete') {
        throw "$Case wrongly advertised a complete cleanup"
    }
    "PASS $Case | $($result.Auswertung) | $($result.Grund)"
}

$positives = @(
    @('complete','Teilbericht gueltig; Intervallbeleg offen','handoff_unverified'),
    @('witnessed','Einzelzustellung dokumentiert','passive_observed'),
    @('conflict','Abbruch dokumentiert','interrupted_event / ITEM_SEARCH_RESULTS_ADDED'),
    @('stopped','Abbruch dokumentiert','stopped'),
    @('pending',$manual,$open),
    @('failed',$manual,$open)
)
foreach ($case in $positives) {
    Read-Case $case[0] (Join-Path $Fixtures "$($case[0]).tsv") $v5 $case[1] $case[2]
    $count++
}
Read-Case 'live-offline4' $OriginalLiveReport '1.0.0-offline.4' $manual $open
if ((Get-FileHash -LiteralPath $OriginalLiveReport).Hash -cne 'DB6E87422A7FDDE744BF68EB94345CEF0ECFB3B64DD39D6524F32A9A46CC4555') { throw 'Offline.4 live source changed' }
$count++

$pending = [IO.File]::ReadAllText((Resolve-Path -LiteralPath (Join-Path $Fixtures 'pending.tsv')).Path)
$failed = [IO.File]::ReadAllText((Resolve-Path -LiteralPath (Join-Path $Fixtures 'failed.tsv')).Path)
$complete = [IO.File]::ReadAllText((Resolve-Path -LiteralPath (Join-Path $Fixtures 'complete.tsv')).Path)
$variants = @(
    @('forged-pending', $pending.Replace('cleanup=pending','cleanup=complete'), '*entfernt*'),
    @('forged-failed', $failed.Replace('cleanup=failed','cleanup=complete'), '*entfernt*'),
    @('confirmation-pending', $complete.Replace('cleanupConfirmation=confirmed','cleanupConfirmation=pending'), 'Offline.5 Nachpruefung*'),
    @('confirmation-missing', $complete.Replace('cleanupConfirmation=confirmed','unusedField=unused'), 'Offline.5 Nachpruefung*'),
    @('timer-active', $complete.Replace('timer_cleanup=fired','timer_cleanup=active'), '*entfernt*'),
    @('missing-confirm-call', $complete.Replace('name=confirm_independent','name=unknown_independent'), 'Offline.5 Nachpruefungsbeleg*'),
    @('schedule-inlined', $complete.Replace('inline=false','inline=true'), 'Offline.5 Einmaltimer*'),
    @('no-after-rows', $complete.Replace('stage=after_dispatch','stage=in_dispatch'), 'Offline.5 Phasenfolge*'),
    @('undo-script-clear', [regex]::Replace($complete,'(?m)(^cleanup_api/[0-9]+\t[^\r\n]*\tstage=after_dispatch\tvalue=)nil(\tvalueType=)nil','$1<function>$2function'), 'Offline.5 Ereignishandler*'),
    @('typed-nil', [regex]::Replace($complete,'(?m)(\tstage=after_dispatch\tvalue=)false(\tvalueType=)boolean','$1nil$2nil'), 'Offline.5 Registrierung*'),
    @('remaining-event', [regex]::Replace($complete,'(?m)(\tstage=after_dispatch\tvalue=)false(\tvalueType=boolean)','$1true$2'), 'Offline.5 Registrierung*'),
    @('duplicated-event', [regex]::new('(?m)(\tevent=)AUCTION_HOUSE_CLOSED(\tname=IsEventRegistered[^\r\n]*\tstage=after_dispatch)').
        Replace($complete,'$1AUCTION_HOUSE_SHOW$2',1), 'Offline.5 Registrierung*')
)
foreach ($case in $variants) {
    $name,$mutation,$expected = $case
    if ([string]::Equals($mutation,$complete,[StringComparison]::Ordinal)) { throw "$name mutation did not change fixture" }
    $path = Join-Path $out "$name.tsv"
    [IO.File]::WriteAllText($path,$mutation)
    Read-Case $name $path $v5 $manual $expected
    $count++
}

$headerLine = ($complete -split '\r?\n',2)[0]
foreach ($probe in @(
    @('invisible-build',$headerLine.Replace('71346',('713'+[char]0xAD+'46'))),
    @('invisible-version',$headerLine.Replace('offline.5',('off'+[char]0x200B+'line.5'))),
    @('wrong-case',$headerLine.Replace('offline','OFFLINE')),
    @('extra-space',"$headerLine "),
    @('wrong-build',$headerLine.Replace('71346','71309')),
    @('wrong-interface',$headerLine.Replace('16001','16000'))
)) {
    $name,$header = $probe
    $path = Join-Path $out "$name.tsv"
    [IO.File]::WriteAllText($path,$header+$complete.Substring($headerLine.Length))
    $target = Join-Path $out $name
    try {
        $null = & $reader -Path $path -ReportVersion $v5 -OutputDirectory $target
        throw "$name accepted"
    } catch { if ($_.Exception.Message -notlike '*erwarteten Berichtskopf*') { throw } }
    if (Test-Path -LiteralPath $target) { throw "$name archived before rejection" }
    "PASS $name | rejected before archive"
    $count++
}
"PASS $count Offline.5 and live archive reader checks on PowerShell $($PSVersionTable.PSVersion)"
