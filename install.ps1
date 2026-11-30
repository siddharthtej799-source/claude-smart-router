# Usage: .\install.ps1 [-Force] [-ClaudeDir <path>]
# Installs into -ClaudeDir, else $env:CLAUDE_CONFIG_DIR, else ~\.claude.
param(
    [string]$ClaudeDir,
    [switch]$Force
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")
$Source = Join-Path $PSScriptRoot ".claude"

# Check everything before changing anything.
Assert-ClaudeMd
foreach ($rel in $Files) {
    $dest = Join-Path $ClaudeDir $rel
    if ((Test-Path -LiteralPath $dest) -and -not $Force -and -not (Test-Owned $dest) -and -not (Test-SameFile (Join-Path $Source $rel) $dest)) {
        throw "$dest exists and was not installed by this project. Nothing was changed. Re-run with -Force to back it up and replace it."
    }
}

foreach ($rel in $Files) {
    $from = Join-Path $Source $rel
    $dest = Join-Path $ClaudeDir $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    if ((Test-Path -LiteralPath $dest) -and -not (Test-SameFile $from $dest)) { Backup-File $rel }
    Copy-Item -LiteralPath $from -Destination $dest -Force
}

$old = Read-ClaudeMd
$eol = "`n"
if ($old.Contains("`r`n")) { $eol = "`r`n" }
$new = Remove-Block $old
if ($new.Length -gt 0) {
    if (-not $new.EndsWith("`n")) { $new += $eol }
    $new += $eol
}
$policy = $Latin1.GetString([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "policy.md")))
$new += ($policy.Replace("`r`n", "`n").TrimEnd("`n") + "`n").Replace("`n", $eol)
if ($new -cne $old) {
    if (Test-Path -LiteralPath $ClaudeMd) { Backup-File "CLAUDE.md" }
    Write-ClaudeMd $new
}

Write-Host "Claude Smart Router installed in $ClaudeDir"
if ($script:BackupDir) { Write-Host "Backups: $script:BackupDir" }
Write-Host "Start a new Claude Code session, then try: /smart-router <your task>"
