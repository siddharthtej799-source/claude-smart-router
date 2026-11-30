# Removes only files carrying this project's marker, and the marked CLAUDE.md block.
# Usage: .\uninstall.ps1 [-ClaudeDir <path>]
param(
    [string]$ClaudeDir
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

Assert-ClaudeMd

foreach ($rel in $Files) {
    $dest = Join-Path $ClaudeDir $rel
    if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) { continue }
    if (Test-Owned $dest) {
        Backup-File $rel
        Remove-Item -LiteralPath $dest -Force
    }
    else {
        Write-Host "Kept $dest (not installed by this project)."
    }
}
$skillDir = Join-Path $ClaudeDir "skills/smart-router"
if ((Test-Path -LiteralPath $skillDir) -and -not (Get-ChildItem -LiteralPath $skillDir -Force)) {
    Remove-Item -LiteralPath $skillDir -Force
}

$old = Read-ClaudeMd
if (Test-Block $old) {
    Backup-File "CLAUDE.md"
    Write-ClaudeMd (Remove-Block $old)
}

Write-Host "Claude Smart Router removed from $ClaudeDir"
if ($script:BackupDir) { Write-Host "Backups: $script:BackupDir" }
