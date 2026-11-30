# Shared by install.ps1 and uninstall.ps1. Expects $ClaudeDir to be set.
# CLAUDE.md is handled as Latin-1 so every existing byte survives unchanged.
if (-not $ClaudeDir) {
    if ($env:CLAUDE_CONFIG_DIR) { $ClaudeDir = $env:CLAUDE_CONFIG_DIR }
    else { $ClaudeDir = Join-Path $HOME ".claude" }
}
$ClaudeDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ClaudeDir)
$ClaudeMd = Join-Path $ClaudeDir "CLAUDE.md"
$Latin1 = [Text.Encoding]::GetEncoding(28591)
$BeginMark = "<!-- BEGIN CLAUDE-SMART-ROUTER -->"
$EndMark = "<!-- END CLAUDE-SMART-ROUTER -->"
$OwnerMark = "<!-- claude-smart-router -->"
$Files = "agents/quick-worker.md", "agents/standard-worker.md", "agents/deep-reasoner.md", "skills/smart-router/SKILL.md"
$script:BackupDir = $null

function Test-Owned($Path) {
    return [IO.File]::ReadAllText($Path).Contains($OwnerMark)
}

function Test-SameFile($A, $B) {
    return (Get-FileHash -LiteralPath $A).Hash -eq (Get-FileHash -LiteralPath $B).Hash
}

function Backup-File($Relative) {
    if (-not $script:BackupDir) {
        $name = "claude-smart-router-{0}-{1}" -f (Get-Date -Format "yyyyMMdd-HHmmss"), [guid]::NewGuid().ToString("N").Substring(0, 6)
        $script:BackupDir = Join-Path (Join-Path $ClaudeDir "backups") $name
    }
    $target = Join-Path $script:BackupDir $Relative
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    Copy-Item -LiteralPath (Join-Path $ClaudeDir $Relative) -Destination $target
}

function Read-ClaudeMd {
    if (-not (Test-Path -LiteralPath $ClaudeMd -PathType Leaf)) { return "" }
    return $Latin1.GetString([IO.File]::ReadAllBytes($ClaudeMd))
}

function Get-MarkPattern($Mark) {
    return "(?m)^(?:\xEF\xBB\xBF)?" + [regex]::Escape($Mark) + "\r?$"
}

# Refuse to edit a CLAUDE.md we could damage.
function Assert-ClaudeMd {
    $text = Read-ClaudeMd
    if ($text.Length -ge 2) {
        $head = "{0:x2}{1:x2}" -f [int]$text[0], [int]$text[1]
        if ($head -eq "fffe" -or $head -eq "feff") { throw "$ClaudeMd is UTF-16. Save it as UTF-8 first. Nothing was changed." }
    }
    $begins = [regex]::Matches($text, (Get-MarkPattern $BeginMark))
    $ends = [regex]::Matches($text, (Get-MarkPattern $EndMark))
    $ok = ($begins.Count -eq 0 -and $ends.Count -eq 0) -or
        ($begins.Count -eq 1 -and $ends.Count -eq 1 -and $begins[0].Index -lt $ends[0].Index)
    if (-not $ok) { throw "$ClaudeMd has unmatched or repeated router markers. Fix them by hand. Nothing was changed." }
}

function Test-Block($Text) {
    return [regex]::IsMatch($Text, (Get-MarkPattern $BeginMark))
}

# Return the text without our block (and the blank line we added before it).
function Remove-Block($Text) {
    $begin = "(?:\xEF\xBB\xBF)?" + [regex]::Escape($BeginMark)
    $Text = [regex]::Replace($Text, "(?<=\n)\r?\n(?=" + $begin + "\r?\n)", "")
    $pattern = "(?ms)^" + $begin + "\r?$.*?^" + [regex]::Escape($EndMark) + "\r?(?:\n|\z)"
    return [regex]::Replace($Text, $pattern, "")
}

function Write-ClaudeMd($Text) {
    [IO.File]::WriteAllBytes($ClaudeMd, $Latin1.GetBytes($Text))
}
