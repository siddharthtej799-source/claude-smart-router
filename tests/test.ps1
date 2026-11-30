# Install/uninstall tests. Everything happens in a temporary directory.
$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot
$Engine = (Get-Process -Id $PID).Path
$Tmp = Join-Path ([IO.Path]::GetTempPath()) ("csr-" + [guid]::NewGuid().ToString("N"))
$Latin1 = [Text.Encoding]::GetEncoding(28591)
$script:n = 0
$AgentFiles = "agents/quick-worker.md", "agents/standard-worker.md", "agents/deep-reasoner.md", "skills/smart-router/SKILL.md"

function Assert($Condition, $Message) { if (-not $Condition) { throw "FAIL: $Message" } }
function New-Case {
    $script:n++
    $script:Dir = Join-Path $Tmp "case $script:n"
    New-Item -ItemType Directory -Force -Path $script:Dir | Out-Null
    $script:Md = Join-Path $script:Dir "CLAUDE.md"
}
function Invoke-Script($Name, [switch]$Force) {
    $arguments = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$(Join-Path $Root $Name)`"", "-ClaudeDir", "`"$script:Dir`"")
    if ($Force) { $arguments += "-Force" }
    $p = Start-Process -FilePath $Engine -ArgumentList $arguments -Wait -PassThru -NoNewWindow `
        -RedirectStandardOutput (Join-Path $Tmp "out.txt") -RedirectStandardError (Join-Path $Tmp "err.txt")
    return $p.ExitCode -eq 0
}
function Get-Text($Path) { return $Latin1.GetString([IO.File]::ReadAllBytes($Path)) }
function Set-Text($Path, $Text) { [IO.File]::WriteAllBytes($Path, $Latin1.GetBytes($Text)) }
function Get-BlockCount { return [regex]::Matches((Get-Text $script:Md), "BEGIN CLAUDE-SMART-ROUTER").Count }
function Find-Backup($Name, $Text) {
    return Get-ChildItem (Join-Path $script:Dir "backups") -Recurse -Filter $Name | Where-Object { (Get-Text $_.FullName) -ceq $Text }
}

try {
    New-Case
    Assert (Invoke-Script install.ps1) "fresh install"
    foreach ($f in $AgentFiles) {
        Assert ((Get-Text (Join-Path $Dir $f)) -ceq (Get-Text (Join-Path $Root ".claude/$f"))) "$f not installed"
    }
    Assert ((Get-BlockCount) -eq 1) "policy block missing"
    Assert (Invoke-Script install.ps1) "reinstall"
    Assert ((Get-BlockCount) -eq 1) "reinstall duplicated the block"
    Assert (-not (Test-Path (Join-Path $Dir "backups"))) "no-op reinstall made a backup"
    Assert (Invoke-Script uninstall.ps1) "uninstall"
    Assert (-not (Test-Path (Join-Path $Dir "agents/quick-worker.md"))) "agent left behind"
    Assert (-not (Test-Path (Join-Path $Dir "skills/smart-router"))) "skill left behind"
    Assert ((Get-BlockCount) -eq 0) "block left behind"

    New-Case
    Set-Text $Md ""
    Assert (Invoke-Script install.ps1) "install with empty CLAUDE.md"
    Assert (Invoke-Script uninstall.ps1) "uninstall back to empty"
    Assert ((Get-Item $Md).Length -eq 0) "empty CLAUDE.md not restored"

    $bom = "$([char]0xEF)$([char]0xBB)$([char]0xBF)"
    $contents = "# Mine`n`nKeep me.`n", "# Mine`r`n`r`nKeep me.`r`n", "$bom# Caf$([char]0xC3)$([char]0xA9) notes`n"
    foreach ($content in $contents) {
        New-Case
        Set-Text $Md $content
        Assert (Invoke-Script install.ps1) "install over user content"
        Assert (Invoke-Script install.ps1) "reinstall over user content"
        Assert ((Get-BlockCount) -eq 1) "block count over user content"
        Assert (Find-Backup CLAUDE.md $content) "original not backed up"
        Assert (Invoke-Script uninstall.ps1) "uninstall over user content"
        Assert ((Get-Text $Md) -ceq $content) "user content changed"
    }

    New-Case
    Assert (Invoke-Script install.ps1) "install"
    Set-Text $Md ((Get-Text $Md) + "added later`n")
    Assert (Invoke-Script uninstall.ps1) "uninstall"
    Assert ((Get-Text $Md) -ceq "added later`n") "content after the block was lost"

    New-Case
    $q = Join-Path $Dir "agents/quick-worker.md"
    New-Item -ItemType Directory -Path (Split-Path $q) | Out-Null
    Set-Text $q "mine"
    Assert (-not (Invoke-Script install.ps1)) "overwrote a foreign agent without -Force"
    Assert (((Get-Text $q) -ceq "mine") -and -not (Test-Path $Md)) "refused install still changed things"
    Assert (Invoke-Script uninstall.ps1) "uninstall with foreign agent"
    Assert ((Get-Text $q) -ceq "mine") "uninstall removed a foreign agent"
    Assert (Invoke-Script install.ps1 -Force) "forced install"
    Assert (Find-Backup quick-worker.md "mine") "forced install did not back up"

    New-Case
    $broken = "a`n<!-- BEGIN CLAUDE-SMART-ROUTER -->`nb`n"
    Set-Text $Md $broken
    Assert (-not (Invoke-Script install.ps1)) "installed over broken markers"
    Assert (-not (Invoke-Script uninstall.ps1)) "uninstalled over broken markers"
    Assert (((Get-Text $Md) -ceq $broken) -and -not (Test-Path (Join-Path $Dir "agents"))) "broken markers: something changed"

    New-Case
    Assert (Invoke-Script uninstall.ps1) "uninstall with nothing installed"
    Assert (-not (Get-ChildItem $Dir -Force)) "uninstall created files"

    Write-Host "All PowerShell tests passed."
}
finally {
    Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
