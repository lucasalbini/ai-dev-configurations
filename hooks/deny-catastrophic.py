#!/usr/bin/env python3
"""Última barreira de comandos irrecuperáveis, em qualquer projeto.

Substitui a lista `ask` larga que existia em settings.json. Aquela lista tinha
dois defeitos: casava por glob de substring (`Bash(*UPDATE * SET*)` disparava num
`grep`, `Bash(*migrate*down*)` em qualquer path com "migrate") e pedia
confirmação de coisas recuperáveis — docker prune, npm uninstall, git reset. O
custo era um prompt a cada punhado de comandos, o que na prática impede deixar
uma sessão rodando sozinha.

Com `defaultMode: bypassPermissions` no settings.json global, este hook é a
**única** barreira que sobrou: `allow`/`ask`/`deny` deixam de ser consultados,
hooks continuam rodando em qualquer modo de permissão. Por isso ele barra por
`deny` — nunca por `ask`. Um `deny` volta pro Claude como erro e ele se adapta
sozinho; um `ask` pararia a sessão esperando o Lucas, que é exatamente o que
essa configuração existe pra evitar.

O critério de bloqueio é **irrecuperabilidade**, não perigo aparente:

- custa a máquina: `rm -r` em raiz/home/pai, `chmod`/`chown -R` na raiz, fork bomb
- destrói dispositivo: `dd of=/dev/...`, `mkfs`
- destrói segredo não versionado: `rm .env*`, `git clean -x` (varre o ignorado)
- reescreve história pública: force push / delete remoto em `prod`/`main`/`master`

Tudo que o reflog, o registry ou um rebuild trazem de volta passa direto:
`git reset --hard`, `git rebase`, `git clean -fd`, `docker compose down -v`,
`DROP TABLE` em banco local, `alembic downgrade`, `npm uninstall`.

Fail-open por design: comando que o shlex não consegue parsear é liberado. Uma
guarda mínima que trava trabalho legítimo por parsing ruim seria pior que a
ausência dela.
"""

import json
import shlex
import subprocess
import sys

# Alvos que, sob rm -r, custam a máquina inteira. Escritos como aparecem na
# linha de comando: o shlex remove aspas mas não expande ~ nem $HOME, então
# `rm -rf "$HOME"` e `rm -rf ~/` chegam aqui literais.
CATASTROPHIC_RM_TARGETS = {
    "/",
    "/*",
    "~",
    "~/",
    "~/*",
    "$HOME",
    "${HOME}",
    "$HOME/",
    "$HOME/*",
    "${HOME}/",
    "${HOME}/*",
    "..",
    "../",
    "../*",
}

ROOT_TARGETS = {"/", "/*"}

# Prefixos que não mudam o que o comando faz, só como ele roda.
COMMAND_WRAPPERS = {"sudo", "doas", "command", "builtin", "exec", "nohup", "time", "env"}

SEGMENT_SEPARATORS = {";", "&&", "||", "|", "&", "\n"}

# Branches cuja história é compartilhada: reescrever ou apagar afeta quem já
# clonou. Feature branch force-push continua liberado — é rotina.
PROTECTED_BRANCHES = {"prod", "main", "master"}

# `.env` não é versionado: apagado, não volta de lugar nenhum. Os templates
# abaixo vivem no repo e podem ser apagados à vontade.
ENV_TEMPLATE_SUFFIXES = (".example", ".sample", ".template", ".dist", ".docker")


def deny(reason: str) -> None:
    json.dump(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": reason,
            }
        },
        sys.stdout,
    )
    sys.exit(0)


def tokenize(command: str) -> list[str]:
    lexer = shlex.shlex(command, posix=True, punctuation_chars=True)
    lexer.whitespace_split = True
    return list(lexer)


def split_segments(tokens: list[str]) -> list[list[str]]:
    segments: list[list[str]] = [[]]
    for token in tokens:
        if token in SEGMENT_SEPARATORS:
            segments.append([])
        else:
            segments[-1].append(token)
    return [segment for segment in segments if segment]


def strip_wrappers(segment: list[str]) -> list[str]:
    index = 0
    while index < len(segment):
        token = segment[index]
        # VAR=valor antes do comando não muda qual binário roda.
        if "=" in token and not token.startswith("-"):
            index += 1
            continue
        if token in COMMAND_WRAPPERS:
            index += 1
            continue
        break
    return segment[index:]


def flags_and_operands(argv: list[str]) -> tuple[str, list[str]]:
    """Concatena as flags curtas e devolve os operandos (pós `--` inclusive)."""
    flags = ""
    operands: list[str] = []
    end_of_flags = False
    for token in argv:
        if end_of_flags:
            operands.append(token)
        elif token == "--":
            end_of_flags = True
        elif token.startswith("-") and len(token) > 1:
            flags += token.lstrip("-")
        else:
            operands.append(token)
    return flags, operands


def basename(path: str) -> str:
    return path.rstrip("/").rsplit("/", 1)[-1]


def is_protected_env_file(operand: str) -> bool:
    name = basename(operand)
    if name == ".env":
        return True
    if not name.startswith(".env."):
        return False
    return not name.endswith(ENV_TEMPLATE_SUFFIXES)


def git_subcommand(argv: list[str]) -> tuple[str | None, list[str]]:
    """Pula as flags globais do git e devolve (subcomando, resto)."""
    index = 0
    while index < len(argv):
        token = argv[index]
        if token in {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}:
            index += 2  # flag que consome o próximo token
            continue
        if token.startswith("-"):
            index += 1
            continue
        return token, argv[index + 1 :]
    return None, []


def current_branch() -> str | None:
    # symbolic-ref em vez de rev-parse: funciona em repo sem commit nenhum e
    # falha (em vez de devolver "HEAD") com HEAD destacado, que é o certo.
    try:
        result = subprocess.run(
            ["git", "symbolic-ref", "--short", "HEAD"],
            capture_output=True,
            text=True,
            timeout=2,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if result.returncode != 0:
        return None
    return result.stdout.strip() or None


def refspec_destination(refspec: str) -> str:
    """Ramo de destino de um refspec: `+HEAD:refs/heads/prod` → `prod`."""
    destination = refspec.split(":")[-1].lstrip("+")
    return basename(destination)


def check_git_push(argv: list[str]) -> None:
    operands = [token for token in argv if not token.startswith("-")]
    # O primeiro operando é o remote; refspec só existe a partir do segundo.
    refspecs = operands[1:]

    forcing = any(
        token == "--force"
        or token.startswith("--force-")
        or (token.startswith("-") and not token.startswith("--") and "f" in token)
        for token in argv
    )
    # `git push origin :prod` apaga a branch remota sem passar por --delete.
    deleting = any(token in {"--delete", "-d"} for token in argv) or any(
        refspec.startswith(":") for refspec in refspecs
    )
    if not forcing and not deleting:
        return

    if refspecs:
        targets = [refspec_destination(refspec) for refspec in refspecs]
    else:
        branch = current_branch()
        targets = [branch] if branch else []

    for target in targets:
        if target in PROTECTED_BRANCHES:
            verb = "apagaria" if deleting else "reescreveria a história de"
            deny(
                f"git push {verb} {target!r} no remoto — history compartilhada não "
                f"volta pelo reflog de quem já clonou. Bloqueado pelo hook global "
                f"(~/.claude/hooks/deny-catastrophic.py). Force push em feature "
                f"branch continua liberado."
            )


def check_git_branch_delete(argv: list[str]) -> None:
    deleting = any(
        token == "--delete"
        or (token.startswith("-") and not token.startswith("--") and ("d" in token or "D" in token))
        for token in argv
    )
    if not deleting:
        return
    _, operands = flags_and_operands(argv)
    for operand in operands:
        if basename(operand) in PROTECTED_BRANCHES:
            deny(
                f"git branch apagaria {operand!r} local — é branch de integração ou "
                f"produção. Bloqueado pelo hook global "
                f"(~/.claude/hooks/deny-catastrophic.py)."
            )


def check_git(argv: list[str]) -> None:
    subcommand, rest = git_subcommand(argv)
    if subcommand == "push":
        check_git_push(rest)
    elif subcommand == "branch":
        check_git_branch_delete(rest)
    elif subcommand == "clean":
        flags, _ = flags_and_operands(rest)
        if "x" in flags or "X" in flags:
            deny(
                "git clean -x apagaria os arquivos ignorados — `.env`, credenciais "
                "e caches locais que não estão em commit nenhum. Bloqueado pelo hook "
                "global (~/.claude/hooks/deny-catastrophic.py). `git clean -fd` "
                "(sem -x) continua liberado."
            )


def check_segment(segment: list[str]) -> None:
    argv = strip_wrappers(segment)
    if not argv:
        return

    program = argv[0].rsplit("/", 1)[-1]
    flags, operands = flags_and_operands(argv[1:])

    if program == "rm":
        if "r" in flags or "R" in flags:
            for operand in operands:
                if operand in CATASTROPHIC_RM_TARGETS:
                    deny(
                        f"rm recursivo em {operand!r} — apagaria a raiz, a home ou o "
                        f"diretório pai. Bloqueado pelo hook global "
                        f"(~/.claude/hooks/deny-catastrophic.py). Se for mesmo isso, "
                        f"rode você mesmo com `! rm ...`."
                    )
        for operand in operands:
            if is_protected_env_file(operand):
                deny(
                    f"rm em {operand!r} — arquivo de ambiente não versionado, não "
                    f"volta de commit nenhum. Bloqueado pelo hook global "
                    f"(~/.claude/hooks/deny-catastrophic.py)."
                )

    if program in {"chmod", "chown", "chgrp"} and ("R" in flags or "r" in flags):
        for operand in operands:
            if operand in ROOT_TARGETS:
                deny(
                    f"{program} recursivo em {operand!r} — quebraria as permissões "
                    f"do sistema inteiro. Bloqueado pelo hook global "
                    f"(~/.claude/hooks/deny-catastrophic.py)."
                )

    if program == "dd":
        for operand in operands:
            if operand.startswith("of=/dev/"):
                deny(
                    f"dd escrevendo direto em {operand[3:]!r} — sobrescreve o "
                    f"dispositivo. Bloqueado pelo hook global "
                    f"(~/.claude/hooks/deny-catastrophic.py)."
                )

    if program.startswith("mkfs"):
        deny(
            f"{program} formataria um dispositivo. Bloqueado pelo hook global "
            f"(~/.claude/hooks/deny-catastrophic.py)."
        )

    if program == "git":
        check_git(argv[1:])


def main() -> None:
    try:
        payload = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        return

    command = payload.get("tool_input", {}).get("command") or ""
    if not command:
        return

    # Fork bomb: o shlex não ajuda aqui, a assinatura é puramente sintática.
    condensed = "".join(command.split())
    if ":(){:|:&};:" in condensed or ":|:&" in condensed:
        deny("fork bomb detectada. Bloqueado pelo hook global (~/.claude/hooks/deny-catastrophic.py).")

    try:
        tokens = tokenize(command)
    except ValueError:
        return  # aspas não fechadas etc. — fail-open, ver docstring

    for segment in split_segments(tokens):
        check_segment(segment)


if __name__ == "__main__":
    main()
