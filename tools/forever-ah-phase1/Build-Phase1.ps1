param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [string]$Commit = 'HEAD'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$folder = 'CraftDejaForeverAHPhase1'
$source = "tools/forever-ah-phase1/$folder"
$names = @("$folder.toc", 'Client.lua', 'Driver.lua')
$ref = '1d43d4d12024a8cf86a3e1a288eb6569fe95dd13'
$fixed = @('tools/ForeverAHAdapter.lua','tools/NativeAHQueue.lua','src/NativeAHProbe.lua')
Push-Location $root
try {
    $id = (git rev-parse --verify "$Commit^{commit}").Trim()
    if ($LASTEXITCODE) { throw 'Unknown candidate commit' }
    $blobs = [ordered]@{}
    foreach ($path in $fixed) {
        $base = (git rev-parse "$($ref):$path").Trim()
        $candidate = (git rev-parse "$($id):$path").Trim()
        if ($LASTEXITCODE -or $base -cne $candidate) { throw "Changed reference blob: $path" }
        $blobs[$path] = $base
    }
    $version = git show "$($id):$source/$folder.toc" | Select-String '^## Version: ([\w.-]+)$'
    if ($LASTEXITCODE -or @($version).Count -ne 1) { throw 'Invalid version in the diagnostic TOC' }
    $version = $version.Matches[0].Groups[1].Value
    $out = (New-Item -ItemType Directory -Force $OutputDirectory).FullName
    $zipPath = Join-Path $out "$folder-$version.zip"
    $temp = Join-Path $out ('phase1-input-'+[Guid]::NewGuid().ToString('N')+'.zip')
    if (Test-Path -LiteralPath $zipPath) { throw "Package path already exists: $zipPath" }
    $tracked = @($names | ForEach-Object { "$source/$_" })
    git archive --format=zip "--output=$temp" $id -- @tracked
    if ($LASTEXITCODE) { throw 'Could not archive package inputs' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $files = [ordered]@{}
    try {
        $inputZip = [IO.Compression.ZipFile]::OpenRead($temp)
        try {
            $zip = [IO.Compression.ZipFile]::Open($zipPath,[IO.Compression.ZipArchiveMode]::Create)
            try {
                foreach ($name in $names) {
                    $inputEntry = $inputZip.GetEntry("$source/$name")
                    if (-not $inputEntry) { throw "Missing input $name" }
                    $data = [IO.MemoryStream]::new()
                    try {
                        $stream = $inputEntry.Open()
                        try { $stream.CopyTo($data) } finally { $stream.Dispose() }
                        $bytes = $data.ToArray()
                    } finally { $data.Dispose() }
                    $entry = "$folder/$name"
                    $files[$entry] = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))
                    $output = $zip.CreateEntry($entry,[IO.Compression.CompressionLevel]::Optimal)
                    $output.LastWriteTime = [DateTimeOffset]::new(2020,1,1,0,0,0,[TimeSpan]::Zero)
                    $stream = $output.Open()
                    try { $stream.Write($bytes,0,$bytes.Length) } finally { $stream.Dispose() }
                }
            } finally { $zip.Dispose() }
        } finally { $inputZip.Dispose() }
    } finally { Remove-Item -LiteralPath $temp }
    $sha = (Get-FileHash -LiteralPath $zipPath).Hash
    $manifest = [ordered]@{
        package=(Split-Path -Leaf $zipPath);sha256=$sha;files=$files;commit=$id
        version=$version;phase=1;purpose='offline review of separate passive diagnostic'
        interface=16001;clientBuild=71346;referenceCommit=$ref;unchangedGitBlobs=$blobs
    }
    $utf8 = [Text.UTF8Encoding]::new($false)
    [IO.File]::WriteAllText((Join-Path $out 'PACKAGE.json'),($manifest | ConvertTo-Json -Depth 6)+[char]10,$utf8)
    [IO.File]::WriteAllText($zipPath+'.sha256',"$sha  $($manifest.package)"+[char]10,$utf8)
    $manifest | ConvertTo-Json -Depth 6
} finally { Pop-Location }
