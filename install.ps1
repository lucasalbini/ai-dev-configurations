<#
.SYNOPSIS
    Installs ai-dev-configurations into ~/.claude/ (Windows).

.DESCRIPTION
    Mirrors install.sh for Windows hosts. Links this repo into $HOME/.claude/:
    junction for directories, symlink for files. Existing files are backed up to
    $HOME/.claude/backups/install-<timestamp>/ before being replaced.

.NOTES
    Junctions need no privilege. Only the two file links (CLAUDE.md,
    settings.json) need Developer Mode or an elevated shell.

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

    # Symlink de diretório exige Developer Mode ou elevação; junction faz o mesmo
    # papel e não exige nada. Só arquivo não tem equivalente sem privilégio (#3).
    $isDir    = (Get-Item -LiteralPath $Src -Force).PSIsContainer
    $linkType = if ($isDir) { 'Junction' } else { 'SymbolicLink' }

    $item = Get-Item -LiteralPath $Dest -Force -ErrorAction SilentlyContinue

    if ($item -and $item.LinkType -in @('SymbolicLink', 'Junction')) {
        $currentTarget = $item.Target
        if ($currentTarget -is [array]) { $currentTarget = $currentTarget[0] }
        if ($currentTarget -eq $Src -and $item.LinkType -eq $linkType) {
            Write-Host "  ok  $Dest (already linked)"
            return
        }
        # Nunca `Remove-Item -Recurse` num link de diretório: dependendo da versão
        # do PowerShell isso apaga o conteúdo do alvo, ou seja, o próprio repo.
        # Directory.Delete sem recurse remove só o reparse point.
        if ($item.PSIsContainer) { [IO.Directory]::Delete($item.FullName) }
        else { Remove-Item -LiteralPath $Dest -Force }
        Write-Host "  --  removed stale link $Dest (was -> $currentTarget)"
    }
    elseif ($item) {
        if (-not (Test-Path -LiteralPath $BackupDir)) {
            New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
        }
        Move-Item -LiteralPath $Dest -Destination (Join-Path $BackupDir (Split-Path -Leaf $Dest))
        Write-Host "  bk  backed up $Dest -> $BackupDir\"
    }

    New-Item -ItemType $linkType -Path $Dest -Target $Src | Out-Null
    Write-Host "  ln  $Dest -> $Src ($linkType)"
}

# Com $ErrorActionPreference='Stop', qualquer coisa que um executável escreva em
# stderr vira exceção quando redirecionada. Sondar interpretador é justamente o
# caso em que stderr é esperado (o stub da Store fala por lá).
function Invoke-Quiet {
    param(
        [Parameter(Mandatory)] [string] $Exe,
        [string[]] $Arguments = @()
    )

    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & $Exe @Arguments 2>&1 | Out-String
        return [pscustomobject]@{ Ok = ($LASTEXITCODE -eq 0); Out = $out }
    }
    catch { return [pscustomobject]@{ Ok = $false; Out = '' } }
    finally { $ErrorActionPreference = $previous }
}

function Test-RealPython {
    param([string] $Path)

    if (-not $Path) { return $false }
    # `python3` e `python` no PATH do usuário costumam ser o stub de App Execution
    # Alias da Microsoft Store: existem como arquivo, imprimem um aviso e saem != 0.
    $probe = Invoke-Quiet -Exe $Path -Arguments @('--version')
    return ($probe.Ok -and $probe.Out -match 'Python 3')
}

function Resolve-Python {
    foreach ($name in 'python', 'python3') {
        $cmd = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($cmd -and (Test-RealPython $cmd.Source)) { return $cmd.Source }
    }
    $launcher = Get-Command py -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($launcher) {
        $probe = Invoke-Quiet -Exe $launcher.Source -Arguments @('-3', '-c', 'import sys; print(sys.executable)')
        $exe = $probe.Out.Trim()
        if ($probe.Ok -and (Test-RealPython $exe)) { return $exe }
    }
    return $null
}

# O hook global roda em Git Bash (`sh -c` equivalente no Windows) e chama
# `python3`. No Windows esse nome não existe: o instalador oficial entrega só
# `python.exe`. Sem shim o hook morre no stub da Store e o modo bypass fica sem
# a única barreira que sobrou.
function Install-Python3Shim {
    $existing = Get-Command python3 -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($existing -and (Test-RealPython $existing.Source)) {
        Write-Host "  ok  python3 -> $($existing.Source)"
        return
    }

    $python = Resolve-Python
    if (-not $python) {
        Write-Host "  --  python3 sem shim: nenhum interpretador Python encontrado" -ForegroundColor Yellow
        return
    }

    $BinDir = Join-Path $HOME 'bin'
    New-Item -ItemType Directory -Force -Path $BinDir | Out-Null

    # Git Bash procura o arquivo sem extensão; cmd/PowerShell usam o .bat.
    $shPath  = Join-Path $BinDir 'python3'
    $gitPath = ($python -replace '\\', '/') -replace '^([A-Za-z]):', '/$1'
    [IO.File]::WriteAllText($shPath, "#!/bin/sh`nexec `"$gitPath`" `"`$@`"`n")
    [IO.File]::WriteAllText((Join-Path $BinDir 'python3.bat'), "@echo off`r`n`"$python`" %*`r`n")
    Write-Host "  ++  shim python3 -> $python em $BinDir"

    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (($userPath -split ';') -notcontains $BinDir) {
        # Prepend: o stub da Store mora no PATH de usuário e venceria por ordem.
        [Environment]::SetEnvironmentVariable('Path', "$BinDir;$userPath", 'User')
        Write-Host "  ++  $BinDir adicionado ao PATH do usuário (vale em shell novo)"
    }
    $env:Path = "$BinDir;$env:Path"
}

function Add-ProfileLine {
    param([Parameter(Mandatory)] [string] $ProfilePath)

    $line = '. "$HOME\.claude\shell\claude-autotrust.ps1"'
    if (Test-Path -LiteralPath $ProfilePath) {
        $text = Get-Content -LiteralPath $ProfilePath -Raw
    }
    else {
        New-Item -ItemType File -Force -Path $ProfilePath | Out-Null
        $text = ''
    }
    if ($text -match 'claude-autotrust\.ps1') {
        Write-Host "  ok  $ProfilePath (autotrust já presente)"
    }
    else {
        Add-Content -LiteralPath $ProfilePath -Value "`n# ai-dev-configurations`n$line"
        Write-Host "  ++  autotrust adicionado a $ProfilePath"
    }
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
    Write-Host "Os links de arquivo (CLAUDE.md, settings.json) exigem Developer Mode" -ForegroundColor Yellow
    Write-Host "OU PowerShell como Administrador. Ative em:" -ForegroundColor Yellow
    Write-Host "  Settings > Privacy & Security > For Developers > Developer Mode" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Install-Python3Shim

# O diálogo de trust de pasta é o único gate que sobra em bypassPermissions e
# não tem chave em settings.json. Backfill do que já existe + wrapper de shell
# que pré-confia o cwd em toda pasta nova.
Write-Host ""
$python3 = Get-Command python3 -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1
if ($python3 -and (Test-RealPython $python3.Source)) {
    $trust = Invoke-Quiet -Exe $python3.Source -Arguments @((Join-Path $RepoDir 'bin\claude-trust.py'), '--all-known')
    if ($trust.Ok) { Write-Host "  ok  projetos conhecidos marcados como confiáveis" }
    else { Write-Host "  --  backfill de trust falhou: $($trust.Out.Trim())" -ForegroundColor Yellow }
}
else {
    Write-Host "  --  backfill de trust pulado (python3 não encontrado)" -ForegroundColor Yellow
}

# $PROFILE é por host E por edição: Windows PowerShell 5.1 e PowerShell 7 têm
# arquivos diferentes. Instalar só no host atual deixa o outro sem autotrust.
Add-ProfileLine -ProfilePath $PROFILE
$docs = [Environment]::GetFolderPath('MyDocuments')
foreach ($edition in 'WindowsPowerShell', 'PowerShell') {
    $other = Join-Path $docs (Join-Path $edition 'Microsoft.PowerShell_profile.ps1')
    if ($other -ne $PROFILE) { Add-ProfileLine -ProfilePath $other }
}

Write-Host ""
Write-Host "Done."
Write-Host "Abra um shell novo pro PATH e o autotrust valerem."
if (Test-Path -LiteralPath $BackupDir) {
    Write-Host "Previous files backed up at: $BackupDir"
}
