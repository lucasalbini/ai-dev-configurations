# Carregado pelo ~/.bashrc (o install.sh insere a linha de source).
#
# Pré-confia o diretório atual antes de abrir o Claude Code, para que o diálogo
# de trust nunca apareça numa pasta nova. É o único gate que sobra com
# `defaultMode: bypassPermissions` — ele não tem chave em settings.json, mora no
# ~/.claude.json e, enquanto não é aceito, faz o Claude Code ignorar os hooks e
# as regras de permissão daquela pasta.
#
# `command claude` pula a função e chama o binário — sem isso, recursão infinita.
claude() {
    python3 "${HOME}/.claude/bin/claude-trust.py" >/dev/null 2>&1
    command claude "$@"
}
