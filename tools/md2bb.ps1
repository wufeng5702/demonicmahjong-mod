param([string]$In, [string]$Out)

function Convert-Inline([string]$s) {
    $s = $s -replace '!\[([^\]]*)\]\(([^)]+)\)', '[img]$2[/img]'
    $s = $s -replace '\[([^\]]+)\]\(([^)]+)\)', '[url=$2]$1[/url]'
    $s = $s -replace '\*\*([^*]+)\*\*', '[b]$1[/b]'
    $s = $s -replace '`([^`]+)`', '$1'
    return $s
}

function Split-Row([string]$line) {
    return @($line.Trim().Trim('|').Split('|') | ForEach-Object { Convert-Inline $_.Trim() })
}

function Is-Separator([string]$line) {
    return $line -match '^\s*\|[\s:|-]+\|\s*$'
}

$raw = [IO.File]::ReadAllText($In, (New-Object System.Text.UTF8Encoding $false))
$lines = $raw -split "`r?`n"
$acc = New-Object System.Collections.Generic.List[string]
$inCode = $false
$inList = $false

for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]

    # 顶部语言切换行只给 GitHub 用，Nexus 描述里跳过（相对链接也打不开）。
    if ($line -match '^\s*\[[^\]]+\]\([^)]*README[^)]*\.md\)\s*\|\s*\[[^\]]+\]\([^)]*README[^)]*\.md\)\s*$') { continue }

    if ($line -match '^\s*```') {
        if ($inCode) { $acc.Add('[/code]'); $inCode = $false }
        else { $acc.Add('[code]'); $inCode = $true }
        continue
    }
    # Nexus 会把代码块里的 [xxx] 当成未知 BBCode 标签并 400；转义左方括号。
    if ($inCode) { $acc.Add(($line -replace '\[', '&#91;')); continue }

    # Markdown 表格在 Nexus BBCode 里没有对应语法：转成「加粗表头 + 列表」。
    if ($line -match '^\s*\|' -and ($i + 1) -lt $lines.Count -and (Is-Separator $lines[$i + 1])) {
        if ($inList) { $acc.Add('[/list]'); $inList = $false }
        $header = Split-Row $line
        $i++   # 跳过分隔行
        $acc.Add("[b]$($header -join ' / ')[/b]")
        $acc.Add('[list]')
        while ($i + 1 -lt $lines.Count -and $lines[$i + 1] -match '^\s*\|' -and -not (Is-Separator $lines[$i + 1])) {
            $i++
            $cells = Split-Row $lines[$i]
            $parts = @()
            for ($j = 1; $j -lt $cells.Count; $j++) {
                if ($j -lt $header.Count -and $header[$j]) { $parts += "$($header[$j]): $($cells[$j])" }
                else { $parts += $cells[$j] }
            }
            $acc.Add("[*]$($cells[0]) — $($parts -join '；')")
        }
        $acc.Add('[/list]')
        continue
    }

    if ($line -match '^#{1,6}\s+(.*)$') {
        if ($inList) { $acc.Add('[/list]'); $inList = $false }
        $t = Convert-Inline $Matches[1]
        if ($line -match '^#{1,2}\s') { $acc.Add("[b]$t[/b]") } else { $acc.Add("[i]$t[/i]") }
        continue
    }
    if ($line -match '^\s*[-*]\s+(.*)$') {
        if (-not $inList) { $acc.Add('[list]'); $inList = $true }
        $acc.Add("[*]$(Convert-Inline $Matches[1])")
        continue
    }
    if ($inList) { $acc.Add('[/list]'); $inList = $false }
    if ($line -match '^\s*>\s?(.*)$') { $acc.Add("[quote]$(Convert-Inline $Matches[1])[/quote]"); continue }
    if ($line -match '^\s*-{3,}\s*$') { continue }
    $acc.Add((Convert-Inline $line))
}
if ($inList) { $acc.Add('[/list]') }
if ($inCode) { $acc.Add('[/code]') }

$text = $acc -join "`n"
# 未识别的 [xxx]（如日志里的 [diag] / [probe]）会被 Nexus 当 BBCode 标签，统一转义左括号。
$text = $text -replace '\[(?!/?(?:b|i|u|list|\*|code|url|img|quote|line)(?:=|\]))([^\]]{1,40})\]', '&#91;$1]'
# Nexus API 对乘号 × 返回 400，统一换成 ASCII x。
$text = $text -replace [char]0x00D7, 'x'
[IO.File]::WriteAllText($Out, $text, (New-Object System.Text.UTF8Encoding $false))
