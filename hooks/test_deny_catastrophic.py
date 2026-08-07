"""Suíte do hook global. Rodar: python3 hooks/test_deny_catastrophic.py

Testa o hook instalado (~/.claude/hooks/), não o do repo — é o que de fato roda
nas sessões. Com os dois em symlink dá no mesmo; se divergirem, o teste denuncia.
"""

import json
import subprocess
import tempfile
from pathlib import Path

HOOK = "/home/lucasalbini/.claude/hooks/deny-catastrophic.py"

BOMB = ":(){ :|" + ":& };:"  # montado em pedaços pra não disparar o hook neste próprio arquivo

DENY = [
    # custa a máquina
    "rm -rf /",
    "sudo rm -rf ~",
    'rm -rf "$HOME"',
    "rm -rf ..",
    "rm -fr ~/",
    "cd /tmp && rm -rf /*",
    BOMB,
    "chmod -R 777 /",
    "chown -R me:me /",
    # destrói dispositivo
    "dd if=/dev/zero of=/dev/sda bs=1M",
    "mkfs.ext4 /dev/sdb1",
    # destrói segredo não versionado
    "rm .env",
    "rm -f web/.env.local",
    "git clean -fdx",
    "git clean -X",
    # reescreve história pública
    "git push --force origin prod",
    "git push -f origin main",
    "git push --force-with-lease origin HEAD:master",
    "git push origin :prod",
    "git push origin --delete main",
    "git branch -D prod",
    "git -C /tmp/repo push --force origin main",
]

PASS = [
    "rm -rf node_modules",
    "rm -rf ~/projects/orion/build",
    "rm .env.example",
    "rm -f .env.docker",
    "git reset --hard origin/dev",
    "git rebase -i origin/dev",
    "git clean -fd",
    "git push --force origin feat/42-rate-limit",
    "git push origin dev",
    "git branch -D feat/42-rate-limit",
    "git branch --list",
    "docker compose down -v",
    "docker system prune -af",
    'grep -r "UPDATE users SET name" src/',
    "psql -c 'DELETE FROM messages'",
    "alembic downgrade -1",
    "kill %1",
    "pkill -f uvicorn",
    "pip uninstall -y foo",
    "npm publish --dry-run",
    "dd if=backup.img of=./restore.img",
    "rm -rf 'unclosed quote",
]

# Force push sem refspec empurra a branch atual — o veredito depende do cwd, não
# do comando. Cada par roda dentro de um repo temporário na branch indicada.
BRANCH_CASES = [
    ("main", "git push --force-with-lease", "DENY"),
    ("prod", "git push -f", "DENY"),
    ("feat/42-rate-limit", "git push --force-with-lease", "PASS"),
]


def run(cmd: str, cwd: str | None = None) -> str:
    out = subprocess.run(
        ["python3", HOOK],
        input=json.dumps({"tool_input": {"command": cmd}}),
        capture_output=True,
        text=True,
        cwd=cwd,
    ).stdout.strip()
    return "DENY" if out else "PASS"


def make_repo(root: Path, branch: str) -> str:
    path = root / branch.replace("/", "-")
    path.mkdir()
    subprocess.run(["git", "init", "-q", "-b", branch, str(path)], check=True)
    return str(path)


fails = 0

for group, expected in ((DENY, "DENY"), (PASS, "PASS")):
    for cmd in group:
        got = run(cmd)
        ok = got == expected
        fails += not ok
        label = cmd if cmd != BOMB else "<fork bomb>"
        print(f"{'ok ' if ok else 'FAIL'}  esperado={expected} obtido={got}  {label}")

with tempfile.TemporaryDirectory() as tmp:
    for branch, cmd, expected in BRANCH_CASES:
        got = run(cmd, cwd=make_repo(Path(tmp), branch))
        ok = got == expected
        fails += not ok
        print(f"{'ok ' if ok else 'FAIL'}  esperado={expected} obtido={got}  [{branch}] {cmd}")

print(f"\n{fails} falha(s)")
raise SystemExit(1 if fails else 0)
