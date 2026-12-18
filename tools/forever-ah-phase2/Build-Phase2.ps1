param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [string]$Commit = 'HEAD',
    [switch]$Activation,
    [switch]$Phase3,
    [switch]$Phase4,
    [switch]$Phase5
)
$ErrorActionPreference = 'Stop'
if ($Phase5) { $Phase4 = $true }
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
if (($Activation -and ($Phase3 -or $Phase4)) -or ($Phase3 -and $Phase4)) { throw 'Select only one native test package' }
$sourceName = 'CraftDejaForeverAHPhaseTwo'
$name = if ($Phase5) { 'CraftDejaForeverAHPhaseFive' } elseif ($Phase4) { 'CraftDejaForeverAHPhaseFour' } elseif ($Phase3) { 'CraftDejaForeverAHPhaseThree' } else { $sourceName }
$source = "tools/forever-ah-phase2/$sourceName"
$manual = $Activation -or $Phase3 -or $Phase4
$reviewVersion = '1.0.0-review.4'
$version = if ($Phase5) { '1.0.0-phase5.14H.1' } elseif ($Phase4) { '1.0.0-phase4.3' } elseif ($Phase3) { '1.0.0-phase3.2' } elseif ($Activation) { '1.0.0-activation.4' } else { $reviewVersion }
$reviewCommit = '34633ccb0ef9b106bebfef1701e385866c1a7119'
$reviewSHA256 = '32D1F4056FF6C17E3BBFE8CF2050E48F53382FBA737543EB3DB4B76FCFE96A07'
$activationBlobs = @{
    "$source/Client.lua" = '96de76a9a71fe1ee7fb494f24108e26bc5b79f75'
    "$source/Diagnostic.lua" = '4853ac95c543afdf2c59c3efc9e6fb5c2656cc34'
    'tools/NativeAHQueue.lua' = 'c2ea97187b5e3e445db41733047fbbb3f6945672'
    'tools/ForeverAHAdapter.lua' = 'f2a3aac94799369a67c672fd318496fa115dbaf4'
}
$phase3Blobs = @{
    "$source/Client.lua" = '45cfef679c005e340f52b6e4e59ef30566e1004e'
    "$source/Diagnostic.lua" = '3b3a3cb3be93cef61953b147f36048cf24f95847'
    'tools/NativeAHQueue.lua' = '4f3345a0a452fdc34229c27beda5a52132fba2be'
    'tools/ForeverAHAdapter.lua' = '4e617e1ea8bd768145580f038196292c86df9dfb'
}
$phase5Blobs = @{
    'tools/forever-ah-phase2/SkillSales.lua' = 'dbe7fdb04596ebb6bb495693541f9fe847b13372'
    'tools/forever-ah-phase2/SkillResale.lua' = 'e270c543ffe25a4116147c61fdeecc391f693c02'
    'src/Data/FactionAccess.lua' = '0b6cac3d9032069560e783ba6ebfd3ce8dca16e6'
    'src/Data/ForeverTrainers.lua' = 'c5dfed246493beb23f532eb3a5a2e761426afc85'
    'tools/forever-ah-phase2/SkillAccess.lua' = 'b4f3d08ae69f8345dbc75393541b03ee4216cdac'
    'src/Data/ForeverRecipeSources.lua' = '42678e8f07779185446234566bcc034fc10417ee'
    'src/Data/Names_en.lua' = '548aa411154c6723fb7ffaee181e3f079b1df4b2'
    'src/Data/TrainerLocations.lua' = '6727075508361cc8458668cf13f88db8d67552f5'
    'src/RoutePlanner.lua' = 'ff2e4420ec19315ed50f8e938fd3cc77a7959f8a'
    'Licenses/AllTheThings-MIT.txt' = '8c87dc3b43c3fa36652093b325fbbc0910cd57d8'
    'Licenses/ProfessionDB-MIT.txt' = '728b5b0047107a2cbd70176d70ac7840a23ecff1'
    'tools/forever-ah-phase2/SkillChance.lua' = '3dcb8e8f6eb5f1ab5f403acedd6efe0dbe262936'
    'tools/forever-ah-phase2/SkillPolicy.lua' = 'f079b8b8b95648f55eed11ec9b64ea12beff951c'
    'tools/forever-ah-phase2/SkillAttempts.lua' = '6922ab65065b5900966db0a08c7f2954dfd9e79c'
    'tools/forever-ah-phase2/SkillData.lua' = '3a8021eb2d3537e6fa6ac0df1bafb70e127af817'
    'tools/forever-ah-phase2/SkillPaths.lua' = '88989887aa492047f3d235b43ea6f0d2eaa93776'
    'tools/forever-ah-phase2/SkillPlan.lua' = '58d3b040daaf320d2886ee4bdc48c1f54e2a69a9'
    'tools/forever-ah-phase2/SkillView.lua' = '50644fc9218197243df7ea68f910b5218a4a5168'
    'tools/forever-ah-phase2/Trends.lua' = '7be0cf0f830e232b9d86d22a1646104574fbb7af'
    'tools/forever-ah-phase2/Guide.lua' = '5706b101a1380945773436623a1974ba59f676c2'
    'tools/forever-ah-phase2/CraftDejaForeverAHPhaseTwo/CraftDejaForeverAHPhaseTwo.toc' = '948b367c410fe89d5d2cf68841cf303c6b36bdf0'
    'tools/forever-ah-phase2/Watch.lua' = '2f970c8054c808efac21099fb7aaced1bc27c85a'
    'tools/forever-ah-phase2/WatchView.lua' = '8b3bcc3972dfc833bfab329b9ce667168d394abd'
    'tools/forever-ah-phase2/Market.lua' = 'c2bdedb9da3a457f550d05436d7da981d5524ac4'
    'tools/ForeverAHAdapter.lua' = '46d4fc1fb8b0b06d9b92f9059e137da05ecf6aee'
    'tools/forever-ah-phase2/ItemProbe.patch' = '44ce793604ef59d14ecee90c5d4d816f1bf30f6a'
    'tools/forever-ah-phase2/ItemAuctions.lua' = '9b9e4b5cd3a4c86548f9fcfbef50e2f017a86ecc'
    'src/NativeAHProbe.lua' = 'c81d9a257b90d51aa8b91ea6de491c71bf259c09'
    'src/Data/VendorReagents.lua' = 'c4332c8c592790cd6a8f6ad215838481dcddf045'
    'src/Data/Catalog.lua' = 'f1ddc6728364eb7583ae6f90ae43473ff095d7b0'
    'src/Data/Names_de.lua' = '9c6e5e9e4128ae1bc1036c876f71680ad5c123ce'
    'tools/NativeAHScanPlan.lua' = '20ed397919425ad420b8c6e0d042644d83a004ab'
    'tools/OfflineAHProfit.lua' = '078896652d30e932593c8684e13eb11033c24cae'
    'tools/NativeAHQueue.lua' = '560041a19a20edcadaef5a0c0ea1a32c9aa43303'
    'tools/forever-ah-phase2/NativeAHPriceStore.lua' = 'a5438c5c9689a1fcbdc287834178316efb260f05'
    'tools/forever-ah-phase2/ForeverOutputs.lua' = '14aa9aa23cca008897643ffe88bcda1ffc504935'
    'tools/forever-ah-phase2/Workshop.lua' = '182f72951fbaa8caa189ee8fbc6ba066733a9245'
    'tools/forever-ah-phase2/ProfitTest.lua' = 'e9ad83f3a0fd8b86bc26d41cc5fe29685a261351'
    'tools/forever-ah-phase2/CraftDejaForeverAHPhaseTwo/Client.lua' = 'ac1f8ba9a5ad0305f0ddfec3f1f768a50dc7f68e'
    'tools/forever-ah-phase2/CraftDejaForeverAHPhaseTwo/Diagnostic.lua' = '54b3b4cfbc358019948a55e4c02bf98228228798'
}
$phase4Blobs = @{
    'tools/forever-ah-phase2/Market.lua' = '9e10ca1bd337050587c1e95e933c900619d9a95f'
    "$source/Client.lua" = '4a143d1bf628024809b1ed4b7bcee00f2b497cb7'
    "$source/Diagnostic.lua" = '2e05f016aefb0545c4680f09cb1bd1214c8e4858'
    'tools/OfflineAHPriceBook.lua' = 'f4515d095fa111eaff3cc419545d27b3d05e8cb8'
    'tools/forever-ah-phase2/NativeAHPriceStore.lua' = 'f6f23d50ee1a24b03eb52f989b415ed07fb2dbee'
}
$ref = '1d43d4d12024a8cf86a3e1a288eb6569fe95dd13'
$inputs = @("$source/$sourceName.toc","$source/Client.lua","$source/Diagnostic.lua",
    'src/NativeAHProbe.lua','tools/NativeAHQueue.lua','tools/ForeverAHAdapter.lua')
if ($Phase4) { $inputs += @('tools/OfflineAHPriceBook.lua','tools/forever-ah-phase2/NativeAHPriceStore.lua','tools/forever-ah-phase2/Market.lua') }
if ($Phase5) {
    $inputs += @('src/Data/FactionAccess.lua','src/Data/ForeverTrainers.lua','tools/forever-ah-phase2/SkillAccess.lua','src/Data/ForeverRecipeSources.lua','src/Data/Names_en.lua','src/Data/TrainerLocations.lua','src/RoutePlanner.lua','Licenses/AllTheThings-MIT.txt','Licenses/ProfessionDB-MIT.txt','tools/forever-ah-phase2/SkillData.lua','tools/forever-ah-phase2/SkillPaths.lua','tools/forever-ah-phase2/SkillResale.lua','tools/forever-ah-phase2/SkillSales.lua','tools/forever-ah-phase2/SkillChance.lua','tools/forever-ah-phase2/SkillAttempts.lua','tools/forever-ah-phase2/SkillPolicy.lua','tools/forever-ah-phase2/SkillPlan.lua','tools/forever-ah-phase2/SkillView.lua','src/Data/VendorReagents.lua','src/Data/Names_de.lua','src/Data/Catalog.lua','tools/NativeAHScanPlan.lua','tools/OfflineAHProfit.lua','tools/forever-ah-phase2/ForeverOutputs.lua','tools/forever-ah-phase2/ProfitTest.lua','tools/forever-ah-phase2/Workshop.lua','tools/forever-ah-phase2/Trends.lua','tools/forever-ah-phase2/Guide.lua','tools/forever-ah-phase2/Watch.lua','tools/forever-ah-phase2/WatchView.lua','tools/forever-ah-phase2/ItemProbe.patch','tools/forever-ah-phase2/ItemAuctions.lua')
}
$utf8 = New-Object Text.UTF8Encoding($false)
Add-Type -AssemblyName System.IO.Compression.FileSystem
$sha256 = [Security.Cryptography.SHA256]::Create()
Push-Location $root
try {
    $id = (git rev-parse --verify "$Commit^{commit}").Trim()
    if ($LASTEXITCODE) { throw 'Unknown candidate commit' }
    $blobs = [ordered]@{}
    foreach ($path in $inputs) {
        $blobs[$path] = (git rev-parse "$($id):$path").Trim()
        if ($LASTEXITCODE) { throw "Missing input $path" }
        if ($Phase5 -and $phase5Blobs.ContainsKey($path)) { $expectedBlob = $phase5Blobs[$path] }
        elseif ($Phase4 -and $phase4Blobs.ContainsKey($path)) { $expectedBlob = $phase4Blobs[$path] }
        elseif (($Phase3 -or $Phase4) -and $phase3Blobs.ContainsKey($path)) { $expectedBlob = $phase3Blobs[$path] }
        elseif ($Activation -and $activationBlobs.ContainsKey($path)) { $expectedBlob = $activationBlobs[$path] }
        else {
            $expectedBlob = (git rev-parse "$($reviewCommit):$path").Trim()
            if ($LASTEXITCODE) { throw "Missing $reviewVersion input $path" }
        }
        if ($blobs[$path] -cne $expectedBlob) { throw "Input differs from this build's pinned source ($path)" }
    }
    $referenceProbe = if ($Phase5) { $phase5Blobs['src/NativeAHProbe.lua'] } else { (git rev-parse "$($ref):src/NativeAHProbe.lua").Trim() }
    if ($LASTEXITCODE -or $blobs['src/NativeAHProbe.lua'] -cne $referenceProbe) { throw 'Changed child probe' }
    $out = (New-Item -ItemType Directory -Force $OutputDirectory).FullName
    $path = Join-Path $out "$name-$version.zip"
    if (Test-Path -LiteralPath $path) { throw "Package already exists: $path" }
    $temp = Join-Path $out ('phase2-input-'+[Guid]::NewGuid().ToString('N')+'.zip')
    git archive --format=zip "--output=$temp" $id -- @inputs
    if ($LASTEXITCODE) { throw 'Could not archive package inputs' }
    try {
        $zip = [IO.Compression.ZipFile]::OpenRead($temp)
        try {
            function Read-Entry([string]$entryName) {
                $entry = $zip.GetEntry($entryName)
                if (-not $entry) { throw "Missing ZIP input $entryName" }
                $stream = $entry.Open()
                $buffer = New-Object IO.MemoryStream
                try { $stream.CopyTo($buffer); return ,($buffer.ToArray()) }
                finally { $stream.Dispose(); $buffer.Dispose() }
            }
            $files = [ordered]@{}
            $files["$name.toc"] = Read-Entry "$source/$sourceName.toc"
            $files['Probe.lua'] = Read-Entry 'src/NativeAHProbe.lua'
            if ($Phase5) {
                # Keep the pinned player probe untouched. Only a benchmark repeat can supply this gate.
                # Apply the opt-in item changes only to this package's copy of the exact pinned probe.
                $scratch = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString('N'))
                [void][IO.Directory]::CreateDirectory($scratch)
                try {
                    [IO.File]::WriteAllText("$scratch/Probe.lua",$utf8.GetString($files['Probe.lua']).Replace([string][char]13,''),$utf8)
                    [IO.File]::WriteAllText("$scratch/ItemProbe.patch",$utf8.GetString((Read-Entry 'tools/forever-ah-phase2/ItemProbe.patch')).Replace([string][char]13,''),$utf8)
                    git -C $scratch apply --no-index --unidiff-zero ItemProbe.patch
                    if ($LASTEXITCODE) { throw 'Item probe patch failed' }
                    $probe = [IO.File]::ReadAllText("$scratch/Probe.lua")
                } finally {
                    [IO.File]::Delete("$scratch/Probe.lua")
                    [IO.File]::Delete("$scratch/ItemProbe.patch")
                    [IO.Directory]::Delete($scratch)
                }
                $files['ItemAuctions.lua'] = Read-Entry 'tools/forever-ah-phase2/ItemAuctions.lua'
                $gate = 'for _,check in ipairs(cacheChecks) do'
                if (!$probe.Contains($gate)) { throw 'Missing cache gate' }
                # Preserve the actual count and full flag before cleanup. No change to either limit.
                $limitGate = 'if count>(run.active and ACTIVE_MAX or MAX_ROWS) then finish("limit");return end'
                if (!$probe.Contains($limitGate)) { throw 'Missing detail row limit' }
                $probe = $probe.Replace($limitGate, (@(
                    'if count>(run.active and ACTIVE_MAX or MAX_ROWS) then'
                    '            if commodity and owner.active then'
                    '                finish("limit","GetNumCommoditySearchResults",nil,'
                    '                    {check="detail_rows",maximum=ACTIVE_MAX,observed=count,clientFull=full})'
                    '            else finish("limit") end'
                    '            return'
                    '        end'
                ) -join [char]10))
                $files['Probe.lua'] = $utf8.GetBytes($probe.Replace($gate,"if env.repeatCache then return env.repeatCache() end$([char]10)        $gate"))
            }
            $queue = $utf8.GetString((Read-Entry 'tools/NativeAHQueue.lua'))
            $adapter = $utf8.GetString((Read-Entry 'tools/ForeverAHAdapter.lua'))
            $files['Core.lua'] = $utf8.GetBytes("local _, app = ...$([char]10)app.makeQueue = (function()$([char]10)$queue$([char]10)end)()$([char]10)app.makeAdapter = (function()$([char]10)$adapter$([char]10)end)()$([char]10)")
            $files['Diagnostic.lua'] = Read-Entry "$source/Diagnostic.lua"
            if ($Phase4) {
                $book = $utf8.GetString((Read-Entry 'tools/OfflineAHPriceBook.lua'))
                $files['Market.lua'] = Read-Entry 'tools/forever-ah-phase2/Market.lua'
                $storage = $utf8.GetString((Read-Entry 'tools/forever-ah-phase2/NativeAHPriceStore.lua'))
                $files['PriceStore.lua'] = $utf8.GetBytes("local _, app = ...$([char]10)app.phaseFourPriceBook = (function()$([char]10)$book$([char]10)end)()$([char]10)$storage")
            }
            if ($Phase5) {
                $catalog = $utf8.GetString((Read-Entry 'src/Data/Catalog.lua'))
                $names = $utf8.GetString((Read-Entry 'src/Data/Names_de.lua'))
                $english = $utf8.GetString((Read-Entry 'src/Data/Names_en.lua'))
                $sources = $utf8.GetString((Read-Entry 'src/Data/ForeverRecipeSources.lua')).Replace('local row=app.accessData[id]','local row=app.accessData[id] or {} app.accessData[id]=row')
                $trainer = $utf8.GetString((Read-Entry 'src/Data/TrainerLocations.lua'))
                # Embed only numeric identity and faction exclusions. Never embed old fees.
                $rankLine = ($utf8.GetString((Read-Entry 'src/Data/ForeverTrainers.lua')) -split "\n" | Where-Object { $_.StartsWith('app.routeRankSpells=') })
                if($rankLine -notmatch '^\w+\.routeRankSpells=[\d\[\]{},=]+\s*$'){throw 'Rank map'}
                $sides = [regex]::Matches($utf8.GetString((Read-Entry 'src/Data/FactionAccess.lua')), '\[(\d+)\]=\{\["access"\]="(Horde|Alliance)"')
                if ($sides.Count -ne 49){throw 'Faction map'}
                $sideLine = 'app.recipeFaction={'+(($sides | ForEach-Object {'['+$_.Groups[1].Value+']="'+$_.Groups[2].Value+'"'}) -join ',')+'}'
                $outputs = $utf8.GetString((Read-Entry 'tools/forever-ah-phase2/ForeverOutputs.lua'))
                foreach ($license in 'AllTheThings-MIT.txt','ProfessionDB-MIT.txt') {
                    $files[$license] = Read-Entry "Licenses/$license"
                }
                foreach ($module in 'SkillData.lua','SkillAccess.lua','SkillPaths.lua','SkillResale.lua','SkillSales.lua','SkillChance.lua','SkillAttempts.lua','SkillPolicy.lua','SkillPlan.lua','SkillView.lua') {
                    $files[$module] = Read-Entry "tools/forever-ah-phase2/$module"
                }
                # Bind the original route search to the test ledger only.
                $route = $utf8.GetString((Read-Entry 'src/RoutePlanner.lua'))
                $files['SkillSearch.lua'] = $utf8.GetBytes("local _, owner = ...$([char]10)owner.skillEngine={}$([char]10)(function(...)$([char]10)$route$([char]10)end)(nil,owner.skillEngine)")
                $files['VendorReagents.lua'] = Read-Entry 'src/Data/VendorReagents.lua'
                $scan = $utf8.GetString((Read-Entry 'tools/NativeAHScanPlan.lua'))
                $profit = $utf8.GetString((Read-Entry 'tools/OfflineAHProfit.lua'))
                $files['Economy.lua'] = $utf8.GetBytes(@"
local _, app = ...
$outputs
$catalog
$names
$english
$trainer
-- Rank spell IDs only, Efficient Games CC BY 4.0, adapted from
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/8606e683609839099cd160a81d145d4d1148c3db
-- https://creativecommons.org/licenses/by/4.0/
$rankLine
$sideLine
app.accessData={}
$sources
app.testCatalog = app.catalog
app.recipeNames = app.names[GetLocale and GetLocale() ~= "deDE" and "en" or "de"]
app.scanPlan = (function()
$scan
end)()
app.profit = (function()
$($profit.Replace('return profit','profit.skillCurve,profit.skillQuote=prefix,cheapest; return profit'))
end)()
"@)
                $files['Trends.lua'] = Read-Entry 'tools/forever-ah-phase2/Trends.lua'
                $files['Guide.lua'] = Read-Entry 'tools/forever-ah-phase2/Guide.lua'
                $files['Watch.lua'] = Read-Entry 'tools/forever-ah-phase2/Watch.lua'
                $files['WatchView.lua'] = Read-Entry 'tools/forever-ah-phase2/WatchView.lua'
                $files['Workshop.lua'] = Read-Entry 'tools/forever-ah-phase2/Workshop.lua'
                $files['ProfitTest.lua'] = Read-Entry 'tools/forever-ah-phase2/ProfitTest.lua'
            }
            $files['Client.lua'] = Read-Entry "$source/Client.lua"
        } finally { $zip.Dispose() }
    } finally { Remove-Item -LiteralPath $temp }
    $toc = $utf8.GetString($files["$name.toc"])
    $client = $utf8.GetString($files['Client.lua'])
    if (!$toc.Contains("## Version: $reviewVersion") -or $toc.Contains('SavedVariables')) { throw 'Unexpected TOC' }
    if (!$client.Contains('local approved = false') -or !$client.Contains(('local VERSION = "{0}"' -f $reviewVersion))) {
        throw 'Expected the locked review client for this build mode'
    }
    if ($manual) {
        # The pinned activation sources keep the AH in Buy mode. Enable the existing manual start.
        $client = $client.Replace(('local VERSION = "{0}"' -f $reviewVersion),('local VERSION = "{0}"' -f $version)).
            Replace('local approved = false','local approved = true').
            Replace('-- Deliberate artifact-wide lock. A separately approved activation build is required.',
                '-- Separate approval is required to install and run this manually started activation package.')
        $toc = $toc.Replace("## Version: $reviewVersion","## Version: $version").
            Replace('Locked review candidate for one native Copper Bar search','Manual Phase 2 activation for one native Copper Bar search')
        if ($Phase3 -or $Phase4) {
            if (!$client.Contains('local phase3 = false')) { throw 'Missing Phase 3 build gate' }
            $client = $client.Replace('local phase3 = false','local phase3 = true')
            $toc = $toc.Replace('## Title: CraftDeja Forever AH Phase 2','## Title: CraftDeja Forever AH Phase 3').
                Replace('Manual Phase 2 activation for one native Copper Bar search','Manual Phase 3 diagnostic for five profession materials')
        }
        if ($Phase4) {
            $client = $client.Replace('local phase4 = false','local phase4 = true')
            $toc = $toc.Replace('## Title: CraftDeja Forever AH Phase 3','## Title: CraftDeja Forever AH Phase 4').
                Replace('Manual Phase 3 diagnostic for five profession materials','Manual Phase 4 diagnostic and isolated price storage').
                Replace('Probe.lua',"## SavedVariables: CraftDejaForeverAHPhaseFourPrices$([char]10)$([char]10)Probe.lua").
                Replace('Client.lua',"Market.lua$([char]10)PriceStore.lua$([char]10)Client.lua")
        }
        if ($Phase5) {
            $client = $client.Replace('CraftDejaForeverAHPhaseFourPrices','CraftDejaForeverAHPhaseFivePrices').Replace('CDJFOREVERPHFOUR','CDJFOREVERPHFIVE').Replace('/cdj-ahphasefour','/cdj-ahphasefive').
                Replace('price <ItemKey> | market','price <ItemKey> | market | profit [Kupfer Prozent] | cache | replicate 15 | hybrid all | hybrid items all')
            $toc = $toc.Replace('CraftDejaForeverAHPhaseFourPrices','CraftDejaForeverAHPhaseFivePrices, CraftDejaForeverAHPhaseFiveTests, CraftDejaForeverAHObservations').Replace('Phase 4','Phase 5').Replace('five profession materials','full profession catalogue').
                Replace('Client.lua',"VendorReagents.lua$([char]10)Economy.lua$([char]10)ProfitTest.lua$([char]10)ItemAuctions.lua$([char]10)Trends.lua$([char]10)Watch.lua$([char]10)Guide.lua$([char]10)Workshop.lua$([char]10)WatchView.lua$([char]10)SkillSearch.lua$([char]10)SkillData.lua$([char]10)SkillAccess.lua$([char]10)SkillPaths.lua$([char]10)SkillResale.lua$([char]10)SkillSales.lua$([char]10)SkillChance.lua$([char]10)SkillAttempts.lua$([char]10)SkillPolicy.lua$([char]10)SkillPlan.lua$([char]10)SkillView.lua$([char]10)Client.lua")
        }
        $files['Client.lua'] = $utf8.GetBytes($client)
        $files["$name.toc"] = $utf8.GetBytes($toc)
    }
    $hashes = [ordered]@{}
    $package = [IO.Compression.ZipFile]::Open($path,[IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in $files.Keys) {
            $entryName = "$name/$file"
            $data = $files[$file]
            $hashes[$entryName] = [BitConverter]::ToString($sha256.ComputeHash($data)).Replace('-','')
            $entry = $package.CreateEntry($entryName,[IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = [DateTimeOffset]::new(2020,1,1,0,0,0,[TimeSpan]::Zero)
            $stream = $entry.Open()
            try { $stream.Write($data,0,$data.Length) } finally { $stream.Dispose() }
        }
    } finally { $package.Dispose() }
    $digest = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    $manifest = [ordered]@{package=(Split-Path -Leaf $path);sha256=$digest;files=$hashes;
        buildCommit=$id;version=$version;phase=2;activation='locked';clientBuild=71346;
        interface=16001;referenceCommit=$ref;inputGitBlobs=$blobs}
    if ($manual) {
        $manifest.activation = 'manual-once-per-ui-session'
        $manifest.reviewedBaseCommit = $reviewCommit
        $manifest.reviewedBaseZipSHA256 = $reviewSHA256
        if ($Phase3 -or $Phase4) {
            $manifest.phase = 3
            $manifest.targetItemIDs = @(2840,2770,2589,2835,2447)
            $manifest.maxSends = 5
            $manifest.liveBaseline = '1.0.0-phase3.2'
            if ($Phase4) {
                $manifest.phase = 4
                $manifest.priceStorage = 'diagnostic_only'
            }
        } else {
            $manifest.targetItemKey = '2840/10/0/0'
        }
        if ($Phase5) {
            $manifest.phase = 5
            $manifest.clientBuild = 71542
            $manifest['supportedBuilds'] = @(71346,71427,71542)
            $manifest['buildFeatures'] = [ordered]@{
                '71346' = @('market','transport')
                '71427' = @('market','transport','vendor','trainer','value','attempt')
                '71542' = @('market','vendor','trainer','value','attempt')
            }
            $manifest['targetStatus'] = 'offline_only_passive_candidate'
            $manifest['targetProject'] = 18
            $manifest['targetMaxSends'] = 0
            $manifest.activation = 'legacy_manual_only_target_passive'
            $manifest.targetItemIDs = "catalogue, personal and watch: shared budget of 29 native queries, diagnostic only"
            $manifest.benchmarkItemIDs = @(785,1251,2447,2455,2456,2581,2589,2592,2770,2771,2840,2841,2996,2997,3530,3531,3576,4305,4306,4338,4339,6450,6451,8544,8545,14047,14048,14529,14530)
            $manifest.replica = 'separate manual once, account cooldown >900s, diagnostic only'
            $manifest.maxSends = 29
            $manifest.normalScanMaxSends = 29
            $manifest.benchmarkLimitSeconds = 0
            $manifest.profilesSeconds = @(0.50)
            $manifest.liveBaseline = '1.0.0-phase5.14G'
        }
        $manifest.requiresExplicitLiveApproval = $true
    }
    [IO.File]::WriteAllText((Join-Path $out 'PACKAGE.json'),($manifest | ConvertTo-Json -Depth 6)+[char]10,$utf8)
    [IO.File]::WriteAllText($path+'.sha256',"$digest  $($manifest.package)"+[char]10,$utf8)
    $manifest | ConvertTo-Json -Depth 6
} finally { Pop-Location; $sha256.Dispose() }
