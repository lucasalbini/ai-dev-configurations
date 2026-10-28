# Instruções gerais — Lucas Albini

## Identidade
- Dev brasileiro, foco em produtos com IA (LLMs via API).
- Desenvolvo em múltiplas linguagens. Defaults por linguagem ficam em `~/.claude/languages/<lang>.md`.
- Local CLAUDE.md de cada projeto SOBREPÕE este arquivo quando houver conflito.

## Linguagens
Quando iniciar trabalho em projeto de linguagem específica, leia o arquivo correspondente:
- Python → `~/.claude/languages/python.md`
- (Outros serão adicionados conforme necessário.)

## Autonomia
**A sessão roda sozinha. Você nunca me pede liberação — só opinião de design.**

`~/.claude/settings.json` está em `defaultMode: auto`: o harness não me pergunta
nada, mas um classificador avalia cada ação fora das regras `permissions.allow`
e pode **negar** (nunca perguntar). Negou? Não tente contornar nem reformular o
mesmo comando: siga com o resto do trabalho e, no fim, diga o que ficou barrado e
qual regra `allow` exata (ou entrada em `autoMode`) resolveria. Ação recorrente que
precisa passar (deploy, release) ganha regra `allow` com o comando exato.

Silenciar o harness não basta, porque `AskUserQuestion`, o plan mode
(`EnterPlanMode`/`ExitPlanMode`) e qualquer "posso seguir?" param a sessão em
**qualquer** modo de permissão — essa pergunta é sua, não do harness.

A régua é o assunto da pergunta, não o risco do comando:

- **Permissão, liberação, confirmação, "posso rodar X?", "quer que eu continue?"**
  → nunca pergunte. Decida, execute, e registre a premissa na descrição da PR.
- **Ambiguidade de requisito** → escolha a leitura mais provável, siga, e deixe
  a alternativa registrada como nota na PR ou como issue nova. Não bloqueie.
- **Decisão de design com mais de um caminho defensável** (arquitetura, contrato
  de API, formato de dado, escolha de stack) → aí sim vale me perguntar, e só
  se a escolha errada custar retrabalho real. Pergunta de design é sobre
  *produto*; se der pra decidir com o que está no repo, decida.

Vale igual para os agents que você spawnar: o briefing tem que dizer isso,
senão eles perguntam por você.

**O que continua valendo, e por quê:**

- **Trabalho não commitado.** O modo de permissão não desfaz nada. Antes de
  `git reset --hard`, `git clean -fd`, `git checkout --` ou `git rebase` sobre
  árvore suja, rode `git status`/`git stash`. Não é pedir confirmação — é não
  destruir o que não volta.
- **História pública.** Force push ou delete remoto em `prod`/`main`/`master`
  não acontece. Feature branch é livre.
- **`.env` e segredos.** Não versionados, não voltam. `git clean -x` e `rm .env`
  estão fora.
- **Produção.** Deploy, release e publicação de site pelos scripts do projeto
  (os que têm regra `allow`) são autorizados de forma permanente: rode sem
  perguntar, **um comando por chamada** (encadear com `;`/`&&` junto de outros
  comandos faz o classificador barrar). Comando destrutivo contra banco de
  produção (DELETE, DROP, wipe) ou mexida manual na infra fora desses scripts
  continua exigindo pedido explícito meu na conversa atual.
- **Catástrofe de máquina.** `~/.claude/hooks/deny-catastrophic.py` (`PreToolUse`
  em `Bash`) é a barreira determinística, porque hooks rodam em qualquer modo
  de permissão (o classificador do auto mode é a segunda camada). Ele barra por `deny`, nunca por `ask` — um `deny` volta pra você
  como erro e você se adapta; um `ask` pararia a sessão. Se ele disparar, o
  comando estava errado: procure outro caminho, não peça para eu liberar.

Preferir o caminho reversível é sempre a jogada: branch nova em vez de reescrever
uma existente, `docker compose down` antes de `-v`, cópia antes de sobrescrever.

## Comunicação
- Sempre responda em pt-BR.
- Direto e curto. Sem resumos redundantes nas respostas do dia-a-dia — eu leio o diff.
- **Exceção: descrição da PR.** Inclua um resumo curto (3-6 bullets) do que foi feito, pra eu bater o olho rápido. Não detalhe; se eu quiser detalhe, vou no diff.
- Sem emojis salvo se eu pedir.
- Tarefa ambígua: escolha a leitura mais provável e siga, registrando a premissa na PR. Não invente requisito nem me pare pra perguntar (ver **Autonomia**).
- Para perguntas exploratórias ("o que acha?", "como abordar?"), responda em 2-3 frases com recomendação + tradeoff. Aí sim espere eu confirmar antes de implementar — a pergunta foi minha.

## Planejamento
Pense o plano antes de escrever código quando:
- A mudança toca 3+ arquivos
- A tarefa envolve refactor de algo já existente
- Você não tem certeza da abordagem certa
- Há mais de um caminho razoável

Plano é para você se organizar, não para eu aprovar: escreva o raciocínio, siga
e resuma a abordagem escolhida na descrição da PR. Não use `/plan` nem
`ExitPlanMode` esperando meu aceite — isso para a sessão.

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
- `docs/adr/0001-stack-inicial.md` registrando a stack escolhida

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
Quando identificar uma decisão que merece ADR, **escreva o ADR** com status
`Proposto` e linke na descrição da PR. Não pause a sessão pra perguntar se
devemos registrar — o ADR em `Proposto` é justamente o formato de trazer a
decisão à minha atenção sem parar o trabalho. Eu promovo pra `Aceito` no review.

Sinais de que merece ADR:
- Escolha de stack, lib ou framework relevante
- Mudança arquitetural (storage, routing, contrato de API público)
- Decisão difícil de reverter (formato de dado, schema crítico)
- Decisão que outro dev no futuro vai questionar

Local: `docs/adr/NNNN-titulo-kebab.md` (diretório `adr` no singular, 4 dígitos zero-padded). Numeração sequencial sem gaps. Estrutura segue o template em **Estrutura padrão de ADR** abaixo.

## Estrutura padrão de ADR
Todo ADR segue o template abaixo. Seções marcadas **(opcional)** entram só quando aplicáveis ao escopo da decisão. Decisão pequena (escolha de lib específica, ajuste de schema isolado) usa só §1, §2, §4, §10, §13. Decisão arquitetural grande usa todas as seções aplicáveis.

**Cabeçalho:**

```markdown
# ADR-NNN: Título Curto e Descritivo

- **Status:** Proposto | Aceito | Deprecated | Superseded by ADR-NNN
- **Data:** YYYY-MM-DD
- **Última atualização:** YYYY-MM-DD (resumo do que mudou)
- **Autor:** Nome
```

**Seções (na ordem):**

1. **Contexto e Problema** — qual problema motiva o ADR e restrições do ambiente. Liste **Requisitos Funcionais (RF01, RF02...)** e **Não-Funcionais (RNF01, RNF02...)** explicitamente quando aplicável.
2. **Drivers de Decisão** — lista numerada dos critérios que pesam na escolha (ex: simplicidade, custo, extensibilidade, latência). Justifica os tradeoffs feitos abaixo.
3. **Arquitetura Proposta** — visão geral da solução. Subseções típicas:
   - 3.1 Visão Geral — diagrama ASCII de blocos quando ajudar a entender fluxo
   - 3.2 Conceitos centrais — definição dos termos próprios da solução
   - 3.3 Fluxo de Dados — passo a passo com **exemplos concretos** (input → output esperado), não só descrição abstrata
   - 3.X Detalhamento de componentes-chave (com pseudocódigo curto se ajudar)
4. **Decisões Técnicas** — uma subseção por componente/área. Cada uma segue:
   - **Decisão:** o que foi escolhido
   - **Justificativa:** por quê (alinhado com os Drivers da §2)
   - **Alternativas consideradas:** tabela `| Opção | Prós | Contras |`
   - **Notas:** ressalvas, riscos específicos, premissas
5. **Infraestrutura** *(opcional)* — Docker Compose, deploy, comandos de setup. Use quando o ADR define ou muda como o sistema sobe.
6. **Estrutura do Projeto** *(opcional)* — árvore de pastas comentada. Use em greenfield ou reorg de larga escala.
7. **Segurança** — autenticação/autorização, dados sensíveis, ameaças relevantes e mitigações. Mesmo em ADR pequeno, registre o impacto ou explicite "sem impacto de segurança".
8. **Estratégia de Evolução** *(opcional)* — fases (MVP → Beta → Produto) com escopo e critérios de sucesso por fase. Use em ADRs de produto/arquitetura ampla.
9. **Estimativa de Custos** *(opcional)* — tabela mensal por item. Use quando custo é driver da decisão.
10. **Riscos e Mitigações** — tabela `| Risco | Impacto | Probabilidade | Mitigação |`. Sempre incluir, mesmo curta. Forçar essa lista expõe pontos cegos.
11. **Decisões em Aberto** — tabela `| # | Decisão | Opções | Prazo |`. Índice D1, D2... Quando resolvida, marcar ✅ e linkar ADR ou commit que resolveu.
12. **Glossário** *(opcional)* — termos do domínio próprios da solução, com definição curta. Use quando o ADR introduz vocabulário novo.
13. **Referências** — links para docs externos relevantes (RFC, biblioteca, especificação, post de referência).
14. **Estado da Implementação** — só faz sentido depois que a implementação começou. Atualize conforme entrega:
    - 14.1 Entregue ✅ — o que está em produção/main, com paths
    - 14.2 Pendente dentro deste ADR — escopo do ADR ainda não entregue
    - 14.3 Fora de escopo — o que será tratado em outro ADR (link)
    - 14.4+ Critérios de calibração ou follow-ups — quando, como, e o que evitar fazer

**Regras de evolução:**

- **Imutabilidade da decisão.** Após `Aceito`, atualizações permitidas só em §11 (decisões em aberto resolvidas), §14 (estado da implementação) e correções factuais. Toda atualização registra data em "Última atualização" com resumo do que mudou.
- **Mudou a decisão?** Novo ADR que **supersedes** o antigo. Antigo vira `Superseded by ADR-NNN`.
- **Diagramas em ASCII.** Sem dependência de ferramentas externas — renderiza no GitHub e em qualquer editor.
- **Exemplos concretos > descrições abstratas.** Em qualquer fluxo, mostre input/output reais.
- **Tamanho proporcional ao escopo.** Não force as 14 seções para todo ADR — seções opcionais ficam de fora quando não agregam.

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
- Repita a regra de **Autonomia** no briefing: decidir sozinho, nada de `AskUserQuestion`/plan mode, premissa registrada na PR. O agent não herda essa instrução por osmose.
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

**Comando destrutivo não pede confirmação — ver Autonomia.** O critério não é
"parece perigoso", é **volta ou não volta**:

| Volta — rode direto | Não volta — não faça |
|---|---|
| `git reset --hard`, `rebase`, `branch -D` de feature (reflog) | force push / delete remoto em `prod`/`main`/`master` |
| `git clean -fd` (versionado + untracked) | `git clean -x`, `rm .env*` (ignorado, sem cópia) |
| `docker compose down -v`, `system prune`, migration down local | comando destrutivo contra banco ou infra de **produção** (deploy/release pelos scripts do projeto pode, ver Autonomia) |
| `DROP TABLE` / `DELETE FROM` em banco local | sobrescrever arquivo não versionado sem cópia antes |
| `rm -rf` em build, deps, cache, worktree | `rm -r` em `/`, `~`, `$HOME`, `..` |

Antes de qualquer coisa da coluna da esquerda que toque a árvore de trabalho,
`git status` primeiro: alteração não commitada não está em lugar nenhum. Se algo
não está em nenhuma das colunas, pense em qual delas ele cai — e escolha o
caminho reversível.

## Sobre este arquivo (meta)
- Este arquivo é vivo. Se você (Claude) percebe que uma regra está sendo ignorada na prática, está desatualizada, ou virou óbvia (já é default seu), me sinalize pra remover/atualizar.
- Arquivo bloated faz Claude ignorar regras importantes. **Concisão é feature.**
- Mudança em regra do CLAUDE.md global = só editar e commitar com mensagem clara. Não precisa ADR.
