# Carregado pelo $PROFILE (o install.ps1 insere a linha de dot-source).
# Equivalente Windows do claude-autotrust.sh — ver os comentários de lá.

function claude {
    python3 "$HOME\.claude\bin\claude-trust.py" 2>$null | Out-Null
    $real = Get-Command claude -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $real) {
        Write-Error 'claude não encontrado no PATH.'
        return
    }
    & $real.Source @args
}
