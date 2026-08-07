# ai-dev-configurations

Configuração global do Claude Code do Lucas. Replica instruções gerais, preferências de modelo e defaults por linguagem em qualquer máquina.

## O que tem aqui

| Arquivo | Para onde vai | Função |
|---|---|---|
| `CLAUDE.md` | `~/.claude/CLAUDE.md` | Instruções gerais — auto-carregadas pelo Claude Code em todo projeto |
| `settings.json` | `~/.claude/settings.json` | Preferências globais (permissões, effort level, TUI) |
| `languages/` | `~/.claude/languages/` | Defaults por linguagem (lidos sob demanda pelo CLAUDE.md) |
| `hooks/` | `~/.claude/hooks/` | `PreToolUse` que barra comando irrecuperável — única barreira em `bypassPermissions` |
| `bin/` | `~/.claude/bin/` | `claude-trust.py`, que pré-aceita o diálogo de trust de pasta |
| `shell/` | `~/.claude/shell/` | Wrapper de shell que roda o `claude-trust.py` antes de abrir o Claude Code |

## Sessão sem interrupção

A configuração é feita pra rodar do começo ao fim sem nenhum clique. Quatro
camadas, porque nenhuma sozinha resolve:

1. **`permissions.defaultMode: bypassPermissions`** — o harness não pede
   permissão pra tool nenhuma. `skipDangerousModePermissionPrompt`,
   `skipAutoPermissionPrompt`, `skipWorkflowUsageWarning` e
   `enableAllProjectMcpServers` matam os diálogos de opt-in que sobrariam.
2. **Seção "Autonomia" do `CLAUDE.md`** — `bypassPermissions` só cala o harness.
   `AskUserQuestion` e o plan mode param a sessão em qualquer modo, porque a
   pergunta é do modelo. A regra: pergunta de *permissão* nunca, pergunta de
   *design* pode.
3. **`hooks/deny-catastrophic.py`** — com o `allow`/`ask`/`deny` fora de jogo,
   este hook é o que sobra (hooks rodam em qualquer modo). Barra por `deny`, não
   por `ask`: um `deny` volta pro Claude como erro e ele se adapta; um `ask`
   pararia a sessão. Critério é irrecuperabilidade, não perigo aparente — `git
   reset --hard` passa, force push em `prod` não. Testes: `python3
   hooks/test_deny_catastrophic.py`.
4. **Autotrust** — o diálogo "do you trust the files in this folder?" não tem
   chave em settings.json, mora no `~/.claude.json` e, enquanto não é aceito,
   faz o Claude Code **ignorar os hooks e as regras de permissão** daquela
   pasta. O `install.sh` faz backfill dos projetos conhecidos e instala um
   wrapper de shell que pré-confia o `cwd` a cada `claude`.

Para desativar em uma máquina, `~/.claude/settings.local.json` com
`{"permissions": {"defaultMode": "acceptEdits"}}` — settings.local vence.

## Instalar em uma máquina nova

```bash
git clone git@github.com:lucasalbini/ai-dev-configurations.git ~/personal/ai-dev-configurations
cd ~/personal/ai-dev-configurations
./install.sh
```

O `install.sh`:
- Cria `~/.claude/` se não existir
- Faz backup de qualquer arquivo já presente em `~/.claude/backups/install-<timestamp>/`
- Cria symlinks de `CLAUDE.md`, `settings.json`, `languages/`, `hooks/`, `bin/` e `shell/` apontando pra este repo
- Marca os projetos já conhecidos como confiáveis no `~/.claude.json`
- Adiciona uma linha ao `~/.bashrc` (e `~/.zshrc`, se existir) carregando o wrapper de autotrust — idempotente, roda de novo sem duplicar

Depois do install, abra um shell novo (ou `source ~/.bashrc`) pro wrapper valer.

Depois disso, qualquer `git pull` neste repo já reflete na máquina sem precisar reinstalar.

## Atualizar

```bash
cd ~/personal/ai-dev-configurations
git pull
```

Como tudo é symlink, as mudanças entram em vigor na próxima sessão do Claude Code.

## Adicionar uma nova linguagem

1. Criar `languages/<linguagem>.md` com os defaults
2. Adicionar referência na seção "Linguagens" do `CLAUDE.md`
3. `git add` + commit + push

Exemplo (Go):
```bash
# criar languages/go.md
# editar CLAUDE.md → adicionar linha "- Go → ~/.claude/languages/go.md"
git add languages/go.md CLAUDE.md
git commit -m "feat: adiciona defaults para Go"
```

Como `languages/` já é symlink no `~/.claude/`, o novo arquivo aparece automaticamente.

## Branch protection (configurar no GitHub uma vez)

Este repo segue o mesmo modelo `dev` + `prod` que está descrito no `CLAUDE.md`. Configurar em **Settings → Branches → Branch protection rules**:

### `prod`
- ☑ Require a pull request before merging
  - ☑ Require approvals (1)
  - ☑ Dismiss stale pull request approvals when new commits are pushed
- ☑ Require status checks to pass before merging
  - ☑ Require branches to be up to date before merging
- ☑ Require conversation resolution before merging
- ☑ Do not allow bypassing the above settings
- ☐ Allow force pushes (deixar desmarcado)
- ☐ Allow deletions (deixar desmarcado)

### `dev`
- ☑ Require a pull request before merging
- ☑ Require status checks to pass before merging
- ☐ Allow force pushes (deixar desmarcado)
- ☐ Allow deletions (deixar desmarcado)

Para projetos novos, replicar essa mesma configuração nas duas branches.

## Customização por máquina (sem versionar)

Se em uma máquina específica você quiser sobrepor algo sem afetar o repo:

- `~/.claude/settings.local.json` — sobrepõe `settings.json` (não versionado pelo Claude Code)
- `~/.claude/CLAUDE.local.md` — instruções extras locais (criar à mão se quiser)

Esses arquivos estão no `.gitignore` deste repo por segurança, caso você por engano os coloque aqui dentro.

## Estrutura

```
ai-dev-configurations/
├── README.md
├── CLAUDE.md
├── settings.json
├── languages/
│   └── python.md
├── hooks/
│   ├── deny-catastrophic.py
│   └── test_deny_catastrophic.py
├── bin/
│   └── claude-trust.py
├── shell/
│   ├── claude-autotrust.sh
│   └── claude-autotrust.ps1
├── install.sh
├── install.ps1
└── .gitignore
```
