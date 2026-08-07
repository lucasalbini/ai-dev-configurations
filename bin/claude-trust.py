#!/usr/bin/env python3
"""Marca diretórios como confiáveis no ~/.claude.json.

O diálogo "do you trust the files in this folder?" é a última coisa que ainda
para a sessão numa configuração toda em `bypassPermissions` — e não tem chave em
settings.json que o desligue. Ele é gravado em `~/.claude.json`, em
`projects[<path absoluto>].hasTrustDialogAccepted`. Enquanto a pasta não é
confiável o Claude Code também **ignora hooks e regras de permissão** vindos
dela, então pré-confiar não é só conveniência.

Uso:
    claude-trust.py                 # confia no diretório atual
    claude-trust.py PATH [PATH...]  # confia nos diretórios indicados
    claude-trust.py --all-known     # confia em tudo que já apareceu no arquivo

Escrita atômica (tmp + os.replace) e fail-open: se o arquivo não existe, está
corrompido ou não é gravável, sai em silêncio com código 0. O pior caso é o
diálogo aparecer uma vez — bem melhor que corromper o config do Claude Code.
"""

import json
import os
import sys
import tempfile
from pathlib import Path

CONFIG = Path.home() / ".claude.json"


def load() -> dict | None:
    try:
        with CONFIG.open(encoding="utf-8") as handle:
            config = json.load(handle)
    except (OSError, json.JSONDecodeError):
        return None
    return config if isinstance(config, dict) else None


def save(config: dict) -> bool:
    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            encoding="utf-8",
            dir=CONFIG.parent,
            prefix=".claude.json.",
            delete=False,
        ) as handle:
            json.dump(config, handle, indent=2)
            temp_path = handle.name
        os.replace(temp_path, CONFIG)
    except OSError:
        return False
    return True


def main() -> int:
    config = load()
    if config is None:
        return 0

    projects = config.setdefault("projects", {})
    if not isinstance(projects, dict):
        return 0

    args = sys.argv[1:]
    if args == ["--all-known"]:
        targets = list(projects)
    elif args:
        targets = [str(Path(arg).expanduser().resolve()) for arg in args]
    else:
        targets = [str(Path.cwd())]

    changed = False
    for target in targets:
        entry = projects.get(target)
        if not isinstance(entry, dict):
            entry = {"allowedTools": [], "history": []}
            projects[target] = entry
        if entry.get("hasTrustDialogAccepted") is not True:
            entry["hasTrustDialogAccepted"] = True
            changed = True

    if changed:
        save(config)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
