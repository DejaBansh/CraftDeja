param([Parameter(Mandatory)][string]$Fixtures,[Parameter(Mandatory)][string]$OutputDirectory)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5 -or $PSVersionTable.PSVersion.Minor -ne 1 -or
    [Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Use Windows PowerShell 5.1 with -STA.' }
$fixtures = (Resolve-Path -LiteralPath $Fixtures).Path
$out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
if (Test-Path -LiteralPath $out) { throw 'Output directory must be new.' }
New-Item -ItemType Directory -Path $out | Out-Null
Add-Type -Path (Join-Path $PSScriptRoot 'Phase1ClipboardBackup.cs') -ReferencedAssemblies 'System.Windows.Forms','System.Core'
$matrix = @(
    @('complete',0,'Teilbericht gueltig; Intervallbeleg offen'),
    @('pending',0,'Manuelle Pruefung erforderlich'),
    @('failed',0,'Manuelle Pruefung erforderlich'),
    @('wrong-header',1,'')
)
$results = [Collections.Generic.List[string]]::new()
Push-Location $PSScriptRoot
try {
    $backup = [Phase1ClipboardBackup]::new()
    try {
        foreach ($case in $matrix) {
            $name,$expectedExit,$expectedJudgment = $case
            $inputText = if ($name -eq 'wrong-header') {
                @('CraftDeja Forever AH Phase 1','1.0.0-offline.4','Forever 1.60.1 / 71346 / 16001') -join [char]9
            } else { [IO.File]::ReadAllText((Join-Path $fixtures "$name.tsv")) }
            $backup.SetFixture($inputText)
            $actualInput = Get-Clipboard -Raw
            if (-not [string]::Equals($inputText,$actualInput,[StringComparison]::Ordinal)) { throw "$name clipboard differs" }
            $target = Join-Path $out "absolute output $name"
            $oldPreference = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                $output = @(& $env:ComSpec /d /c ('Phase1-Bericht-auswerten.cmd "' + $target + '" --no-pause') 2>&1)
                $code = $LASTEXITCODE
            } finally { $ErrorActionPreference = $oldPreference }
            if ($code -ne $expectedExit) { throw "$name starter exit $code; expected $expectedExit. $output" }
            if ($code -eq 1) {
                if ((Test-Path -LiteralPath $target) -or "$output" -notlike '*erwarteten Berichtskopf*') { throw "$name header rejection or archive is incorrect" }
            } else {
                $files = @(Get-ChildItem -LiteralPath $target -Recurse -File)
                $jsonFile = @($files | Where-Object Name -CEQ 'Auswertung.json')
                $tsvFile = @($files | Where-Object Name -CEQ 'Bericht.tsv')
                if ($files.Count -ne 2 -or $jsonFile.Count -ne 1 -or $tsvFile.Count -ne 1) { throw "$name archive names differ" }
                $json = [IO.File]::ReadAllText($jsonFile[0].FullName) | ConvertFrom-Json
                $archivedText = [IO.File]::ReadAllText($tsvFile[0].FullName)
                if ($json.Auswertung -cne $expectedJudgment -or $json.Exportversion -cne '1.0.0-offline.5' -or
                    $json.Phase1LiveAbgenommen -ne $false -or
                    -not [string]::Equals($actualInput,$archivedText,[StringComparison]::Ordinal) -or
                    $json.SHA256 -cne (Get-FileHash -LiteralPath $tsvFile[0].FullName).Hash) {
                    throw "$name archive differs from the Windows clipboard"
                }
            }
            $results.Add("PASS $name | exit=$code | $expectedJudgment")
        }
    } finally { $backup.Dispose() }
} finally { Pop-Location }
$results.Add("PASS original clipboard formats and bytes restored and verified")
$results.Add("PASS real Windows clipboard via actual CMD starter and Windows PowerShell $($PSVersionTable.PSVersion)")
[IO.File]::WriteAllLines((Join-Path $out 'clipboard-tests.txt'),[string[]]$results)
$results
