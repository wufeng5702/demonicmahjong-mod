param([string]$In, [string]$Out)

function Convert-Inline([string]$s) {
    $s = $s -replace '!\[([^\]]*)\]\(([^)]+)\)', '[img]$2[/img]'
    $s = $s -replace '\[([^\]]+)\]\(([^)]+)\)', '[url=$2]$1[/url]'
    $s = $s -replace '\*\*([^*]+)\*\*', '[b]$1[/b]'
    $s = $s -replace '`([^`]+)`', '$1'
    return $s
}

$raw = [IO.File]::ReadAllText($In, (New-Object System.Text.UTF8Encoding $false))
$lines = $raw -split "`r?`n"
$acc = New-Object System.Collections.Generic.List[string]
$inCode = $false
$inList = $false
foreach ($line in $lines) {
    if ($line -match '^\s*```') {
        if ($inCode) { $acc.Add('[/code]'); $inCode = $false }
        else { $acc.Add('[code]'); $inCode = $true }
        continue
    }
    if ($inCode) { $acc.Add($line); continue }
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

[IO.File]::WriteAllText($Out, ($acc -join "`n"), (New-Object System.Text.UTF8Encoding $false))
