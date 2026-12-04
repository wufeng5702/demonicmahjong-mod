<#
  修改单个 Mod 的版本号（按 Mod 独立发版后用这个，不再用 set-version.ps1 改全部）。

  用法：
    .\tools\set-mod-version.ps1 ScorePreview 1.0.1

  同时更新：
    <Mod>/GitVersion.cs       插件 BepInPlugin 显示版本（权威）
    <Mod>/<Mod>.csproj        AssemblyVersion / Release 包里 csc 读取的版本
#>
param(
    [Parameter(Mandatory = $true)][string]$Mod,
    [Parameter(Mandatory = $true)][string]$Version
)

$root = Split-Path -Parent $PSScriptRoot

$mods = @('ScorePreview', 'AutoContinue', 'SLMenuTrigger', 'LingPreview', 'BanLingYongLimit', 'InventoryStats', 'Compatibility')
if ($mods -notcontains $Mod) {
    Write-Host "未知 Mod: $Mod（可选: $($mods -join ', ')）" -ForegroundColor Red
    exit 1
}
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    Write-Host "版本号需形如 1.0.0，实际: $Version" -ForegroundColor Red
    exit 1
}

$utf8 = New-Object System.Text.UTF8Encoding $false

$gv = Join-Path $root "$Mod\GitVersion.cs"
$text = [IO.File]::ReadAllText($gv)
$updated = $text -replace 'internal const string Version = "[^"]*"', "internal const string Version = `"$Version`""
if ($updated -eq $text) { Write-Host "警告: $gv 未找到版本常量" -ForegroundColor Yellow }
[IO.File]::WriteAllText($gv, $updated, $utf8)
Write-Host "$Mod/GitVersion.cs -> $Version" -ForegroundColor Green

$proj = Join-Path $root "$Mod\$Mod.csproj"
$xml = [IO.File]::ReadAllText($proj)
$updated = $xml -replace '<Version>[^<]*</Version>', "<Version>$Version</Version>"
if ($updated -eq $xml) { Write-Host "警告: $proj 未找到 <Version>" -ForegroundColor Yellow }
[IO.File]::WriteAllText($proj, $updated, $utf8)
Write-Host "$Mod/$Mod.csproj -> $Version" -ForegroundColor Green
