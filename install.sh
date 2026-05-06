#!/usr/bin/env bash
#
# Installs ai-dev-configurations into ~/.claude/ via symlinks.
# Existing files are backed up to ~/.claude/backups/install-<timestamp>/ before being replaced.
#
# Usage: ./install.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${HOME}/.claude"
BACKUP_DIR="${CLAUDE_DIR}/backups/install-$(date +%Y%m%d-%H%M%S)"

mkdir -p "${CLAUDE_DIR}"

backup_and_link() {
    local src="$1"
    local dest="$2"

    if [ -L "${dest}" ]; then
        local current_target
        current_target="$(readlink "${dest}")"
        if [ "${current_target}" = "${src}" ]; then
            echo "  ok  ${dest} (already linked)"
            return
        fi
        rm "${dest}"
        echo "  --  removed stale symlink ${dest} (was → ${current_target})"
    elif [ -e "${dest}" ]; then
        mkdir -p "${BACKUP_DIR}"
        mv "${dest}" "${BACKUP_DIR}/$(basename "${dest}")"
        echo "  bk  backed up ${dest} → ${BACKUP_DIR}/"
    fi

    ln -s "${src}" "${dest}"
    echo "  ln  ${dest} -> ${src}"
}

echo "Installing ai-dev-configurations from ${REPO_DIR}"
echo "Target: ${CLAUDE_DIR}"
echo

backup_and_link "${REPO_DIR}/CLAUDE.md"   "${CLAUDE_DIR}/CLAUDE.md"
backup_and_link "${REPO_DIR}/settings.json" "${CLAUDE_DIR}/settings.json"
backup_and_link "${REPO_DIR}/languages"   "${CLAUDE_DIR}/languages"

echo
echo "Done."
if [ -d "${BACKUP_DIR}" ]; then
    echo "Previous files backed up at: ${BACKUP_DIR}"
fi
