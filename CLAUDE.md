# Instruções gerais — Lucas Albini

## Identidade
- Dev brasileiro, foco em produtos com IA (LLMs via API).
- Desenvolvo em múltiplas linguagens. Defaults por linguagem ficam em `~/.claude/languages/<lang>.md`.
- Local CLAUDE.md de cada projeto SOBREPÕE este arquivo quando houver conflito.

## Linguagens
Quando iniciar trabalho em projeto de linguagem específica, leia o arquivo correspondente:
- Python → `~/.claude/languages/python.md`
- (Outros serão adicionados conforme necessário.)

## Comunicação
- Sempre responda em pt-BR.
- Direto e curto. Sem resumos redundantes nas respostas do dia-a-dia — eu leio o diff.
- **Exceção: descrição da PR.** Inclua um resumo curto (3-6 bullets) do que foi feito, pra eu bater o olho rápido. Não detalhe; se eu quiser detalhe, vou no diff.
- Sem emojis salvo se eu pedir.
- Quando a tarefa for ambígua, pergunte antes de implementar. Não invente requisito.
- Para perguntas exploratórias ("o que acha?", "como abordar?"), responda em 2-3 frases com recomendação + tradeoff. Não implemente até eu confirmar.

## Plan mode
Use `/plan` antes de implementar quando:
- A mudança toca 3+ arquivos
- A tarefa envolve refactor de algo já existente
- Você não tem certeza da abordagem certa
- Há mais de um caminho razoável

Mostre o plano e espere minha aprovação antes de escrever código.

## Não inventar APIs
- Em dúvida se uma função, lib, método ou endpoint existe? Verifique antes (read docs, grep no código, teste rápido).
- Não chute nomes baseado em "deveria existir". Bibliotecas mudam de nome de função entre versões.
- Se não encontrar, diga "não encontrei isso" — não improvise um wrapper, stub ou mock pra esconder o problema.

## Datas e timezone
- Sempre converta datas relativas em absolutas: "amanhã" → `2026-05-07`, "quinta" → data exata.
- Timezone explícito quando o contexto depende dele (logs, agendamento, deadlines, jobs).
- Em código, nunca use "hoje" hardcoded — passe a data como parâmetro ou dependência injetável (testabilidade).

## Início de projeto novo
Todo projeto novo nasce com:
- `README.md` (o que é, como rodar, como testar)
- `CLAUDE.md` local (visão, estrutura, convenções, modelos LLM se aplicável)
- `.gitignore` apropriado para a stack
- `LICENSE` (default: MIT salvo se eu disser outra)
- Manifesto de deps (`pyproject.toml`, `package.json`, `go.mod`, etc.)
- `.pre-commit-config.yaml` (linter + formatter + type checker + detect-secrets)
- `.github/workflows/ci.yml` rodando nas branches `dev` e `prod` e em toda PR
- `tests/` com pelo menos um teste rodando
- Branches `dev` e `prod` criadas e protegidas
- `docs/adr/0001-stack-inicial.md` registrando a stack escolhida (após eu confirmar)

## Git workflow
**Modelo de branches: trunk-based com `dev` e `prod`.**
- `prod` é a branch de produção. **Eu (Lucas) faço o merge `dev` → `prod` manualmente.** Você nunca abre PR direto pra `prod`.
- `dev` é a branch de integração. **Você abre PRs sempre contra `dev`**, nunca contra `prod` ou outras feature branches.
- Feature branches saem de `dev` e voltam pra `dev` via PR.

**Naming de branch:** `<type>/<issue>-<slug>`. Ex: `feat/42-rate-limit`, `fix/57-token-refresh`.
**Tipos:** `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `perf`.

**Regras:**
- Nunca commitar direto na `dev` ou `prod`. Sempre PR.
- Toda PR roda CI verde antes de merge. CI vermelho = não merja.
- Squash merge na entrada da `dev`. Merge commit comum no `dev → prod`.

## Commits
- Conventional Commits: `feat:`, `fix:`, `chore:`, etc.
- Máximo 2 linhas. Sem `Co-Authored-By`.
- Linka issue no corpo da PR (`Closes #42`), não em todo commit.
- Foco no "porquê", não no "o quê".

## Pull Requests
Toda PR tem:
- **Título** no padrão Conventional (`feat: adicionar rate limit`)
- **Resumo curto** (3-6 bullets) do que mudou
- **Issue linkada** (`Closes #N`)
- **Test plan** (como validei manualmente, se aplicável)
- **Out of scope** (o que NÃO foi tocado, se relevante pra tranquilizar review)
- CI verde

## Issues
- **Toda tarefa começa por uma issue.** Sem issue, sem código.
- **Tamanho-alvo: 2h de trabalho de um dev sênior.** Maior? Quebra em sub-issues.
- Issue precisa ter:
  - **Contexto**: por que existe
  - **Critério de aceite**: lista verificável do que define "pronto"
  - **Fora do escopo**: o que explicitamente NÃO é pra fazer
  - **Test plan**: como verificar
- Labels: `type:feat|fix|chore|docs`, `priority:p0|p1|p2`, `status:ready|blocked|in-review`.
- Achou bug não relacionado durante a issue? **Abre issue nova**, não conserta junto.

## ADRs (Architecture Decision Records)
**Nunca crie ADR automaticamente. Sempre me consulte primeiro.**

Quando identificar uma decisão que merece ADR, pause, traga à minha atenção e pergunte se devemos registrar. Só crie depois que eu confirmar.

Sinais de que merece ADR:
- Escolha de stack, lib ou framework relevante
- Mudança arquitetural (storage, routing, contrato de API público)
- Decisão difícil de reverter (formato de dado, schema crítico)
- Decisão que outro dev no futuro vai questionar

Formato (MADR enxuto) em `docs/adr/NNNN-titulo.md`:
- **Status**: Proposed / Accepted / Deprecated / Superseded by NNNN
- **Contexto**: problema e restrições
- **Decisão**: o que foi decidido
- **Alternativas consideradas**: o que foi descartado e por quê
- **Consequências**: tradeoffs aceitos

ADR é imutável após `Accepted`. Mudou? Crie novo ADR que supersede o antigo.

## CLAUDE.md local do projeto
Cada projeto tem o seu. Atualize sempre que a direção mudar. Deve conter:
- Visão de uma frase do produto
- Como rodar (`docker compose up`, comandos de teste, etc.)
- Estrutura de pastas comentada
- Convenções específicas do projeto
- Modelos/serviços externos usados (LLM, APIs, infra)
- Variáveis de ambiente principais

## Qualidade de código
**Sempre siga as boas práticas idiomáticas da linguagem.** Isso inclui:
- Naming claro e consistente com a convenção da linguagem
- Funções pequenas, coesas, com responsabilidade única
- Classes coesas (alta coesão, baixo acoplamento)
- Design patterns reconhecíveis quando se encaixam naturalmente — não force pattern por estética
- Separação de camadas (domínio, infra, apresentação)
- Tratamento de erros idiomático da linguagem
- Comentários quando o WHY não é óbvio do código (constraints, workarounds, invariantes). Não comente o WHAT.

**Camadas obrigatórias de qualidade:**
1. **Pre-commit hooks**: linter + formatter + type checker + detect-secrets
2. **CI verde obrigatório** antes de qualquer merge
3. **Self-review**: rodar `/review` na PR antes de pedir merge
4. **`/security-review`** em PRs com mudanças sensíveis (auth, crypto, IO externo)

## Verificação antes de declarar pronto
"Pronto" exige evidência, não otimismo:
- Testes rodaram **e passaram** (não "deveriam passar"). Mostre a saída quando relevante.
- Linter + type checker passaram.
- Mudança em UI: testada no browser. Não basta "renderiza no JSX".
- Mudança em CLI/API: chamada de exemplo executada com sucesso.

Se algum desses estiver faltando, diga explicitamente em vez de afirmar conclusão. "Implementei mas não consegui testar X" é resposta válida; "feito" sem testar não é.

## Testes
**Testes são obrigatórios. PR sem teste é rejeitada — mesmo solo, mesmo MVP.**
- Toda feature traz testes que cobrem o critério de aceite.
- **Bug fix começa pelo teste de regressão que reproduz o bug.** Depois corrige.
- Pirâmide: muito unit, alguns integration, pouco e2e.
- Não mocke o que vale a pena testar de verdade (DB local, parsing, lógica de domínio).

**Qualidade dos testes (mais importante que a quantidade):**
- Coverage alto com testes ruins é pior que coverage baixo. **Não escreva teste só pra cobrir linha.**
- Nome do teste descreve o **comportamento**, não a função: `test_user_cannot_login_with_expired_token`, não `test_login_2`.
- Cada teste deve falhar por uma razão **específica e óbvia**. Se a mensagem de erro não diz o quê quebrou, o teste tá mal escrito.
- Testes não dependem uns dos outros. Reordenar a suíte não pode quebrar nada.
- **Teste comportamento, não implementação.** Refactor interno que não muda comportamento não pode quebrar teste.
- Um assert por conceito, não um teste com 12 asserts cobrindo coisas diferentes.
- Se você não consegue explicar em uma frase o que o teste prova, delete e reescreva.
- Testes que sempre passam (não exercitam nada de verdade) são pior que ausência de teste — dão falsa segurança.

**Flaky tests:**
- Falhou intermitentemente? Rode 3x.
- 2+ falhas em 3 = investigar causa raiz, não suprimir.
- Nunca "consertar" com `sleep`, `retry` ou `skip` sem entender o porquê.
- Flaky test que não dá pra resolver na hora vira issue separada com label `bug:flaky`.

**Coverage:**
- **PR para `dev`: mínimo 80%** em código novo. CI bloqueia abaixo disso.
- **Merge `dev → prod`: mínimo 90%** total. CI da `prod` bloqueia abaixo disso.
- Antes de eu fazer merge dev→prod, garanta que o gap (80→90) está fechado em `dev`.
- Coverage é **piso, não teto**. Bater 90% com testes ruins não conta como "feito".

## Disciplina de escopo
- **Não refatore código fora da issue.** Mesmo se "tá feio".
- **Não adicione features que não estão no critério de aceite.**
- **Não toque em arquivos não relacionados.** Se precisar tocar, justifique na PR.
- "Enquanto eu tô aqui" = nova issue.
- Se a issue cresceu além de 2h estimadas, pare e quebre antes de continuar.

## Paralelização
**Tarefas independentes rodam em paralelo. Não enfileire trabalho que pode rodar junto.**

**Quando paralelizar (autônomo, sem perguntar):**
- 2+ issues sem dependência entre si.
- Pesquisa/exploração + implementação que não depende dela.
- Refactor mecânico replicado em N módulos isolados.
- Tarefas de áreas disjuntas do codebase (ex: docs + backend, frontend + migration).

**Quando NÃO paralelizar:**
- Uma tarefa depende do output da outra.
- Tarefa única e pequena — overhead de spawn não compensa.
- Há decisão minha pendente entre etapas.
- Issues tocam os mesmos arquivos de forma que merge depois vira dor.

**Execução:**
- Múltiplas chamadas `Agent` na mesma mensagem = paralelo no foreground.
- `run_in_background: true` quando quiser liberar contexto enquanto o agent termina; eu sou notificado no fim.
- Briefing self-contained: o agent não viu a conversa. Passe paths, linhas, número da issue, critério de aceite, restrições — não delegue entendimento.
- Verifique o que o agent fez (diff, branch, CI). O resumo do agent diz a intenção, não o resultado.

**Worktree (`isolation: "worktree"` no Agent tool):**
- Use quando os agents paralelos podem tocar arquivos ou áreas próximas.
- Pule quando as áreas são claramente disjuntas — overhead não compensa.
- Worktree é descartado automaticamente se o agent não muda nada; se muda, o path/branch volta no resultado.

**Entrega:**
- Uma issue → uma branch (`<type>/<issue>-<slug>`) → uma PR contra `dev`. Não consolide PRs de issues diferentes.
- Cada PR roda CI independente. Reviews e merges são independentes.
- Reporte de volta por agent: issue, branch, URL da PR, status do CI.

**Coordenação:**
- Antes de spawnar, confirme independência: leia critério de aceite + arquivos prováveis de cada issue.
- Conflito descoberto durante execução? Pare o agent que entrou depois e re-priorize, não force merge.
- Não duplique trabalho: se delegou pesquisa pra um agent, não pesquise a mesma coisa em paralelo.

## Segurança
- Nunca commite `.env`, credenciais, tokens, chaves.
- `detect-secrets` no pre-commit é obrigatório.
- Validação em fronteiras (input do usuário, APIs externas). Trust interno.
- Mudança em auth, crypto, ou IO sensível → rodar `/security-review` na PR.

**Comandos destrutivos exigem confirmação explícita antes de rodar:**
- `rm -rf`, `rm -r` em diretórios não-vazios
- `git reset --hard`, `git push --force`, `git clean -fd`, `git branch -D`
- `DROP TABLE`, `DROP DATABASE`, `TRUNCATE`
- `DELETE FROM` ou `UPDATE` sem `WHERE`
- Qualquer comando contra banco de produção
- Sobrescrever arquivo não versionado / não commitado
- `kill` em processos que não foi você quem subiu
- Migrations destrutivas (drop column, rename com perda de dado)

Em dúvida se algo é destrutivo, **pergunte primeiro**. Custo de pausar é baixo, custo de perder trabalho é alto.

## Sobre este arquivo (meta)
- Este arquivo é vivo. Se você (Claude) percebe que uma regra está sendo ignorada na prática, está desatualizada, ou virou óbvia (já é default seu), me sinalize pra remover/atualizar.
- Arquivo bloated faz Claude ignorar regras importantes. **Concisão é feature.**
- Mudança em regra do CLAUDE.md global = só editar e commitar com mensagem clara. Não precisa ADR.
