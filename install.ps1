<#
.SYNOPSIS
    Installs ai-dev-configurations into ~/.claude/ via symlinks (Windows).

.DESCRIPTION
    Mirrors install.sh for Windows hosts. Creates symbolic links from this
    repo into $HOME/.claude/. Existing files are backed up to
    $HOME/.claude/backups/install-<timestamp>/ before being replaced.

.NOTES
    Requires either:
      - Developer Mode enabled (Settings > Privacy & Security > For Developers)
      - OR running PowerShell as Administrator

.EXAMPLE
    .\install.ps1
#>

$ErrorActionPreference = 'Stop'

$RepoDir   = Split-Path -Parent $PSCommandPath
$ClaudeDir = Join-Path $HOME '.claude'
$Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupDir = Join-Path $ClaudeDir "backups\install-$Timestamp"

New-Item -ItemType Directory -Force -Path $ClaudeDir | Out-Null

function Backup-And-Link {
    param(
        [Parameter(Mandatory)] [string] $Src,
        [Parameter(Mandatory)] [string] $Dest
    )

    $item = Get-Item -LiteralPath $Dest -Force -ErrorAction SilentlyContinue

    if ($item -and $item.LinkType -eq 'SymbolicLink') {
        $currentTarget = $item.Target
        if ($currentTarget -is [array]) { $currentTarget = $currentTarget[0] }
        if ($currentTarget -eq $Src) {
            Write-Host "  ok  $Dest (already linked)"
            return
        }
        Remove-Item -LiteralPath $Dest -Force
        Write-Host "  --  removed stale symlink $Dest (was -> $currentTarget)"
    }
    elseif ($item) {
        if (-not (Test-Path -LiteralPath $BackupDir)) {
            New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
        }
        Move-Item -LiteralPath $Dest -Destination (Join-Path $BackupDir (Split-Path -Leaf $Dest))
        Write-Host "  bk  backed up $Dest -> $BackupDir\"
    }

    New-Item -ItemType SymbolicLink -Path $Dest -Target $Src | Out-Null
    Write-Host "  ln  $Dest -> $Src"
}

Write-Host "Installing ai-dev-configurations from $RepoDir"
Write-Host "Target: $ClaudeDir"
Write-Host ""

try {
    Backup-And-Link -Src (Join-Path $RepoDir 'CLAUDE.md')     -Dest (Join-Path $ClaudeDir 'CLAUDE.md')
    Backup-And-Link -Src (Join-Path $RepoDir 'settings.json') -Dest (Join-Path $ClaudeDir 'settings.json')
    Backup-And-Link -Src (Join-Path $RepoDir 'languages')     -Dest (Join-Path $ClaudeDir 'languages')
    Backup-And-Link -Src (Join-Path $RepoDir 'hooks')         -Dest (Join-Path $ClaudeDir 'hooks')
    Backup-And-Link -Src (Join-Path $RepoDir 'bin')           -Dest (Join-Path $ClaudeDir 'bin')
    Backup-And-Link -Src (Join-Path $RepoDir 'shell')         -Dest (Join-Path $ClaudeDir 'shell')
}
catch {
    Write-Host ""
    Write-Host "ERROR: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Symlink creation may require Developer Mode OR Administrator." -ForegroundColor Yellow
    Write-Host "Enable Developer Mode at:" -ForegroundColor Yellow
    Write-Host "  Settings > Privacy & Security > For Developers > Developer Mode" -ForegroundColor Yellow
    exit 1
}

# O diálogo de trust de pasta é o único gate que sobra em bypassPermissions e
# não tem chave em settings.json. Backfill do que já existe + wrapper de shell
# que pré-confia o cwd em toda pasta nova.
Write-Host ""
try {
    python3 (Join-Path $RepoDir 'bin\claude-trust.py') --all-known
    Write-Host "  ok  projetos conhecidos marcados como confiáveis"
}
catch {
    Write-Host "  --  backfill de trust pulado (python3 não encontrado)" -ForegroundColor Yellow
}

$SourceLine = '. "$HOME\.claude\shell\claude-autotrust.ps1"'
if (Test-Path -LiteralPath $PROFILE) {
    $profileText = Get-Content -LiteralPath $PROFILE -Raw
}
else {
    New-Item -ItemType File -Force -Path $PROFILE | Out-Null
    $profileText = ''
}
if ($profileText -match 'claude-autotrust\.ps1') {
    Write-Host "  ok  $PROFILE (autotrust já presente)"
}
else {
    Add-Content -LiteralPath $PROFILE -Value "`n# ai-dev-configurations`n$SourceLine"
    Write-Host "  ++  autotrust adicionado a $PROFILE"
}

Write-Host ""
Write-Host "Done."
if (Test-Path -LiteralPath $BackupDir) {
    Write-Host "Previous files backed up at: $BackupDir"
}
