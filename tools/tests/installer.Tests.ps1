param([string]$TempRoot = $env:TEMP)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $repo 'install_mods.ps1'), [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw ($errors -join "`n") }
# Only import functions; never run the installer's menu, downloads, game or exit statements.
foreach ($function in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)) {
    . ([scriptblock]::Create($function.Extent.Text))
}

function Assert-True($value, [string]$message) {
    if (-not $value) { throw $message }
    $script:passed++
}

$script:passed = 0
$script:IsInteractive = $false
$catalog = @([pscustomobject]@{ Dll = 'ScorePreview.dll' })
$root = Join-Path $TempRoot ('demonic-installer-test-' + [Guid]::NewGuid().ToString('N'))
# Include spaces to exercise game directory and process working-directory handling.
$script:game = Join-Path $root 'game with spaces'
$script:plugin = Join-Path $game 'BepInEx\plugins\ScorePreview.dll'
$script:log = Join-Path $game 'BepInEx\LogOutput.log'
$interop = Join-Path $game 'BepInEx\interop'
$required = @('MaJiang.dll', 'Il2Cppmscorlib.dll', 'Il2CppSystem.Core.dll', 'UnityEngine.CoreModule.dll',
              'UnityEngine.IMGUIModule.dll', 'UnityEngine.TextRenderingModule.dll', 'UnityEngine.UI.dll',
              'Unity.TextMeshPro.dll', 'SaintsField.Runtime.dll', 'assembly-hash.txt')

# All process operations are fakes: these tests cannot start or stop a real game.
function Get-Process {
    param($Name, $ErrorAction)
    if ($script:running) { return [pscustomobject]@{ Id = 42 } }
}

function Start-Process {
    param($FilePath, $WorkingDirectory, [switch]$PassThru, $WindowStyle, $ArgumentList)
    $script:started++
    Assert-True ($WorkingDirectory -eq $script:game) 'Game working directory was not set'
    Assert-True (($ArgumentList -join ' ') -eq '-batchmode -nographics -logFile BepInEx/interop-generation-player.log') 'Startup check relies on unsupported -quit or is not headless'
    Assert-True (-not (Test-Path $script:plugin)) 'Stale plugin was loaded during generation'
    Assert-True (@(Get-ChildItem (Split-Path $script:plugin) -Filter '*.disabled.*').Count -eq 1) 'Stale plugin backup is missing'
    if ($script:throwOnStart) { throw 'simulated start failure' }
    [IO.File]::WriteAllLines($script:log, [string[]]$script:lines)
    $script:proc = [pscustomobject]@{ Id = 123; ExitCode = $script:exitCode; HasExited = $script:finished }
    $script:proc | Add-Member -MemberType ScriptMethod -Name Refresh -Value {}
    $script:proc | Add-Member -MemberType ScriptMethod -Name WaitForExit -Value {
        param($timeout)
        [IO.File]::WriteAllLines($script:log, [string[]]$script:lines)
        return $script:finished
    }
    return $script:proc
}

function Get-Date {
    # Advance fake time without waiting five real minutes for the timeout test.
    $script:clock = $script:clock.AddSeconds(150)
    return $script:clock
}

function Start-Sleep { param($Milliseconds) }

function Stop-Process {
    param($Id, [switch]$Force, $ErrorAction)
    Assert-True ($Id -eq 123) 'Stopped a process not started by the check'
    $script:stopped++
    $script:proc.HasExited = $true
}

function Check-Startup([string[]]$output, [int]$code, [bool]$expected, [bool]$finish = $true, [bool]$throws = $false) {
    $script:lines = $output
    $script:exitCode = $code
    $script:finished = $finish
    $script:throwOnStart = $throws
    $script:started = 0
    $script:stopped = 0
    $script:clock = [DateTime]::new(2026, 1, 1)
    [IO.File]::WriteAllText($script:log, 'old log')
    $result = Invoke-AutoGenerateInterop $script:game
    Assert-True ($result -eq $expected) "Unexpected startup result: $($output -join ', ') / exit $code"
    Assert-True ($script:started -eq 1) 'Existing interop bypassed the startup check'
    Assert-True ((Get-Content -LiteralPath $script:plugin -Raw) -eq 'old plugin') 'Stale plugin was not restored unchanged'
    Assert-True (@(Get-ChildItem (Split-Path $script:plugin) -Filter '*.disabled.*').Count -eq 0) 'Disabled plugin was left behind'
    if (-not $finish) { Assert-True ($script:stopped -eq 1) 'Timed-out diagnostic process was not stopped exactly once' }
}

try {
    New-Item -ItemType Directory -Path $interop, (Split-Path $plugin), (Join-Path $game 'Custom\Dlcs'), (Join-Path $game 'Custom\Mods') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $game 'Demonic Mahjong.exe'), 'not a real executable')
    [IO.File]::WriteAllText($plugin, 'old plugin')
    [IO.File]::WriteAllText((Join-Path $game 'Custom\Dlcs\keep.txt'), 'DLC content')
    [IO.File]::WriteAllText((Join-Path $game 'Custom\Mods\keep.txt'), 'official mod content')
    Assert-True (-not (Test-InteropReady $game)) 'Empty interop directory accepted'
    foreach ($file in $required) { [IO.File]::WriteAllText((Join-Path $interop $file), 'data') }
    Assert-True (Test-InteropReady $game) 'Complete interop rejected'
    foreach ($file in $required) {
        [IO.File]::WriteAllText((Join-Path $interop $file), '')
        Assert-True (-not (Test-InteropReady $game)) "Empty $file accepted"
        Remove-Item -LiteralPath (Join-Path $interop $file)
        Assert-True (-not (Test-InteropReady $game)) "Missing $file accepted"
        [IO.File]::WriteAllText((Join-Path $interop $file), 'data')
    }

    Assert-True (-not (Test-InteropStartupLog @())) 'Empty log accepted'
    Assert-True (-not (Test-InteropStartupLog @('Chainloader initialized'))) 'Premature initialized marker accepted'
    Assert-True (Test-InteropStartupLog @('Chainloader startup complete')) 'Complete startup rejected'
    Check-Startup @('Chainloader startup complete') 0 $true
    Check-Startup @('Chainloader startup complete') 0 $true $false
    Check-Startup @('Chainloader initialized') 0 $false
    Check-Startup @('Failed to generate Il2Cpp interop assemblies', 'Chainloader startup complete') 0 $false
    Check-Startup @('Interop assemblies are possibly out of date', 'Chainloader startup complete') 0 $false
    Check-Startup @('[Fatal  : Preloader] startup failed', 'Chainloader startup complete') 0 $false
    Check-Startup @('Chainloader startup complete') -1073741819 $false
    Check-Startup @() 0 $false $false
    Check-Startup @() 0 $false $true $true

    $script:running = $true
    $script:started = 0
    Assert-True (-not (Invoke-AutoGenerateInterop $game)) 'Running game accepted'
    Assert-True ($script:started -eq 0) 'Started another instance while game was running'
    Assert-True ((Get-Content -LiteralPath $plugin -Raw) -eq 'old plugin') 'Running-game check moved the plugin'
    Assert-True ((Get-Content -LiteralPath (Join-Path $game 'Custom\Dlcs\keep.txt') -Raw) -eq 'DLC content') 'Custom DLC changed'
    Assert-True ((Get-Content -LiteralPath (Join-Path $game 'Custom\Mods\keep.txt') -Raw) -eq 'official mod content') 'Custom mods changed'
    # 官方修复后下架 DlcBugFix：安装/卸载时应删除其 dll 与 yml，保留探针（仅提示）与其他插件
    [IO.File]::WriteAllText((Join-Path $game 'BepInEx\plugins\DlcBugFix.dll'), 'stale fix')
    [IO.File]::WriteAllText((Join-Path $game 'BepInEx\plugins\DlcBugFix.yml'), 'debug: true')
    [IO.File]::WriteAllText((Join-Path $game 'BepInEx\plugins\DlcBugProbe.dll'), 'dev probe')
    Remove-ObsoleteMods $game
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $game 'BepInEx\plugins\DlcBugFix.dll'))) 'DlcBugFix.dll was not removed'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $game 'BepInEx\plugins\DlcBugFix.yml'))) 'DlcBugFix.yml was not removed'
    Assert-True (Test-Path -LiteralPath (Join-Path $game 'BepInEx\plugins\DlcBugProbe.dll')) 'Dev probe was deleted unexpectedly'
    Assert-True ((Get-Content -LiteralPath $plugin -Raw) -eq 'old plugin') 'Catalog plugins were touched by cleanup'
    $newConfig = Default-Cfg 'BanLingYongLimit'
    Assert-True ($newConfig -match '(?m)^enabled: true\r?$') 'Ban quota mod is not enabled by default'
    Assert-True ($newConfig -match '(?m)^count: 10\r?$') 'Ban quota mod default is not 10'
    $inventoryConfig = Default-Cfg 'InventoryStats'
    Assert-True ($inventoryConfig -match '(?m)^display: bag\r?$') 'InventoryStats is not bag-only by default'
    Assert-True ($inventoryConfig -match '(?m)^yoffset: 0\r?$') 'InventoryStats is not anchored to the bottom by default'
    Assert-True ($inventoryConfig -match '(?m)^fontsize: 24\r?$') 'InventoryStats default font size is not 24'
    $catalog = @(1..4 | ForEach-Object { [pscustomobject]@{ Id = $_; Project = "Mod$_" } })
    foreach ($inputText in @('1,2,3,4', '1 2 3 4', '1，2，3，4', '1、2、3、4', '1;2;3;4', '1；2；3；4')) {
        Assert-True ((@(Parse-Mods $inputText).Id -join ',') -eq '1,2,3,4') "Multi-mod separator rejected: $inputText"
    }
    Assert-True ((@(Parse-Mods @('1', '2', '3', '4')).Id -join ',') -eq '1,2,3,4') 'Array parameter rejected'
    Assert-True (@(Parse-Mods '1,1,2').Count -eq 2) 'Duplicate mod selection not deduplicated'
    Assert-True (@(Parse-Mods '0').Count -eq 0) 'Cancel selection rejected'
    foreach ($inputText in @('1,invalid,2', '5', '-1')) {
        $threw = $false
        try { Parse-Mods $inputText | Out-Null } catch { $threw = $true }
        Assert-True $threw "Invalid selection silently accepted: $inputText"
    }
    # Epic 安装探测：eglv2 installations.jsonl（只取 complete）、旧版 .item 清单与 LauncherInstalled.dat
    $epicLocal = Join-Path $root 'epic-local'
    $epicData = Join-Path $root 'epic-data'
    $epicJsonlDir = Join-Path $epicLocal 'com.epicgames.eglv2'
    $epicManifests = Join-Path $epicData 'Epic\EpicGamesLauncher\Data\Manifests'
    $epicLegacy = Join-Path $epicData 'Epic\UnrealEngineLauncher'
    New-Item -ItemType Directory -Path $epicJsonlDir, $epicManifests, $epicLegacy -Force | Out-Null
    $epicGame1 = Join-Path $root 'Epic Game One'
    $epicGame2 = Join-Path $root 'Epic Game Two'
    [IO.File]::WriteAllLines((Join-Path $epicJsonlDir 'installations.jsonl'), [string[]]@(
        (ConvertTo-Json @{ installationId = 'A'; complete = $false; dir = (Join-Path $root 'downloading') } -Compress),
        (ConvertTo-Json @{ installationId = 'A'; complete = $true; dir = $epicGame1 } -Compress),
        'not json'
    ))
    [IO.File]::WriteAllText((Join-Path $epicManifests 'game.item'), (ConvertTo-Json @{ InstallLocation = $epicGame2 } -Compress))
    [IO.File]::WriteAllText((Join-Path $epicManifests 'broken.item'), 'not json')
    [IO.File]::WriteAllText((Join-Path $epicLegacy 'LauncherInstalled.dat'), (ConvertTo-Json @{ InstallationList = @(@{ InstallLocation = $epicGame1 }) } -Compress))
    $epicDirs = @(Get-EpicInstallDirs -LocalAppData $epicLocal -ProgramData $epicData)
    Assert-True ($epicDirs -contains $epicGame1) 'Epic eglv2 installation not detected'
    Assert-True ($epicDirs -contains $epicGame2) 'Legacy Epic manifest not detected'
    Assert-True ($epicDirs.Count -eq 2) "Epic installations not deduplicated or incomplete accepted: $($epicDirs -join ', ')"
    Assert-True (-not (Get-EpicInstallDirs -LocalAppData (Join-Path $root 'none') -ProgramData (Join-Path $root 'none'))) 'Missing Epic data returned installations'
    New-Item -ItemType Directory -Path $epicGame1 -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $epicGame1 'Demonic Mahjong.exe'), 'fixture')
    [IO.File]::WriteAllText((Join-Path $epicGame1 'GameAssembly.dll'), 'fixture')
    Assert-True (Test-IsGameDir $epicGame1) 'Epic game directory rejected'
    Assert-True (-not (Test-IsGameDir $epicGame2)) 'Directory without game files accepted'
    # 目录优先级：-GameDir > 仓库根 .env > 自动探测
    $envRoot = Join-Path $root 'env-root'
    New-Item -ItemType Directory -Path $envRoot -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $envRoot '.env'), "DEMONIC_MAHJONG_DIR=`"$epicGame1`"`n")
    Assert-True ((Get-ConfiguredGameDir -Root $envRoot) -eq $epicGame1) '.env game dir not used'
    [IO.File]::WriteAllText((Join-Path $envRoot '.env'), "DEMONIC_MAHJONG_DIR=$(Join-Path $root 'missing')`n")
    Assert-True (-not (Get-ConfiguredGameDir -Root $envRoot)) 'Invalid .env game dir accepted'
    New-Item -ItemType Directory -Path $epicGame2 -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $epicGame2 'Demonic Mahjong.exe'), 'fixture')
    [IO.File]::WriteAllText((Join-Path $epicGame2 'GameAssembly.dll'), 'fixture')
    $savedRoot = $scriptRoot
    $savedGameDir = $GameDir
    try {
        $scriptRoot = $envRoot
        $GameDir = ''
        [IO.File]::WriteAllText((Join-Path $envRoot '.env'), "DEMONIC_MAHJONG_DIR=$epicGame1`n")
        Assert-True ((@(Resolve-GameDirs)[0]) -eq $epicGame1) '.env did not take priority over auto detection'
        $GameDir = $epicGame2
        Assert-True ((@(Resolve-GameDirs)[0]) -eq $epicGame2) '-GameDir did not take priority over .env'
    }
    finally {
        $scriptRoot = $savedRoot
        $GameDir = $savedGameDir
    }
    # csc 路径必须遵守 csproj 的 Compile Exclude（否则 Shared 与 Mod 的同名 GitVersion 冲突）
    $cscProj = Join-Path $root 'csc-proj'
    $cscShared = Join-Path $root 'csc-shared'
    New-Item -ItemType Directory -Path $cscProj, $cscShared -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $cscShared 'GitVersion.cs'), 'class GitVersion {}')
    [IO.File]::WriteAllText((Join-Path $cscShared 'Helper.cs'), 'class Helper {}')
    [IO.File]::WriteAllText((Join-Path $cscProj 'Mod.cs'), 'class Mod {}')
    [IO.File]::WriteAllText((Join-Path $cscProj 'Mod.csproj'), @"
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup><TargetFramework>net6.0</TargetFramework></PropertyGroup>
  <ItemGroup><Compile Include="..\csc-shared\*.cs" Exclude="..\csc-shared\GitVersion.cs" /></ItemGroup>
</Project>
"@)
    $csprojInfo = Get-CsprojInfo $cscProj 'C:\game'
    $sourceNames = @($csprojInfo.Sources | ForEach-Object { Split-Path -Leaf $_ })
    Assert-True (($sourceNames -contains 'Helper.cs') -and ($sourceNames -contains 'Mod.cs')) 'Compile Include was not expanded'
    Assert-True (-not ($sourceNames -contains 'GitVersion.cs')) 'Compile Exclude was ignored'
    Write-Host "Installer tests passed ($script:passed assertions)." -ForegroundColor Green
}
finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
