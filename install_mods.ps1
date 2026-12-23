<#
 install_mods.ps1 — 一键安装/卸载本仓库的 mod

 用法：
   powershell -ExecutionPolicy Bypass -File install_mods.ps1            # 交互式
   powershell -ExecutionPolicy Bypass -File install_mods.ps1 -Mods 1,2  # 直接装 1+2
   powershell -ExecutionPolicy Bypass -File install_mods.ps1 -u         # 卸载（询问哪些）
    powershell -ExecutionPolicy Bypass -File install_mods.ps1 -u -RemoveBepInEx   # 卸载并删 BepInEx
    powershell -ExecutionPolicy Bypass -File install_mods.ps1 -CheckUpdate       # 检查发布版本
    powershell -ExecutionPolicy Bypass -File install_mods.ps1 -Update            # 更新已安装 Mod

 参数：
   -Mods <string[]>  mod 编号（支持 1,2 或数组），给则跳过交互菜单
   -u / -Uninstall   卸载模式：移除已装 mod 的 dll/配置文件
   -RemoveBepInEx    卸载时一并删除 BepInEx 框架与前置（winhttp/doorstop/dotnet）
    -SkipBepInEx      安装时跳过 BepInEx 依赖安装（仅装 mod 本体）
    -CheckUpdate     检查最新 Release、当前项目和已安装 Mod 的版本
    -Update          下载最新 Release，调用新版安装器更新已安装的旧版 Mod
   -GameDir <string> 手动指定游戏目录（优先级：本参数 > 仓库根 .env > 自动探测 Steam/Epic；
                      Steam 与 Epic 都装时逐个处理）
   -Compiler <auto|sdk|csc>  编译 mod 用的编译器。auto(默认)=有 .NET SDK 用 SDK，
                             没有则用 release 包自带的 tools\compiler（csc + net6.0 引用程序集）

 交互规则：先问用户选哪些 mod；若一个都不选 → 直接退出，连依赖也不安装。
 BepInEx：已装则读 BepInEx.Core.dll 的 ProductVersion 取 be 构建号；低于目标版本时询问
          是否覆盖升级（只覆盖框架文件，保留 config/plugins/interop）。
#>
[CmdletBinding()]
param(
    [string[]]$Mods = @(),
    [switch]$u,
    [switch]$Uninstall,
    [switch]$RemoveBepInEx,
    [switch]$SkipBepInEx,
    [switch]$CheckUpdate,
    [switch]$Update,
    [string]$GameDir = "",
    [ValidateSet('auto', 'sdk', 'csc')]
    [string]$Compiler = 'auto'
)

$ErrorActionPreference = "Stop"
$ProgressPreference = 'SilentlyContinue'

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

# 目标 BepInEx 版本（开发构建）：低于此构建号时询问是否升级
$script:BepInExTargetBuild = 791
$script:BepInExTargetLabel = "be.791"
$script:BepInExDownloadUrl = "https://builds.bepinex.dev/projects/bepinex_be/791/BepInEx-Unity.IL2CPP-win-x64-6.0.0-be.791%2Bb782da4.zip"
$script:BepInExZipName = "BepInEx-Unity.IL2CPP-win-x64-6.0.0-be.791+b782da4.zip"
# 升级 BepInExTargetBuild / 换 URL 时必须同步更新
$script:BepInExZipSha256 = "bb1c510909b69522733791f3a0817a487379a52da6468a492f1c9c19b3ec6f9a"

if ($u) { $Uninstall = $true }

# 交互判定：stdin 被重定向（CI / 管道）时绝不能 Read-Host；
# 带 -Mods 的批处理调用也不该在结束时停下来等回车（README 承诺的非交互用法）。
$script:IsInteractive = -not [Console]::IsInputRedirected
$script:UsedMenu = $false          # 只有走过 Ask-Mods 才在结束时 pause
$script:UpdateAction = ''

function Read-Input([string]$prompt) {
    # 非交互时返回空串，由调用方走默认/取消分支，绝不阻塞
    if (-not $script:IsInteractive) { return "" }
    # 嵌套启动 powershell.exe 时，直接从控制台 stdin 读整行，不依赖子宿主的 Read-Host 输入处理。
    if ($Host.Name -eq 'ConsoleHost') {
        Write-Host "$($prompt): " -NoNewline
        $line = [Console]::ReadLine()
        if ($null -eq $line) { throw "控制台输入已结束。可用 -Mods 1,2 明确指定编号，或直接运行 .\install_mods.ps1。" }
        return $line
    }
    return (Read-Host $prompt)
}

function Pause-Exit([int]$code = 0) {
    if ($script:IsInteractive -and $script:UsedMenu) {
        try { Read-Input "按回车退出" | Out-Null } catch { }
    }
    exit $code
}

# 仓库存档：id / 项目目录 / dll 名 / 说明
$catalog = @(
    [pscustomobject]@{ Id = 1; Project = "ScorePreview"; Dll = "ScorePreview.dll"; Cfg = "ScorePreview.yml"; Desc = "分数预览（计分/和牌两行 HUD）" },
    [pscustomobject]@{ Id = 2; Project = "AutoContinue"; Dll = "AutoContinue.dll"; Cfg = "AutoContinue.yml"; Desc = "自动跳过公告【继续】、对局【点击继续】，随机模式跳过轮播，预战面板快捷键" },
    [pscustomobject]@{ Id = 3; Project = "SLMenuTrigger"; Dll = "SLMenuTrigger.dll"; Cfg = "SLMenuTrigger.yml"; Desc = "低于 Boss 时自动暂停游戏让玩家手动 SL" },
    [pscustomobject]@{ Id = 4; Project = "LingPreview"; Dll = "LingPreview.dll"; Cfg = "LingPreview.yml"; Desc = "幻灵台附牌灵时提示变换效果（象/鼠/马灵逐牌对照）" },
    [pscustomobject]@{ Id = 5; Project = "BanLingYongLimit"; Dll = "BanLingYongLimit.dll"; Cfg = "BanLingYongLimit.yml"; Desc = "已解锁禁咒的四种稀有度封禁额度各额外增加 10" },
    [pscustomobject]@{ Id = 6; Project = "InventoryStats"; Dll = "InventoryStats.dll"; Cfg = "InventoryStats.yml"; Desc = "牌库念灵/牌灵、宝牌及诅咒遗物统计（默认仅背包显示）" }
)

Write-Host "== DemonicMahjong Mod 安装器 ==" -ForegroundColor Cyan

function Test-IsGameDir([string]$d) {
    if ($d -eq "") { return $false }
    $exe = Join-Path $d "Demonic Mahjong.exe"
    $ga = Join-Path $d "GameAssembly.dll"
    return (Test-Path $exe) -and (Test-Path $ga)
}

function Get-SteamLibraries {
    $list = New-Object System.Collections.ArrayList
    try {
        $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name SteamPath -ErrorAction SilentlyContinue
        if ($reg -and $reg.SteamPath) { [void]$list.Add($reg.SteamPath) }
    }
    catch {}
    foreach ($base in $list.ToArray()) {
        $vdf = Join-Path $base "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) {
            $m = Select-String -Path $vdf -Pattern '"path"\s+"([^"]+)"' -AllMatches
            foreach ($mm in $m) { foreach ($g in $mm.Matches) { [void]$list.Add(($g.Groups[1].Value -replace '\\\\', '\')) } }
        }
    }
    return $list | Select-Object -Unique
}

function Get-EpicInstallDirs {
    # 本机 Epic 启动器记录的安装目录。新版 eglv2 用 installations.jsonl（追加写入），
    # 旧版用 ProgramData 下每个游戏一份 .item 清单 + LauncherInstalled.dat。
    param(
        [string]$LocalAppData = $env:LOCALAPPDATA,
        [string]$ProgramData = $env:ProgramData
    )
    $list = New-Object System.Collections.ArrayList
    $jsonl = Join-Path $LocalAppData "com.epicgames.eglv2\installations.jsonl"
    if (Test-Path -LiteralPath $jsonl) {
        foreach ($line in (Get-Content -LiteralPath $jsonl -ErrorAction SilentlyContinue)) {
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            try {
                $entry = $line | ConvertFrom-Json
                # 同一安装会有多行（下载中 complete=false，完成后 true），只取完整安装
                if ($entry.complete -and $entry.dir) { [void]$list.Add([string]$entry.dir) }
            }
            catch {}
        }
    }
    $manifests = Join-Path $ProgramData "Epic\EpicGamesLauncher\Data\Manifests"
    if (Test-Path -LiteralPath $manifests) {
        foreach ($file in (Get-ChildItem -LiteralPath $manifests -Filter *.item -File -ErrorAction SilentlyContinue)) {
            try {
                $item = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json
                if ($item.InstallLocation) { [void]$list.Add([string]$item.InstallLocation) }
            }
            catch {}
        }
    }
    $installed = Join-Path $ProgramData "Epic\UnrealEngineLauncher\LauncherInstalled.dat"
    if (Test-Path -LiteralPath $installed) {
        try {
            $data = Get-Content -LiteralPath $installed -Raw | ConvertFrom-Json
            foreach ($entry in $data.InstallationList) {
                if ($entry.InstallLocation) { [void]$list.Add([string]$entry.InstallLocation) }
            }
        }
        catch {}
    }
    return $list | Select-Object -Unique
}

function Get-ConfiguredGameDir {
    # 仓库根 .env 里显式配置的游戏目录，优先于商店自动探测
    param([string]$Root = $scriptRoot)
    $envf = Join-Path $Root ".env"
    if (-not (Test-Path $envf)) { return $null }
    foreach ($line in Get-Content $envf) {
        if ($line -match '^\s*DEMONIC_MAHJONG_DIR\s*=\s*"?([^"\r\n]+)"?\s*$') {
            $dir = $matches[1].Trim()
            if (Test-IsGameDir $dir) { return $dir }
        }
    }
    return $null
}

function Find-GameDirs {
    # 自动探测全部有效安装（Steam + Epic），去重
    $list = New-Object System.Collections.ArrayList
    foreach ($lib in Get-SteamLibraries) {
        $cand = Join-Path $lib "steamapps\common\DemonicMahjong"
        if (Test-IsGameDir $cand) { [void]$list.Add($cand) }
    }
    foreach ($cand in Get-EpicInstallDirs) {
        if (Test-IsGameDir $cand) { [void]$list.Add($cand) }
    }
    return @($list | Select-Object -Unique)
}

function Resolve-GameDirs {
    # 返回要操作的全部游戏目录：-GameDir > .env > 自动探测（可能有 Steam 与 Epic 两份）
    param([switch]$NoPrompt)
    if ($GameDir -ne "") {
        if (-not (Test-IsGameDir $GameDir)) { throw "目录不是游戏目录: $GameDir" }
        return @($GameDir)
    }
    $configured = Get-ConfiguredGameDir
    if ($configured) {
        Write-Host "使用 .env 配置的游戏目录: $configured" -ForegroundColor Green
        return @($configured)
    }
    $auto = @(Find-GameDirs)
    if ($auto.Count -gt 0) {
        if ($auto.Count -eq 1) { Write-Host "自动识别游戏目录: $($auto[0])" -ForegroundColor Green }
        else {
            Write-Host "检测到 $($auto.Count) 个游戏安装，将依次处理:" -ForegroundColor Green
            foreach ($dir in $auto) { Write-Host "  - $dir" }
        }
        return $auto
    }
    if ($NoPrompt) { return @() }
    $manual = Read-Input "未找到 Steam/Epic 安装，请输入游戏目录（或回车取消）"
    if ([string]::IsNullOrWhiteSpace($manual)) { return @() }
    if (-not (Test-IsGameDir $manual)) { throw "目录不是游戏目录: $manual" }
    return @($manual)
}

function Ask-Mods([switch]$AllowUpdate) {
    Write-Host ""
    Write-Host "选择要操作的 mod（可多选）:"
    foreach ($m in $catalog) {
        Write-Host ("  [{0}] {1}  ——  {2}" -f $m.Id, $m.Project, $m.Desc)
    }
    if ($AllowUpdate) {
        Write-Host "  [C] 检查更新"
        Write-Host "  [U] 更新已安装 Mod"
    }
    Write-Host "  [0] 取消"
    if (-not $script:IsInteractive) { return @() }
    $script:UsedMenu = $true
    while ($true) {
        $raw = Read-Input "输入编号（逗号/空格分隔，如 1,2；0 或空回车取消）"
        if ($AllowUpdate -and $raw.Trim() -match '^[cu]$') {
            $script:UpdateAction = $raw.Trim().ToUpperInvariant()
            return @()
        }
        try { return @(Parse-Mods $raw) }
        catch {
            Write-Host "输入无效：$($_.Exception.Message) 请重新输入，或输入 0 取消。" -ForegroundColor Yellow
        }
    }
}
function Parse-Mods([string[]]$s) {
    $sel = @()
    foreach ($tok in (($s -join ' ') -split "[,\s，、;；]+")) {
        if ([string]::IsNullOrWhiteSpace($tok)) { continue }
        $n = 0
        if (-not [int]::TryParse($tok, [ref]$n)) { throw "不是有效编号: $tok" }
        if ($n -eq 0) { return @() }
        $mod = $catalog | Where-Object { $_.Id -eq $n } | Select-Object -First 1
        if (-not $mod) { throw "未知 mod 编号: $tok" }
        if ($sel.Id -notcontains $n) { $sel += $mod }
    }
    return $sel
}

# ============ 更新器 ============
function ConvertTo-ModVersion([string]$text) {
    $version = $null
    $number = ($text.Trim() -replace '^v', '') -split '\+', 2 | Select-Object -First 1
    if (-not [version]::TryParse($number, [ref]$version) -or $version.Build -lt 0) {
        throw "无法识别版本号: $text"
    }
    return [version]::new($version.Major, $version.Minor, $version.Build, [Math]::Max(0, $version.Revision))
}

function Get-ProjectVersion([string]$root) {
    $text = [IO.File]::ReadAllText((Join-Path $root 'Shared\GitVersion.cs'))
    if ($text -notmatch 'Version\s*=\s*"([^"]+)"') { throw "项目缺少有效 GitVersion: $root" }
    return ConvertTo-ModVersion $matches[1]
}

function Get-ModFileVersion([string]$file) {
    try { return ConvertTo-ModVersion ([Diagnostics.FileVersionInfo]::GetVersionInfo($file).FileVersion) }
    catch { return $null }
}

function Get-InstalledMods([string]$game) {
    foreach ($mod in $catalog) {
        $file = Join-Path $game "BepInEx\plugins\$($mod.Dll)"
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            [pscustomobject]@{ Id = $mod.Id; Project = $mod.Project; Dll = $mod.Dll; Cfg = $mod.Cfg; Version = (Get-ModFileVersion $file) }
        }
    }
}

function Get-LatestModRelease {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $response = Invoke-WebRequest -Uri 'https://api.github.com/repos/wufeng5702/demonicmahjong-mod/releases/latest' `
            -TimeoutSec 15 -UserAgent 'demonic-mahjong-mod-installer' -UseBasicParsing
        $release = $response.Content | ConvertFrom-Json
        if ($release.draft -or $release.prerelease -or $release.tag_name -notmatch '^v?\d+\.\d+\.\d+$') {
            throw 'Release 不包含有效的稳定版本号'
        }
        return [pscustomobject]@{ Tag = $release.tag_name; Version = (ConvertTo-ModVersion $release.tag_name) }
    }
    catch {
        Write-Host "[更新] GitHub API 不可用，改从发布包读取版本：$($_.Exception.Message)" -ForegroundColor Yellow
        return $null
    }
}

function Get-ModReleasePackage([string]$work, $release) {
    $route = if ($release) { "releases/download/$($release.Tag)" } else { 'releases/latest/download' }
    $asset = "https://github.com/wufeng5702/demonicmahjong-mod/$route/DemonicMahjongMod.zip"
    $sources = @('', 'https://gh.monlor.com/', 'https://git.yylx.win/', 'https://github.geekery.cn/')
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    for ($i = 0; $i -lt $sources.Count; $i++) {
        $attempt = Join-Path $work "source-$i"
        $zip = Join-Path $attempt 'DemonicMahjongMod.zip'
        $sum = "$zip.sha256"
        $content = Join-Path $attempt 'content'
        $label = if ($sources[$i]) { $sources[$i] } else { 'GitHub' }
        Write-Host "[更新] 下载源: $label" -ForegroundColor Cyan
        try {
            New-Item -ItemType Directory -Path $attempt -Force | Out-Null
            Invoke-WebRequest -Uri ($sources[$i] + $asset + '.sha256') -OutFile $sum -TimeoutSec 20 `
                -UserAgent 'demonic-mahjong-mod-installer' -UseBasicParsing
            $checksum = [IO.File]::ReadAllText($sum).Trim()
            if ($checksum -notmatch '\A([0-9a-fA-F]{64})[ \t]+\*?DemonicMahjongMod\.zip\z') { throw 'SHA256 文件格式无效' }
            $expected = $matches[1]
            Invoke-WebRequest -Uri ($sources[$i] + $asset) -OutFile $zip -TimeoutSec 180 `
                -UserAgent 'demonic-mahjong-mod-installer' -UseBasicParsing
            if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected) { throw '发布包 SHA256 不匹配' }

            # 在解压前校验全部路径，避免损坏或异常压缩包向临时目录之外写入。
            $archive = [IO.Compression.ZipFile]::OpenRead($zip)
            try {
                $prefix = [IO.Path]::GetFullPath($content) + [IO.Path]::DirectorySeparatorChar
                foreach ($entry in $archive.Entries) {
                    $name = $entry.FullName.Replace('/', '\')
                    $dest = [IO.Path]::GetFullPath((Join-Path $content $name))
                    if ($name.Contains(':') -or [IO.Path]::IsPathRooted($name) -or
                        -not $dest.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw '发布包包含越界路径' }
                }
            }
            finally { $archive.Dispose() }
            Expand-Archive -LiteralPath $zip -DestinationPath $content
            foreach ($file in @('install_mods.ps1', 'Shared\GitVersion.cs', 'Compatibility\Compatibility.csproj',
                                'tools\compiler\csc.exe', 'tools\compiler\ref\net6.0\System.Runtime.dll')) {
                if (-not (Test-Path -LiteralPath (Join-Path $content $file) -PathType Leaf)) { throw "发布包缺少 $file" }
            }
            $version = Get-ProjectVersion $content
            if ($release -and $version -ne $release.Version) { throw '发布包版本与 Release 标签不一致' }
            return [pscustomobject]@{ Directory = $content; Version = $version }
        }
        catch {
            Write-Host "[更新] $label 失败，尝试下一下载源：$($_.Exception.Message)" -ForegroundColor Yellow
            if (Test-Path -LiteralPath $attempt) { Remove-Item -LiteralPath $attempt -Recurse -Force }
        }
    }
    throw '所有下载源均失败，未执行更新。请检查网络后重试。'
}

function Invoke-ReleaseInstaller([string]$root, [string]$game, [object[]]$targets) {
    $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $root 'install_mods.ps1'),
                   '-Mods', ($targets.Id -join ','), '-GameDir', $game, '-Compiler', $Compiler)
    if ($SkipBepInEx) { $arguments += '-SkipBepInEx' }
    # 子进程只接收安装参数，不传 -Update，避免新版安装器再次下载自身。
    $result = Invoke-Tool (Get-Command powershell.exe).Source $arguments
    foreach ($line in $result.Lines) { Write-Host $line }
    if ($result.Code -ne 0) { throw "新版安装器失败（exit $($result.Code)），请根据上方日志重试。" }
}

function Invoke-ModUpdate([switch]$CheckOnly) {
    $games = @(Resolve-GameDirs -NoPrompt:$CheckOnly)
    if (-not $CheckOnly -and $games.Count -eq 0) { throw '未确定游戏目录，无法更新。' }
    if ($CheckOnly -and $games.Count -eq 0) { Invoke-ModUpdateForGame $null -CheckOnly; return }
    foreach ($game in $games) { Invoke-ModUpdateForGame $game -CheckOnly:$CheckOnly }
}

function Invoke-ModUpdateForGame([string]$game, [switch]$CheckOnly) {
    $projectVersion = Get-ProjectVersion $scriptRoot
    $installed = @(if ($game) { Get-InstalledMods $game })
    if (-not $CheckOnly) {
        if (-not $installed.Count) { Write-Host '[更新] 未发现已安装的本仓库 Mod。'; return }
        if (Get-Process -Name 'Demonic Mahjong' -ErrorAction SilentlyContinue) { throw '游戏正在运行，请关闭游戏后更新。' }
    }
    $work = Join-Path $env:TEMP ('demonic_mod_update_' + [Guid]::NewGuid().ToString('N'))
    try {
        $release = Get-LatestModRelease
        $package = $null
        if ($release) { $latest = $release.Version }
        else { $package = Get-ModReleasePackage $work $null; $latest = $package.Version }
        Write-Host "[更新] 当前项目: $projectVersion；最新 Release: $latest" -ForegroundColor Cyan
        foreach ($mod in $installed) {
            $label = if ($mod.Version) { "$($mod.Version)" } else { '未知' }
            Write-Host "  $($mod.Project): $label"
        }
        if ($latest -lt $projectVersion) { Write-Host '[更新] 发布版本早于当前项目，跳过以避免降级。'; return }
        $targets = @($installed | Where-Object { $null -eq $_.Version -or $_.Version -lt $latest })
        if ($CheckOnly) {
            if ($latest -gt $projectVersion) { Write-Host '[更新] 项目有新发布版本，可下载 Release 获取新版项目。' }
            if ($targets.Count) { Write-Host ('[更新] 可更新: ' + ($targets.Project -join ', ') + '；运行 -Update 执行。') }
            else { Write-Host '[更新] 没有需要更新的已安装 Mod。' }
            return
        }
        if (-not $targets.Count) { Write-Host '[更新] 已安装 Mod 已是最新或更高版本。'; return }
        if (-not $package) { $package = Get-ModReleasePackage $work $release }
        foreach ($mod in $targets) {
            if (-not (Test-Path -LiteralPath (Join-Path $package.Directory "$($mod.Project)\$($mod.Project).csproj"))) {
                throw "新版项目缺少 $($mod.Project)，停止更新。"
            }
        }
        if (Get-Process -Name 'Demonic Mahjong' -ErrorAction SilentlyContinue) { throw '下载期间游戏已启动，请关闭游戏后重试。' }
        Write-Host ('[更新] 更新已安装 Mod: ' + ($targets.Project -join ', ')) -ForegroundColor Cyan
        Invoke-ReleaseInstaller $package.Directory $game $targets
        Write-Host '[更新] 已安装 Mod 更新完成，已有 YAML 配置由安装器保留。' -ForegroundColor Green
    }
    finally {
        if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
    }
}

# 隐藏 BepInEx 控制台
function Disable-Console([string]$game) {
    Write-Host "  隐藏 BepInEx 控制台" -ForegroundColor Yellow
    $cfg = Join-Path $game "BepInEx\config\BepInEx.cfg"
    if (-not (Test-Path $cfg)) {
        Write-Host "  ⚠ 未找到 BepInEx.cfg，无法隐藏控制台" -ForegroundColor Yellow
        return
    }

    try {
        # 移除只读属性（如果有）
        if ((Get-Item $cfg).IsReadOnly) {
            Set-ItemProperty -Path $cfg -Name IsReadOnly -Value $false
        }

        $lines = Get-Content -Path $cfg -Encoding UTF8
        $inConsoleSection = $false
        $modified = $false
        $newLines = @()

        foreach ($line in $lines) {
            # 检查是否进入 [Logging.Console] 节
            if ($line -match '^\s*\[Logging\.Console\]\s*$') {
                $inConsoleSection = $true
            }
            elseif ($line -match '^\s*\[.*\]\s*$') {
                # 遇到其他节，退出当前节
                $inConsoleSection = $false
            }

            if ($inConsoleSection -and $line -match '^\s*Enabled\s*=\s*true\s*$') {
                # 只修改本节的 Enabled
                $newLines += $line -replace 'true', 'false'
                $modified = $true
            }
            else {
                $newLines += $line
            }
        }

        if ($modified) {
            [System.IO.File]::WriteAllLines($cfg, $newLines, (New-Object System.Text.UTF8Encoding $true))
            Write-Host "  ✅ 已修改 BepInEx.cfg，控制台将在下次启动时隐藏。" -ForegroundColor Green
            return
        }

        # 如果未修改，检查是否已经为 false 或不存在该行
        $currentContent = Get-Content -Path $cfg -Raw -Encoding UTF8
        if ($currentContent -match '\[Logging\.Console\][^\[]*Enabled\s*=\s*false') {
            Write-Host "  ℹ️ BepInEx.cfg 中控制台设置已为 false，无需修改。" -ForegroundColor DarkGray
        }
        else {
            # 没有找到 [Logging.Console] 节或没有 Enabled，则添加
            $newContent = $currentContent.TrimEnd() + "`r`n`r`n[Logging.Console]`r`nEnabled = false`r`n"
            [System.IO.File]::WriteAllText($cfg, $newContent, (New-Object System.Text.UTF8Encoding $true))
            Write-Host "  ✅ 已添加 [Logging.Console] 节并设为 false。" -ForegroundColor Green
        }
    }
    catch {
        Write-Host "  ❌ 修改 BepInEx.cfg 失败：$($_.Exception.Message)" -ForegroundColor Red
    }
}

# 探测已装 BepInEx 版本；未安装返回 $null。
# ProductVersion 形如 6.0.0-be.785+6abdba4… → 取 be. 构建号；读不到时回退 LogOutput.log 首行。
function Get-BepInExVersion([string]$game) {
    $core = Join-Path $game "BepInEx\core\BepInEx.Core.dll"
    if (-not (Test-Path $core)) { return $null }

    $text = ""
    try { $text = [string](Get-Item $core).VersionInfo.ProductVersion } catch {}

    if ([string]::IsNullOrWhiteSpace($text)) {
        $log = Join-Path $game "BepInEx\LogOutput.log"
        if (Test-Path $log) {
            foreach ($line in (Get-Content -Path $log -TotalCount 5 -ErrorAction SilentlyContinue)) {
                if ($line -match 'BepInEx\s+(\S+)') { $text = $matches[1]; break }
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($text)) {
        return [pscustomobject]@{ Text = "未知版本"; Build = $null }
    }

    $build = $null
    if ($text -match 'be\.(\d+)') { $build = [int]$matches[1] }
    return [pscustomobject]@{ Text = (($text -split '\+')[0]); Build = $build }
}

# 合并复制：目标目录已存在时 Copy-Item 会把源目录整个套进去（game\BepInEx\BepInEx），
# 所以逐层复制“内容”，只覆盖同名文件，不新增嵌套层。
# 源必须先确认存在：否则会走进“源是文件”分支，先把目标目录删掉再 Copy 失败 → 丢用户数据。
function Copy-TreeMerge([string]$src, [string]$dst) {
    if (-not (Test-Path -LiteralPath $src)) { throw "复制源不存在，拒绝改动目标: $src" }
    if (Test-Path -LiteralPath $src -PathType Container) {
        if (-not (Test-Path -LiteralPath $dst)) { New-Item -ItemType Directory -Path $dst -Force | Out-Null }
        foreach ($item in Get-ChildItem -LiteralPath $src -Force) {
            Copy-TreeMerge $item.FullName (Join-Path $dst $item.Name)
        }
    }
    else {
        $parent = Split-Path -Parent $dst
        if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
        # 目标是同名旧目录（历史套娃残留）时先清掉，否则 Copy-Item 会塞进去
        if (Test-Path -LiteralPath $dst -PathType Container) { Remove-Item -LiteralPath $dst -Recurse -Force }
        Copy-Item -LiteralPath $src -Destination $dst -Force
    }
}

function Install-BepInEx([string]$game) {
    $upgrade = $false
    $ver = Get-BepInExVersion $game

    if ($ver) {
        $label = if ($null -ne $ver.Build) { "be.$($ver.Build)" } else { $ver.Text }
        if ($null -ne $ver.Build -and $ver.Build -ge $script:BepInExTargetBuild) {
            Write-Host "[依赖] BepInEx $($ver.Text)（>= $script:BepInExTargetLabel），跳过安装。" -ForegroundColor DarkGray
            return $true
        }
        if ($null -eq $ver.Build) {
            Write-Host "[依赖] 已装 BepInEx $($ver.Text)，未识别出 be 构建号。" -ForegroundColor Yellow
        }
        else {
            Write-Host "[依赖] 已装 BepInEx $label，低于目标 $script:BepInExTargetLabel。" -ForegroundColor Yellow
        }
        $ans = Read-Input "是否下载并覆盖升级到 $script:BepInExTargetLabel？（仅覆盖框架文件，保留 config/plugins/interop）[y/N]"
        # 正向匹配 y：Read-Host 无输入时返回 AutomationNull，-notmatch 会误判成假（默认必须是“不升级”）
        if ([string]$ans -match '^[yY]') {
            $upgrade = $true
            Write-Host "[依赖] 升级 BepInEx $label -> $script:BepInExTargetLabel ..." -ForegroundColor Yellow
        }
        else {
            Write-Host "[依赖] 保留现有 BepInEx $label，继续安装 mod。" -ForegroundColor DarkGray
            return $true
        }
    }
    else {
        Write-Host "[依赖] 未找到 BepInEx，从 BepInEx 开发构建页面下载指定版本..." -ForegroundColor Yellow
    }

    if (Get-Process -Name "Demonic Mahjong" -ErrorAction SilentlyContinue) {
        Write-Host "[依赖] 游戏正在运行（文件被占用），请先关闭游戏再重试。" -ForegroundColor Red
        return $false
    }

    $downloadUrl = $script:BepInExDownloadUrl
    $zipName = $script:BepInExZipName

    # 唯一临时文件名：固定名会被并发运行/上次残留干扰
    $tmp = Join-Path $env:TEMP ("bepinex_dl_" + [Guid]::NewGuid().ToString("N") + ".zip")
    $tmpDir = Join-Path $env:TEMP ("bepinex_ex_" + [Guid]::NewGuid().ToString("N"))

    Write-Host "  下载 $zipName" -ForegroundColor DarkGray
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $downloadUrl -OutFile $tmp -TimeoutSec 300 -UserAgent "demonic-mahjong-mod-installer" -UseBasicParsing

        # 供应链校验：winhttp.dll 是 doorstop 注入器，会加载进游戏进程，必须验签后再解压使用
        $actual = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $script:BepInExZipSha256) {
            throw "BepInEx zip SHA256 校验失败`n  期望: $($script:BepInExZipSha256)`n  实际: $actual"
        }

        New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
        Expand-Archive -Path $tmp -DestinationPath $tmpDir -Force

        # 先校验解压产物，再动现有安装：下面的升级路径会删 core/patchers
        $srcBep = Join-Path $tmpDir "BepInEx"
        if (-not (Test-Path -LiteralPath $srcBep -PathType Container)) {
            throw "压缩包内缺少 BepInEx\ 目录（结构已变？），拒绝改动现有安装"
        }
        if (-not (Test-Path (Join-Path $srcBep "core\BepInEx.Core.dll"))) {
            throw "压缩包内缺少 BepInEx\core\BepInEx.Core.dll，拒绝改动现有安装"
        }

        $dstBep = Join-Path $game "BepInEx"
        if ($upgrade) {
            # 升级：清掉框架自持目录的旧版残留（避免旧 DLL 混入加载）；
            # config / plugins / interop / unity-libs 是用户数据或生成物，此步不清；
            # cache 留到复制校验通过后再删（见下）。
            foreach ($d in @("core", "patchers")) {
                $p = Join-Path $dstBep $d
                if (Test-Path $p) { Remove-Item $p -Recurse -Force }
            }
        }
        Copy-TreeMerge (Join-Path $tmpDir "BepInEx") $dstBep

        foreach ($f in @("winhttp.dll", "doorstop_config.ini", "dotnet")) {
            $src = Join-Path $tmpDir $f
            if (Test-Path $src) {
                Copy-TreeMerge $src (Join-Path $game $f)
            }
        }

        if (-not (Test-Path (Join-Path $tmpDir "dotnet"))) {
            Write-Host "  ⚠ 压缩包内没有 dotnet（CoreCLR）—— IL2CPP 运行时可能不完整，启动异常需补 runtime。" -ForegroundColor Yellow
        }

        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
        Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue

        $after = Get-BepInExVersion $game
        if ($null -eq $after) { throw "BepInEx 复制后校验失败" }
        if ($upgrade -and $null -ne $after.Build -and $after.Build -lt $script:BepInExTargetBuild) {
            throw "升级后仍是 be.$($after.Build)（应为 $script:BepInExTargetLabel），校验失败"
        }

        if ($upgrade) {
            # 旧框架缓存可能与新程序集不一致，升级后重建
            Remove-Item (Join-Path $game "BepInEx\cache") -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "[依赖] BepInEx 升级完成（$($after.Text)）。" -ForegroundColor Green
            Write-Host "  提示：若升级后启动异常，删掉 BepInEx\interop 再启动游戏重新生成。" -ForegroundColor DarkGray
        }
        else {
            Write-Host "[依赖] BepInEx 安装完成（$zipName）。" -ForegroundColor Green
            Write-Host "  提示：首次启动游戏会自动生成 interop/，之后才能编译 mod。" -ForegroundColor DarkGray
        }
        return $true
    }
    catch {
        Write-Host "[依赖] 安装 BepInEx 失败：$($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

# ============ 编译器 ============
# 用户无需安装 .NET SDK：release 包内置 tools\compiler（Roslyn csc + net6.0 引用程序集），
# 由 CI 在打包前下载，不入库。csc.exe 是 net472 版，跑在 Win10/11 自带的 .NET Framework 上。

function Get-BundledCompiler {
    $dir = Join-Path $scriptRoot "tools\compiler"
    if ((Test-Path (Join-Path $dir "csc.exe")) -and (Test-Path (Join-Path $dir "ref"))) {
        return [pscustomobject]@{ Csc = Join-Path $dir "csc.exe"; RefRoot = Join-Path $dir "ref" }
    }
    return $null
}

function Test-DotnetSdk {
    try {
        if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { return $false }
        $list = @(dotnet --list-sdks 2>$null | Where-Object { $_ -match '^\d' })
        return ($list.Count -gt 0)
    }
    catch { return $false }
}

# 调用外部编译器并收集全部输出。
# 必须临时把 $ErrorActionPreference 降为 Continue：PS 5.1 下 native 命令的 2>&1 会把 stderr 行
# 变成 ErrorRecord，在 Stop 模式下直接抛异常、把真正的编译错误冲掉。
function Invoke-Tool([string]$exe, [string[]]$argList) {
    $eap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $lines = @(& $exe @argList 2>&1 | ForEach-Object { "$_" })
        return [pscustomobject]@{ Code = $LASTEXITCODE; Lines = $lines }
    }
    catch {
        return [pscustomobject]@{ Code = -1; Lines = @("$($_.Exception.Message)") }
    }
    finally { $ErrorActionPreference = $eap }
}

# 解析 csproj（唯一事实来源）：引用、源码、语言特性 —— 捆绑 csc 的入参都从这里来
function Get-CsprojInfo([string]$projDir, [string]$game) {
    $projFile = Get-ChildItem -Path $projDir -Filter *.csproj -File | Select-Object -First 1
    if (-not $projFile) { throw "未找到 csproj: $projDir" }
    [xml]$xml = Get-Content -LiteralPath $projFile.FullName -Raw

    $pg = @($xml.Project.PropertyGroup) | Where-Object { $_.TargetFramework } | Select-Object -First 1
    if (-not $pg) { throw "csproj 缺少 TargetFramework: $($projFile.Name)" }

    $asmName = $pg.AssemblyName; if (-not $asmName) { $asmName = $projFile.BaseName }
    $lang = $pg.LangVersion; if (-not $lang) { $lang = "latest" }
    $ver = $pg.Version; if (-not $ver) { $ver = "0.0.0" }

    $refs = @()
    foreach ($r in @($xml.Project.ItemGroup.Reference)) {
        $hp = $r.HintPath
        if (-not $hp) { continue }
        $p = "$hp" -replace '\$\(GameDir\)', $game -replace '/', '\'
        if (-not [System.IO.Path]::IsPathRooted($p)) { $p = Join-Path $projDir $p }
        $refs += $p
    }

    # 源码 = 项目目录下全部 *.cs（排除 bin/obj，SDK 默认包含）+ <Compile Include=...> 展开
    $sources = @()
    foreach ($cs in Get-ChildItem -Path $projDir -Recurse -Filter *.cs -File) {
        if ($cs.FullName -notmatch '\\(bin|obj)\\') { $sources += $cs.FullName }
    }
    foreach ($c in @($xml.Project.ItemGroup.Compile)) {
        $inc = $c.Include
        if (-not $inc) { continue }
        $pattern = "$inc" -replace '/', '\'
        $full = if ([System.IO.Path]::IsPathRooted($pattern)) { $pattern } else { Join-Path $projDir $pattern }
        $base = Split-Path -Parent $full
        $leaf = Split-Path -Leaf $full
        # Exclude 与 Include 同语义（如 ..\Shared\GitVersion.cs），必须逐项排除，
        # 否则 Mod 自己的 GitVersion.cs 会和 Shared 的同名类重复。
        $excludes = @()
        foreach ($ex in @($c.Exclude)) {
            if (-not $ex) { continue }
            $expat = "$ex" -replace '/', '\'
            $exfull = if ([System.IO.Path]::IsPathRooted($expat)) { $expat } else { Join-Path $projDir $expat }
            $excludes += [System.IO.Path]::GetFullPath($exfull)
        }
        if (Test-Path -LiteralPath $base) {
            foreach ($f in Get-ChildItem -Path $base -Filter $leaf -File) {
                if (@($excludes | Where-Object { $f.FullName -like $_ }).Count -gt 0) { continue }
                $sources += $f.FullName
            }
        }
    }

    return [pscustomobject]@{
        AssemblyName = "$asmName"
        Tfm          = "$($pg.TargetFramework)"
        Lang         = "$lang"
        Nullable     = "$($pg.Nullable)"
        Version      = "$ver"
        References   = @($refs | Sort-Object -Unique)
        Sources      = @($sources | Sort-Object -Unique)
    }
}

function Get-CscDefines([string]$tfm) {
    switch ($tfm) {
        'net6.0' { return @('NET6_0', 'NET6_0_OR_GREATER', 'NET5_0_OR_GREATER', 'NETCOREAPP', 'NETCOREAPP3_1_OR_GREATER', 'NETCOREAPP3_0_OR_GREATER', 'NETCOREAPP2_2_OR_GREATER', 'NETCOREAPP2_1_OR_GREATER', 'NETCOREAPP2_0_OR_GREATER', 'NETCOREAPP1_1_OR_GREATER', 'NETCOREAPP1_0_OR_GREATER') }
        default { return @() }
    }
}

function Invoke-CscBuild([string]$projDir, [string]$game, [string]$outDll) {
    $bc = Get-BundledCompiler
    if (-not $bc) { throw "包内编译器缺失：$scriptRoot\tools\compiler\（重新解压 release 包，或用 -Compiler sdk）" }

    $info = Get-CsprojInfo $projDir $game
    $refPack = Join-Path $bc.RefRoot $info.Tfm
    if (-not (Test-Path $refPack)) { throw "包内引用程序集不含 $($info.Tfm)（改用 -Compiler sdk）" }

    $missing = @($info.References | Where-Object { -not (Test-Path $_) })
    if ($missing.Count -gt 0) {
        throw ("引用缺失（interop 未生成？先启动一次游戏）:`r`n  " + ($missing -join "`r`n  "))
    }

    $outDir = Split-Path -Parent $outDll
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null

    # 版本特性与 SDK 产出对齐（插件显示版本走 GitVersion，不受影响）
    $ver = $info.Version
    $fullVer = if ($ver -match '^\d+\.\d+\.\d+\.\d+$') { $ver } else { "$ver.0" }
    $attrFile = Join-Path $outDir "AssemblyInfo.generated.cs"
    $attr = @"
using System.Reflection;
[assembly: AssemblyVersion("$fullVer")]
[assembly: AssemblyFileVersion("$fullVer")]
[assembly: AssemblyInformationalVersion("$ver")]
[assembly: AssemblyTitle("$($info.AssemblyName)")]
[assembly: AssemblyProduct("$($info.AssemblyName)")]
[assembly: AssemblyCompany("$($info.AssemblyName)")]
[assembly: AssemblyConfiguration("Release")]
"@
    [System.IO.File]::WriteAllText($attrFile, $attr, (New-Object System.Text.UTF8Encoding $true))

    $lines = @(
        '-nostdlib+'
        '-target:library'
        "-langversion:$($info.Lang)"
    )
    if ($info.Nullable) { $lines += "-nullable:$($info.Nullable)" }
    $lines += @('-optimize+', '-deterministic', '-debug-', '-nowarn:1701,1702')
    $defs = Get-CscDefines $info.Tfm
    if ($defs.Count -gt 0) { $lines += ('-define:' + ($defs -join ';')) }
    $lines += ('-out:"' + $outDll + '"')
    foreach ($f in Get-ChildItem -Path $refPack -Filter *.dll -File) { $lines += ('-r:"' + $f.FullName + '"') }
    foreach ($r in $info.References) { $lines += ('-r:"' + $r + '"') }
    foreach ($s in $info.Sources) { $lines += ('"' + $s + '"') }
    $lines += ('"' + $attrFile + '"')

    $rsp = Join-Path $outDir "csc.rsp"
    [System.IO.File]::WriteAllLines($rsp, $lines, (New-Object System.Text.UTF8Encoding $true))

    Write-Host "  用包内 csc 编译（$($info.Sources.Count) 源文件，$($info.References.Count) 引用）..." -ForegroundColor DarkGray
    $r = Invoke-Tool $bc.Csc @('-noconfig', "@$rsp")
    foreach ($line in $r.Lines) {
        if ($line -match 'error') { Write-Host "  $line" -ForegroundColor Red }
        elseif ($line -match 'warning') { Write-Host "  $line" -ForegroundColor DarkGray }
    }
    if ($r.Code -ne 0) { throw "csc 编译失败（exit $($r.Code)）" }
    if (-not (Test-Path $outDll)) { throw "csc 未生成产物: $outDll" }
}

function Publish-Mod($mod, [string]$game, [switch]$Patcher) {
    $projDir = Join-Path $scriptRoot $mod.Project
    $dll = Join-Path $projDir "bin\Release\$($mod.Dll)"
    Write-Host ("[mod] 编译 {0} ..." -f $mod.Project) -ForegroundColor Yellow

    $mode = $Compiler
    if ($mode -eq 'auto') {
        if (Test-DotnetSdk) { $mode = 'sdk' }
        elseif (Get-BundledCompiler) { $mode = 'csc' }
        else { throw "没有可用编译器：本机无 .NET SDK，包内也无 tools\compiler（重新解压 release 包）" }
    }
    Write-Host "  编译器: $mode" -ForegroundColor DarkGray

    if ($mode -eq 'sdk') {
        try {
            # 游戏更新导致签名变化时，用户必须看到真实 CS 错误，不能只给一句通用提示
            $projFile = Get-ChildItem -Path $projDir -Filter *.csproj -File | Select-Object -First 1
            if (-not $projFile) { throw "未找到 csproj: $projDir" }
            $r = Invoke-Tool 'dotnet' @('build', '-c', 'Release', "-p:GameDir=$game", $projFile.FullName)
            if ($r.Code -ne 0) {
                foreach ($line in $r.Lines) {
                    if ($line -match '\berror\b') { Write-Host "  $line" -ForegroundColor Red }
                    elseif ($line -match '\bwarning\b') { Write-Host "  $line" -ForegroundColor DarkGray }
                    else { Write-Host "  $line" -ForegroundColor DarkGray }
                }
                throw "dotnet build 失败（exit $($r.Code)，见上方编译错误；也可能是 interop/ 未生成）"
            }
        }
        catch {
            # auto 模式下 SDK 挂了就退回包内 csc（用户机器常见：装了残 SDK / 无网络还原）
            if ($Compiler -eq 'auto' -and (Get-BundledCompiler)) {
                Write-Host "  dotnet build 失败，改用包内 csc：" -ForegroundColor Yellow
                Write-Host "  $($_.Exception.Message)" -ForegroundColor DarkGray
                Invoke-CscBuild $projDir $game $dll
            }
            else { throw }
        }
    }
    else {
        Invoke-CscBuild $projDir $game $dll
    }

    if (-not (Test-Path $dll)) { throw "未找到产物: $dll" }
    $folder = if ($Patcher) { "patchers" } else { "plugins" }
    $destination = Join-Path $game "BepInEx\$folder"
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    Copy-Item $dll (Join-Path $destination $mod.Dll) -Force
    if ($Patcher) {
        Write-Host "[兼容] 已安装启动兼容补丁 -> $folder\$($mod.Dll)" -ForegroundColor Green
        return
    }
    # 配置文件：不存在才写默认
    $cfgDst = Join-Path $game "BepInEx\plugins\$($mod.Cfg)"
    if (-not (Test-Path $cfgDst)) {
        $template = Default-Cfg $mod.Project
        if ($template) { [System.IO.File]::WriteAllText($cfgDst, $template, (New-Object System.Text.UTF8Encoding $true)) }
    }
    Write-Host ("[mod] 安装完成: {0} -> plugins\{1}" -f $mod.Project, $mod.Dll) -ForegroundColor Green
}

# 默认配置模板：此处的键/默认值必须与各 mod 源码里 YamlConfig.Load 的 defaults 字典
# 保持一致，
# 改任何一边都要同步另一边（运行时以 mod 内 defaults 为准，本函数只用于首次生成带注释的文件）。
function Default-Cfg([string]$proj) {
    switch ($proj) {
        "AutoContinue" {
            return "# AutoContinue — 自动跳过「等玩家点一下」的环节（改后重启游戏生效）`r`n" +
            "`r`n" +
            "# 1. 启动后的公告界面：自动点【继续】进入大厅`r`n" +
            "announce_enabled: true`r`n" +
            "announce_delay: 2.0`r`n" +
            "`r`n" +
            "# 2. 与 Boss 对决加载完成后底部【点击继续】：自动点击进入对局`r`n" +
            "battle_enabled: true`r`n" +
            "battle_delay: 1.0`r`n" +
            "`r`n" +
            "# 3. 对局结算后的结算/查看详情界面：自动点击【继续】（默认关闭）`r`n" +
            "result_enabled: false`r`n" +
            "result_delay: 5.0`r`n" +
            "`r`n" +
            "# 4. 随机模式开始时跳过角色轮播动画（默认关闭；开启后直接落到随机角色上）`r`n" +
            "random_scroll_enabled: false`r`n" +
            "random_scroll_time: 0.05`r`n" +
            "`r`n" +
            "# 5. 预战面板快捷键：直跳随机角色 / 开始游戏（默认 ↑/↓ 直跳、空格开始）`r`n" +
            "#    键位为逗号分隔的按键名；Mouse3=第一个侧键（后退） Mouse4=第二个侧键（前进）`r`n" +
            "random_jump_enabled: true`r`n" +
            "random_jump_key: UpArrow,DownArrow`r`n" +
            "start_game_enabled: true`r`n" +
            "start_game_key: Space`r`n"
        }
        "ScorePreview" { 
            return "# ScorePreview — 分数预览`r`n" +
            "`r`n" +
            "# HUD 距顶部的下移量 = 屏幕高度 × 该比例（1.0=满屏高），换分辨率不变形`r`n" +
            "yoffset: 0.1`r`n" +
            "`r`n" +
            "# HUD 字体大小`r`n" +
            "fontsize: 24`r`n" +
            "`r`n" +
            "# true = 输出 [diag]/[scene]/[deep] 诊断日志（定位读数问题时开）`r`n" +
            "debug: false`r`n" 
        }
        "SLMenuTrigger" {
            return "# SLMenuTrigger — 牌堆耗尽且分数低于 Boss 时自动暂停，方便手动 SL（改后重启生效）`r`n" +
            "`r`n" +
            "enabled: true`r`n" +
            "`r`n" +
            "# 暂停提示字体大小`r`n" +
            "fontsize: 24`r`n"
        }
        "LingPreview" {
            return "# LingPreview — 幻灵台附牌灵时提示变换效果（改后重启生效）`r`n" +
            "`r`n" +
            "# 是否显示提示面板`r`n" +
            "enabled: true`r`n" +
            "`r`n" +
            "# 面板字体大小`r`n" +
            "fontsize: 18`r`n" +
            "`r`n" +
            "# 行高 = max(字号 + 行距, 字号×1.25)（数值越大行间越松）`r`n" +
            "linespacing: 10`r`n" +
            "`r`n" +
            "# 面板水平锚点 = 屏幕宽度 × 该比例（0.5 = 顶部居中）`r`n" +
            "xoffset: 0.5`r`n" +
            "`r`n" +
            "# 面板垂直锚点 = 屏幕高度 × 该比例（0 = 贴顶）`r`n" +
            "yoffset: 0.0`r`n" +
            "`r`n" +
            "# full = 完整映射表（默认）；brief = 只一行摘要 + 当前牌`r`n" +
            "detail: full`r`n" +
            "`r`n" +
            "# true = 输出诊断日志`r`n" +
            "debug: false`r`n"
        }
        "BanLingYongLimit" {
            return "# BanLingYongLimit — 已解锁禁咒的封禁额度（改后重启游戏生效）`r`n" +
            "enabled: true`r`n" +
            "`r`n" +
            "# 每种稀有度的额外额度；实际额度 = 游戏内置额度 + max(0, count)`r`n" +
            "# count 为 0 时使用内置额度；未解锁的稀有度仍为 0`r`n" +
            "count: 10`r`n"
        }
        "InventoryStats" {
            return "# InventoryStats — 牌库与遗物统计（改后重启游戏生效）`r`n" +
                "# bag = 仅打开背包时显示；always = 地图和对局内常驻`r`n" +
                "display: bag`r`n" +
                "`r`n" +
                "# HUD 沿屏幕左侧从下往上移动：0 = 左下，0.5 = 左侧居中，1 = 左上`r`n" +
                "yoffset: 0`r`n" +
                "`r`n" +
                "# HUD 字体大小（8–96）`r`n" +
                "fontsize: 24`r`n"
        }
        default { return $null }
    }
}

function Test-InteropReady([string]$game) {
    $interopDir = Join-Path $game "BepInEx\interop"
    foreach ($file in @("MaJiang.dll", "Il2Cppmscorlib.dll", "Il2CppSystem.Core.dll", "UnityEngine.CoreModule.dll",
                        "UnityEngine.IMGUIModule.dll", "UnityEngine.TextRenderingModule.dll", "UnityEngine.UI.dll",
                        "Unity.TextMeshPro.dll", "SaintsField.Runtime.dll", "assembly-hash.txt")) {
        $path = Join-Path $interopDir $file
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
        if ((Get-Item -LiteralPath $path).Length -eq 0) { return $false }
    }
    return $true
}

function Test-InteropStartupLog([string[]]$lines) {
    if ($lines -match 'Failed to generate Il2Cpp interop assemblies|Interop assemblies are possibly out of date|\[Fatal\s*:|Fatal error\.') {
        return $false
    }
    return [bool]($lines -match 'Chainloader startup complete')
}

function Invoke-AutoGenerateInterop([string]$game) {
    # 即使目录存在也必须启动检查：游戏更新后旧 interop 仍在，直接编译会使用过期 API。
    Write-Host "[interop] 检查并更新游戏互操作程序集..." -ForegroundColor Yellow
    $exe = Join-Path $game "Demonic Mahjong.exe"
    if (-not (Test-Path $exe)) {
        Write-Host "[interop] 错误：找不到游戏可执行文件 $exe" -ForegroundColor Red
        return $false
    }
    if (Get-Process -Name "Demonic Mahjong" -ErrorAction SilentlyContinue) {
        Write-Host "[interop] 游戏正在运行，请先关闭游戏再安装。" -ForegroundColor Red
        return $false
    }

    $log = Join-Path $game "BepInEx\LogOutput.log"
    $stamp = [Guid]::NewGuid().ToString("N")
    foreach ($file in @("LogOutput.log", "ErrorLog.log")) {
        $path = Join-Path $game "BepInEx\$file"
        if (Test-Path $path) { Move-Item -LiteralPath $path -Destination "$path.prev.$stamp" }
    }

    # 旧插件可能引用已移除的 API；检查期间暂时移出加载器的 *.dll 搜索范围，结束后原样恢复。
    $disabled = @()
    $proc = $null
    $success = $false
    try {
        foreach ($mod in $catalog) {
            $path = Join-Path $game "BepInEx\plugins\$($mod.Dll)"
            if (Test-Path $path) {
                $backup = "$path.disabled.$stamp"
                Move-Item -LiteralPath $path -Destination $backup
                $disabled += [pscustomobject]@{ Path = $path; Backup = $backup }
            }
        }
        Write-Host "  启动检查（无窗口，完整加载后自动关闭检查进程）..." -ForegroundColor DarkGray
        $proc = Start-Process -FilePath $exe -WorkingDirectory $game -PassThru -WindowStyle Minimized `
            -ArgumentList @('-batchmode', '-nographics', '-logFile', 'BepInEx/interop-generation-player.log')
        # -quit 不是所有独立播放器都会处理的参数；不能等待自然退出，否则每次安装都会超时。
        $deadline = (Get-Date).AddSeconds(300)
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
            $proc.Refresh()
            $lines = @()
            if (Test-Path -LiteralPath $log) { $lines = @(Get-Content -LiteralPath $log -ErrorAction SilentlyContinue) }
            if ($lines -match 'Failed to generate Il2Cpp interop assemblies|Interop assemblies are possibly out of date|\[Fatal\s*:|Fatal error\.') { break }
            if ((Test-InteropReady $game) -and (Test-InteropStartupLog $lines)) {
                # 已自然退出时还必须校验退出码；仍在运行则由本函数只关闭此检查进程。
                $success = -not $proc.HasExited -or $proc.ExitCode -eq 0
                break
            }
            if ($proc.HasExited) { break }
        }
        if (-not $proc.HasExited) {
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            [void]$proc.WaitForExit(10000)
        }
        if (-not $success) { Write-Host "  启动检查失败或超时，详见 $log 和 BepInEx\ErrorLog.log。" -ForegroundColor Red }

        if (-not $success -and $script:IsInteractive) {
            Write-Host "  请确认 Steam 已运行。若日志提示 interop 过期，先将 BepInEx.cfg 的 UpdateInteropAssemblies 改为 true。" -ForegroundColor Yellow
            Write-Host "  手动启动游戏进入主菜单并退出，然后按回车重新检查（旧 mod 暂时停用）..." -ForegroundColor Yellow
            Read-Input "按回车重新检查" | Out-Null
            $lines = @(Get-Content -LiteralPath $log -ErrorAction SilentlyContinue)
            $success = -not (Get-Process -Name "Demonic Mahjong" -ErrorAction SilentlyContinue) `
                -and (Test-InteropReady $game) -and (Test-InteropStartupLog $lines)
        }
    }
    catch {
        Write-Host "[interop] 启动检查失败：$($_.Exception.Message)" -ForegroundColor Red
    }
    finally {
        if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
        foreach ($item in $disabled) {
            Move-Item -LiteralPath $item.Backup -Destination $item.Path
        }
    }

    if ($success) { Write-Host "[interop] 程序集完整，启动检查通过。" -ForegroundColor Green }
    else { Write-Host "[interop] 未通过检查，停止安装，避免使用过期程序集。" -ForegroundColor Red }
    return $success
}

# 官方游戏更新已修复 DLC 交互问题，DlcBugFix 实验 mod 已从项目中移除；
# 安装/卸载时顺带从游戏目录删除它（含配置），避免旧 dll 继续加载报错。
function Remove-ObsoleteMods([string]$game) {
    $obsolete = @(
        [pscustomobject]@{ Dll = "DlcBugFix.dll"; Cfg = "DlcBugFix.yml" }
    )
    $plugins = Join-Path $game "BepInEx\plugins"
    foreach ($mod in $obsolete) {
        foreach ($f in @($mod.Dll, $mod.Cfg)) {
            $p = Join-Path $plugins $f
            if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { continue }
            try {
                Remove-Item -LiteralPath $p -Force -ErrorAction Stop
                Write-Host "[清理] 已移除官方修复后不再需要的 $p" -ForegroundColor Yellow
            }
            catch {
                Write-Host "[清理] 无法删除 $p：$($_.Exception.Message)（请关闭游戏后手动删除）" -ForegroundColor Red
            }
        }
    }
    # 开发探针依赖已移除的 DlcBugFix，一并提示（不自动删，它是人工拷贝的开发工具）
    $probe = Join-Path $plugins "DlcBugProbe.dll"
    if (Test-Path -LiteralPath $probe -PathType Leaf) {
        Write-Host "[清理] 发现 DlcBugProbe.dll（DLC 修复探针），它已随 DlcBugFix 一起失效，建议手动删除 $probe" -ForegroundColor Yellow
    }
}

function Uninstall-Mod($mod, [string]$game) {
    $plugins = Join-Path $game "BepInEx\plugins"
    foreach ($f in @($mod.Dll, $mod.Cfg)) {
        $p = Join-Path $plugins $f
        if (Test-Path $p) { Remove-Item $p -Force; Write-Host "[卸载] 已删除 $p" -ForegroundColor Yellow }
    }
}

# ============ 主流程 ============
if (($CheckUpdate -and $Update) -or (($CheckUpdate -or $Update) -and ($Uninstall -or $RemoveBepInEx -or $Mods.Count))) {
    Write-Host '更新参数不能与卸载、-Mods 或另一更新模式同时使用。' -ForegroundColor Red
    Pause-Exit 1
}
if ($CheckUpdate -or $Update) {
    try { Invoke-ModUpdate -CheckOnly:$CheckUpdate; Pause-Exit 0 }
    catch { Write-Host "[更新] $($_.Exception.Message)" -ForegroundColor Red; Pause-Exit 1 }
}
if ($Uninstall) {
    $sel = @()
    try {
        if ($Mods.Count -gt 0) { $sel = @(Parse-Mods $Mods) } else { $sel = @(Ask-Mods) }
    }
    catch { Write-Host "编号读取失败：$($_.Exception.Message)" -ForegroundColor Red; Pause-Exit 1 }
    if ($sel.Count -eq 0) { Write-Host "未选择任何 mod，已取消卸载。" -ForegroundColor Yellow; Pause-Exit 0 }
    Write-Host ("[卸载] 已选择: " + (($sel.Project) -join ", ")) -ForegroundColor Cyan
    $games = @(Resolve-GameDirs)
    if ($games.Count -eq 0) { Write-Host "未确定游戏目录，退出。" -ForegroundColor Red; Pause-Exit 1 }
    foreach ($game in $games) {
        if ($games.Count -gt 1) { Write-Host "[卸载] 游戏目录: $game" -ForegroundColor Cyan }
        foreach ($m in $sel) { Uninstall-Mod $m $game }
        # 官方已修复 DLC 交互问题：卸载时同样顺带清理已下架的 DlcBugFix
        Remove-ObsoleteMods $game
        if ($RemoveBepInEx) {
            $confirm = Read-Input "确认删除 $game 的整个 BepInEx 框架与前置(winhttp/doorstop/dotnet)? [y/N]"
            if ([string]$confirm -match '^y') {
                Remove-Item (Join-Path $game "BepInEx") -Recurse -Force -ErrorAction SilentlyContinue
                foreach ($f in @("winhttp.dll", "doorstop_config.ini", "dotnet")) {
                    Remove-Item (Join-Path $game $f) -Recurse -Force -ErrorAction SilentlyContinue
                }
                Write-Host "[卸载] BepInEx 框架已删除。" -ForegroundColor Green
            }
            else { Write-Host "[卸载] 未确认删除，保留 BepInEx 框架。" -ForegroundColor Yellow }
        }
    }
    Write-Host "卸载完成。" -ForegroundColor Green
    Pause-Exit 0
}

# 安装
$sel = @()
try {
    if ($Mods.Count -gt 0) { $sel = @(Parse-Mods $Mods) } else { $sel = @(Ask-Mods -AllowUpdate) }
}
catch { Write-Host "编号读取失败：$($_.Exception.Message)" -ForegroundColor Red; Pause-Exit 1 }
if ($script:UpdateAction) {
    try { Invoke-ModUpdate -CheckOnly:($script:UpdateAction -eq 'C'); Pause-Exit 0 }
    catch { Write-Host "[更新] $($_.Exception.Message)" -ForegroundColor Red; Pause-Exit 1 }
}
if ($sel.Count -eq 0) {
    Write-Host "未选择任何 mod，跳过依赖安装并退出。" -ForegroundColor DarkGray
    Pause-Exit 0
}
Write-Host ("已选择: " + (($sel.Project) -join ", ")) -ForegroundColor Cyan

$games = @(Resolve-GameDirs)
if ($games.Count -eq 0) { Write-Host "未确定游戏目录，退出。" -ForegroundColor Red; Pause-Exit 1 }

if (Get-Process -Name "Demonic Mahjong" -ErrorAction SilentlyContinue) {
    Write-Host "游戏正在运行，请先关闭游戏再安装。" -ForegroundColor Red
    Pause-Exit 1
}

$fail = @()
foreach ($game in $games) {
    if ($games.Count -gt 1) { Write-Host "[目录] 游戏目录: $game" -ForegroundColor Cyan }

    # 官方已修复 DLC 交互问题：顺带清理已下架的 DlcBugFix
    Remove-ObsoleteMods $game

    if (-not $SkipBepInEx) {
        if (-not (Install-BepInEx $game)) {
            Write-Host "BepInEx 依赖安装失败，中止。可用 -SkipBepInEx 跳过。" -ForegroundColor Red
            Pause-Exit 1
        }
    }
    else {
        Write-Host "[依赖] 已跳过 BepInEx 安装（-SkipBepInEx）。" -ForegroundColor DarkGray
    }

    # 隐藏 BepInEx 控制台（无论是否新装）
    Disable-Console $game

    # 兼容补丁必须先安装：普通 mod 的 Load 晚于框架自身的 Unity 日志委托注册。
    try {
        Publish-Mod ([pscustomobject]@{ Project = "Compatibility"; Dll = "DemonicMahjong.Compatibility.dll" }) $game -Patcher
    }
    catch {
        Write-Host "启动兼容补丁安装失败：$($_.Exception.Message)" -ForegroundColor Red
        Pause-Exit 1
    }

    # 启动时让 BepInEx 检查版本并重建 interop；失败必须中止，不能仅判断目录存在。
    if (-not (Invoke-AutoGenerateInterop $game)) { Pause-Exit 1 }
    # 首次启动才生成配置，因此检查后再隐藏一次控制台。
    Disable-Console $game

    foreach ($m in $sel) {
        try { Publish-Mod $m $game } catch { Write-Host "[mod] 失败: $($_.Exception.Message)" -ForegroundColor Red; $fail += $m.Project }
    }
}

if ($fail.Count -gt 0) {
    Write-Host ("安装完成，但以下 mod 编译失败: " + ($fail -join ", ")) -ForegroundColor Yellow
    Pause-Exit 1
} else {
    Write-Host "全部安装完成。" -ForegroundColor Green
}

Pause-Exit 0
