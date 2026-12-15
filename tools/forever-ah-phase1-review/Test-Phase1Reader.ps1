[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputDirectory) { throw 'Test output directory must be new.' }
$out = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$reader = Join-Path $PSScriptRoot 'Read-Phase1Report.ps1'
$starter = Join-Path $PSScriptRoot 'Phase1-Bericht-auswerten.cmd'
$old = Join-Path $root 'docs/evidence/phase1-offline3-independent'
$new = Join-Path $root 'docs/evidence/phase1-offline4-reader/originals'
$v3 = '1.0.0-offline.3'
$v4 = '1.0.0-offline.4'
$checks = [Collections.Generic.List[object]]::new()

function Assert-Equal($actual,$expected,[string]$label) {
    if ($actual -cne $expected) { throw "$label expected <$expected>, got <$actual>" }
}

function Read-Case([string]$Name,[string]$InputFile,[string]$Version,[string]$Judgment,[string]$Reason,[string]$Witness) {
    $target = Join-Path $out $Name
    $readerArgs = @{Path=$InputFile; OutputDirectory=$target}
    if ($Version) { $readerArgs.ReportVersion = $Version }
    $hashBefore = (Get-FileHash -LiteralPath $InputFile).Hash
    $result = & $reader @readerArgs
    $archived = Get-Content -LiteralPath (Join-Path (Split-Path -Parent $result.Bericht) 'Auswertung.json') -Raw | ConvertFrom-Json
    $versionInResult = if ($Version) { $Version } else { $v3 }
    Assert-Equal $result.Exportversion $versionInResult "$Name version"
    Assert-Equal $archived.Exportversion $versionInResult "$Name archived version"
    Assert-Equal $result.Auswertung $Judgment "$Name judgment"
    Assert-Equal $archived.Auswertung $Judgment "$Name archived judgment"
    if ($Reason) { Assert-Equal $result.Grund $Reason "$Name reason" }
    if ($Witness) { Assert-Equal $result.Einzelereignis $Witness "$Name witness" }
    Assert-Equal $result.Phase1LiveAbgenommen $false "$Name live verdict"
    Assert-Equal $result.SHA256 $hashBefore "$Name archived hash"
    Assert-Equal (Get-FileHash -LiteralPath $result.Bericht).Hash $hashBefore "$Name archive file hash"
    Assert-Equal (Get-FileHash -LiteralPath $InputFile).Hash $hashBefore "$Name source file hash"
    $checks.Add([pscustomobject]@{Case=$Name; Version=$result.Exportversion; Judgment=$result.Auswertung; Reason=$result.Grund; SHA256=$result.SHA256})
}

function Reject-Case([string]$Name,[string]$InputFile,[string]$Version,[string]$Expected) {
    $target = Join-Path $out $Name
    $hashBefore = (Get-FileHash -LiteralPath $InputFile).Hash
    try {
        $null = & $reader -Path $InputFile -ReportVersion $Version -OutputDirectory $target
        throw "$Name accepted an invalid header or mode"
    } catch {
        if ($_.Exception.Message -notlike $Expected) { throw }
    }
    Assert-Equal (Test-Path -LiteralPath $target) $false "$Name archive exists"
    Assert-Equal (Get-FileHash -LiteralPath $InputFile).Hash $hashBefore "$Name source file hash"
    $checks.Add([pscustomobject]@{Case=$Name; Version=$Version; Judgment='Rejected'; Reason=$Expected; SHA256=$hashBefore})
}

function Write-Mutation([string]$Name,[string]$Raw,[string]$Before,[string]$After) {
    if (-not $Raw.Contains($Before)) { throw "$Name missing mutation anchor" }
    $path = Join-Path $out "$Name.tsv"
    [IO.File]::WriteAllText($path,$Raw.Replace($Before,$After))
    return $path
}

$valid = 'Teilbericht gueltig; Intervallbeleg offen'
$manual = 'Manuelle Pruefung erforderlich'
Read-Case 'offline4-silent' (Join-Path $new 'silent.tsv') $v4 $valid 'handoff_unverified'
Read-Case 'offline4-positive' (Join-Path $new 'positive.tsv') $v4 'Einzelzustellung dokumentiert' 'passive_observed' 'AUCTION_HOUSE_NEW_RESULTS_RECEIVED, Trace 6, 2840/10/0/0 argc=1'
Read-Case 'offline4-conflict' (Join-Path $new 'single-after.tsv') $v4 'Abbruch dokumentiert' 'interrupted_event / ITEM_SEARCH_RESULTS_ADDED'
Read-Case 'offline3-silent-explicit' (Join-Path $old 'silent.tsv') $v3 $valid 'handoff_unverified'
Read-Case 'offline3-positive-default' (Join-Path $old 'positive.tsv') '' 'Einzelzustellung dokumentiert' 'passive_observed'

$headerError = '*entspricht nicht dem erwarteten Berichtskopf*'
Reject-Case 'offline4-as-offline3' (Join-Path $new 'silent.tsv') $v3 $headerError
Reject-Case 'offline3-as-offline4' (Join-Path $old 'silent.tsv') $v4 $headerError
Reject-Case 'unknown-mode' (Join-Path $new 'silent.tsv') '1.0.0-offline.6' '*1.0.0-offline.6*'

foreach ($version in $v3,$v4) {
    $source = if ($version -ceq $v3) { $old } else { $new }
    $suffix = $version.Split('.')[-1]
    $positive = [IO.File]::ReadAllText((Join-Path $source 'positive.tsv'))
    $conflict = [IO.File]::ReadAllText((Join-Path $source 'single-after.tsv'))
    $tab = [string][char]9
    $mutations = @(
        @('unknown-version', $version, '1.0.0-offline.5'),
        @('version-case', $version, $version.ToUpperInvariant()),
        @('foreign-build', '/ 71346 /', '/ 71309 /'),
        @('foreign-interface', '/ 16001', '/ 16000'),
        @('unknown-product', 'CraftDeja Forever AH Phase 1', 'CraftDeja Forever AH Phase 2'),
        @('extra-header-field', '/ 16001', ('/ 16001' + $tab + 'extra')),
        @('delimiter', ('Phase 1' + $tab + $version), "Phase 1 $version")
    )
    foreach ($mutation in $mutations) {
        $case = "offline$suffix-$($mutation[0])"
        $path = Write-Mutation $case $positive $mutation[1] $mutation[2]
        Reject-Case $case $path $version $headerError
    }
    $case = "offline$suffix-truncated"
    $path = Join-Path $out "$case.tsv"
    [IO.File]::WriteAllText($path,($positive -split '\r?\n')[0])
    Read-Case $case $path $version $manual 'Grunddaten fehlen'

    $case = "offline$suffix-broken-trace"
    $path = Write-Mutation $case $positive ($tab+'seq=1'+$tab) ($tab+'seq=999'+$tab)
    Read-Case $case $path $version $manual 'Tracefolge unvollstaendig'

    $case = "offline$suffix-conflict-contradiction"
    $path = Write-Mutation $case $conflict ($tab+'conflictLane=independent'+$tab) ($tab+'conflictLane=regular'+$tab)
    Read-Case $case $path $version $manual 'Konflikt und Rohspur widersprechen sich'
}

# Exercise the exact starter without touching Tim's clipboard. Only its local reader
# entry point is replaced by a harness that forwards to the real reader with a fixture.
$launcher = Join-Path $out 'launcher model with spaces'
New-Item -ItemType Directory -Path $launcher | Out-Null
Copy-Item -LiteralPath $starter -Destination $launcher
Copy-Item -LiteralPath $reader -Destination (Join-Path $launcher 'Actual-Phase1Report.ps1')
Copy-Item -LiteralPath (Join-Path $new 'silent.tsv') -Destination (Join-Path $launcher 'input.tsv')
[IO.File]::WriteAllText((Join-Path $launcher 'Read-Phase1Report.ps1'), @'
param([string]$ReportVersion,[string]$OutputDirectory)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5 -or $ReportVersion -cne '1.0.0-offline.5') { throw 'Starter did not select Windows PowerShell and Offline.4.' }
$r = & "$PSScriptRoot/Actual-Phase1Report.ps1" -ReportVersion 1.0.0-offline.4 -Path "$PSScriptRoot/input.tsv" -OutputDirectory $OutputDirectory
"STARTER OK | $($r.Exportversion) | $($r.Grund)"
'@)
Push-Location $launcher
try {
    $output = @(& $env:ComSpec /d /c ('Phase1-Bericht-auswerten.cmd "' + (Join-Path $launcher 'result with spaces') + '" --no-pause'))
    $code = $LASTEXITCODE
} finally { Pop-Location }
Assert-Equal $code 0 'Starter exit'
if ($output -cnotcontains 'STARTER OK | 1.0.0-offline.4 | handoff_unverified') { throw "Starter result missing: $output" }
$checks.Add([pscustomobject]@{Case='starter'; Version=$v4; Judgment='Teilbericht gueltig; Intervallbeleg offen'; Reason='handoff_unverified'; SHA256=(Get-FileHash (Join-Path $launcher 'input.tsv')).Hash})

[IO.File]::WriteAllText((Join-Path $out 'tests.json'), ($checks | ConvertTo-Json -Depth 3))
foreach ($case in $checks) { "PASS $($case.Case) | $($case.Version) | $($case.Judgment) | $($case.Reason)" }
"PASS $($checks.Count) reader checks on PowerShell $($PSVersionTable.PSVersion)"
