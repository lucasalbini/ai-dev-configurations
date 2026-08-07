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

Não existe `settings.local.json` de usuário — `settings.local.json` é só de
projeto. Para abrir mão do bypass numa máquina, ou se edita o `settings.json`
deste repo (vale em todas), ou se põe
`{"permissions": {"defaultMode": "acceptEdits"}}` no
`.claude/settings.local.json` do projeto, que vence o de usuário.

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

### Windows

```powershell
git clone git@github.com:lucasalbini/ai-dev-configurations.git $HOME\ai-dev-configurations
cd $HOME\ai-dev-configurations
.\install.ps1
```

Máquina Windows é uma instalação separada — WSL e Windows têm `~/.claude/`
diferentes, e o `install.sh` rodado no WSL não alcança o PowerShell.

O `install.ps1` faz o mesmo que o `install.sh`, com três diferenças que o
Windows impõe:

- **Junction para diretório, symlink para arquivo.** Symlink de diretório exige
  Developer Mode ou elevação; junction não exige nada. Sobram só `CLAUDE.md` e
  `settings.json` precisando de Developer Mode.
- **Shim de `python3`.** O instalador oficial do Python entrega `python.exe`; o
  nome `python3` no PATH é o stub de App Execution Alias da Microsoft Store, que
  só manda instalar da loja. Como o hook global chama `python3`, o install cria
  `%USERPROFILE%\bin\python3` (para o Git Bash) e `python3.bat` (para
  cmd/PowerShell) e prepende o diretório ao PATH de usuário — na frente do stub.
- **Dois `$PROFILE`.** Windows PowerShell 5.1 e PowerShell 7 têm arquivos de
  profile distintos; o autotrust entra nos dois.

Os hooks rodam em **Git Bash** no Windows (é o shell que o Claude Code usa para
`type: "command"`), então `$HOME/.claude/hooks/...` no `settings.json` funciona
igual ao Linux — desde que o Git para Windows esteja instalado.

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

O escopo de usuário (`~/.claude/settings.json`) é o **mais fraco** da cadeia:
managed > CLI > `.claude/settings.local.json` > `.claude/settings.json` >
usuário. Não existe `settings.local.json` de usuário — quem sobrepõe é sempre um
arquivo dentro do projeto:

- `.claude/settings.local.json` na raiz do projeto — sobrepõe o de usuário e não é versionado
- `CLAUDE.md` local do projeto — sobrepõe as instruções deste repo quando houver conflito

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
