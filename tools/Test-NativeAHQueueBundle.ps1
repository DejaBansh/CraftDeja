param([Parameter(Mandatory)][string]$Manifest,[Parameter(Mandatory)][string]$ProjectPath,[switch]$ForeverAdapter)
$ErrorActionPreference='Stop'
$r=Split-Path -Parent $PSScriptRoot
$package=Get-Content -Raw -LiteralPath $Manifest | ConvertFrom-Json
$zip=Join-Path $r $package.package
if((Get-FileHash -LiteralPath $zip).Hash -cne $package.sha256){throw 'ZIP hash mismatch'}
if(Test-Path -LiteralPath $ProjectPath){throw 'Bundle test target must be new'}
New-Item -ItemType Directory -Force "$ProjectPath/src","$ProjectPath/tests","$ProjectPath/tools" | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive=[IO.Compression.ZipFile]::OpenRead($zip)
$bundle=Join-Path $ProjectPath 'src/CraftDeja.lua'
try {
    $payload=@($archive.Entries | Where-Object {$_.FullName.Replace('\','/') -ceq 'CraftDeja/CraftDeja.lua'})
    if($payload.Count -ne 1){throw 'Expected one compiled addon Lua'}
    [IO.Compression.ZipFileExtensions]::ExtractToFile($payload[0],$bundle)
} finally {$archive.Dispose()}
if((Get-FileHash -LiteralPath $bundle).Hash -cne $package.files.'CraftDeja/CraftDeja.lua'){throw 'Bundle hash mismatch'}
if((Get-Content -Raw -LiteralPath $bundle) -match 'offlineQueueFixture|metadataDeadline|unverified_transition|FOREVER_DETAIL_VIEW|offlineForeverFixture'){throw 'Offline coordinator included in player bundle'}
$utf8=[Text.UTF8Encoding]::new($false)
$loader=@('local _,app=...', 'local queue=(function()',
    (Get-Content -Raw -LiteralPath "$r/tools/NativeAHQueue.lua"),'end)()', 'local live=(function()',
    (Get-Content -Raw -LiteralPath "$r/tools/fixtures/NativeAHQueueLive.lua"),'end)()', 'local scenarios=(function()',
    (Get-Content -Raw -LiteralPath "$r/tools/fixtures/NativeAHQueueScenarios.lua"),'end)()',
    'app.offlineQueueFixture=function()return scenarios(app,queue,live)end')
$filters=@('Queue')
if($ForeverAdapter){
    $loader+=@('local adapter=(function()',(Get-Content -Raw -LiteralPath "$r/tools/ForeverAHAdapter.lua"),'end)()',
        'local trace=(function()',(Get-Content -Raw -LiteralPath "$r/tools/fixtures/ForeverAHTraces.lua"),'end)()',
        'local tests=(function()',(Get-Content -Raw -LiteralPath "$r/tools/fixtures/ForeverAHAdapterScenarios.lua"),'end)()',
        'app.offlineForeverFixture=function()',
        '    local _,base=app.offlineQueueFixture()',
        '    return tests(app,function(a,p)return adapter(a,queue,p)end,base,trace)',
        'end')
    Copy-Item -LiteralPath "$r/tools/fixtures/ForeverAdapter.test.wowlua" -Destination "$ProjectPath/tests"
    $filters+='ForeverAdapter'
}
[IO.File]::WriteAllLines((Join-Path $ProjectPath 'src/OfflineQueueLoader.lua'),$loader,$utf8)
Copy-Item -LiteralPath "$r/tools/fixtures/Queue.test.wowlua" -Destination "$ProjectPath/tests"
Copy-Item -LiteralPath "$r/tools/Test-CraftDeja.ps1" -Destination "$ProjectPath/tools"
Copy-Item -LiteralPath "$r/wowlua.lock" -Destination $ProjectPath
$config=Get-Content -Raw -LiteralPath "$r/wowlua.json" | ConvertFrom-Json
$config.build=[pscustomobject]@{'load-order'=@('src/CraftDeja.lua','src/OfflineQueueLoader.lua')}
[IO.File]::WriteAllText((Join-Path $ProjectPath 'wowlua.json'),($config | ConvertTo-Json -Depth 20),$utf8)
& "$r/tools/Test-CraftDeja.ps1" -ProjectPath $ProjectPath -Profile release -SkipBuild -Filter $filters
if($LASTEXITCODE){throw 'Full bundle tests failed'}
if((Get-FileHash -LiteralPath $bundle).Hash -cne $package.files.'CraftDeja/CraftDeja.lua'){throw 'Bundle changed during tests'}
