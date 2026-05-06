# ai-dev-configurations

Configuração global do Claude Code do Lucas. Replica instruções gerais, preferências de modelo e defaults por linguagem em qualquer máquina.

## O que tem aqui

| Arquivo | Para onde vai | Função |
|---|---|---|
| `CLAUDE.md` | `~/.claude/CLAUDE.md` | Instruções gerais — auto-carregadas pelo Claude Code em todo projeto |
| `settings.json` | `~/.claude/settings.json` | Preferências globais (modelo, effort level) |
| `languages/` | `~/.claude/languages/` | Defaults por linguagem (lidos sob demanda pelo CLAUDE.md) |

## Instalar em uma máquina nova

```bash
git clone git@github.com:lucasalbini/ai-dev-configurations.git ~/personal/ai-dev-configurations
cd ~/personal/ai-dev-configurations
./install.sh
```

O `install.sh`:
- Cria `~/.claude/` se não existir
- Faz backup de qualquer arquivo já presente em `~/.claude/backups/install-<timestamp>/`
- Cria symlinks de `CLAUDE.md`, `settings.json` e `languages/` apontando pra este repo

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
├── install.sh
└── .gitignore
```
