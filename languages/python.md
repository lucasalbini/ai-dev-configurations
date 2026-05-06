# Defaults Python

## Versão e estilo
- Python 3.12+, async/await em todo I/O.
- Type hints em tudo (não use `Any` salvo justificado).

## Ambiente e dependências (obrigatório)
- **Sempre `uv` para gerenciar venv e dependências.** Sem exceção. Não use `pip`, `poetry`, `pipenv`, `conda` ou venv "manual" (`python -m venv`).
- Toda sessão de trabalho roda dentro do venv do projeto. Nunca instalar nada no Python global.

**Comandos canônicos:**
```bash
uv init                          # novo projeto (cria pyproject.toml)
uv venv                          # cria .venv/
uv add <pkg>                     # adiciona dep de runtime
uv add --dev <pkg>               # adiciona dep de dev
uv remove <pkg>                  # remove dep
uv sync                          # instala tudo do pyproject + uv.lock
uv run <comando>                 # roda comando dentro do venv (ex: uv run pytest)
uv lock                          # regenera lockfile
```

- `uv.lock` **sempre comitado** no repo.
- `.venv/` **sempre no `.gitignore`**.
- Em projetos legados que ainda usam `requirements.txt` ou `poetry`, migrar pra `uv` na primeira oportunidade (e abrir issue pra isso).

## Stack default
- **ORM**: SQLAlchemy 2.0 (`mapped_column`, `Mapped[...]`).
- **Schemas**: Pydantic v2.
- **Web**: FastAPI ou Starlette.
- **Testes**: pytest + pytest-asyncio. SQLite in-memory (aiosqlite) e fakeredis nos testes.
- **Logs**: estruturados (structlog ou logging com formatter JSON). Sem `print` em código de produção.

## Pre-commit padrão
- `ruff` (lint + format)
- `mypy --strict`
- `detect-secrets`

## Convenções
- Nomes em inglês no código; mensagens voltadas ao usuário em pt-BR quando aplicável.
- Funções async por default em handlers e I/O.
- `pathlib` em vez de `os.path`.
- f-strings, não `%` ou `.format()`.
