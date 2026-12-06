#!/usr/bin/env bash
# Copy the kit's examples into a target repo (for rehearsal or a quick reset).
# Usage: scripts/install-examples.sh /path/to/spring-boot-repo [--with-spec]
# Refuses to overwrite existing files unless FORCE=1.
set -euo pipefail

KIT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:?usage: $0 /path/to/repo [--with-spec]}"
WITH_SPEC="${2:-}"

cd "$TARGET"
git rev-parse --is-inside-work-tree >/dev/null || { echo "Not a git repo: $TARGET"; exit 1; }
BRANCH=$(git branch --show-current)
case "$BRANCH" in main|master|develop) echo "Refusing to install on '$BRANCH'. Switch to a demo branch first."; exit 1;; esac

copy() {  # src dest
  if [[ -e "$2" && "${FORCE:-0}" != "1" ]]; then echo "skip (exists): $2"; return; fi
  mkdir -p "$(dirname "$2")"; cp -R "$1" "$2"; echo "added: $2"
}

copy "$KIT/examples/CLAUDE.md" "CLAUDE.md"
for f in "$KIT"/examples/.claude/rules/*.md;   do copy "$f" ".claude/rules/$(basename "$f")"; done
for d in "$KIT"/examples/.claude/skills/*/;    do copy "${d%/}" ".claude/skills/$(basename "$d")"; done
for f in "$KIT"/examples/.claude/agents/*.md;  do copy "$f" ".claude/agents/$(basename "$f")"; done
for f in "$KIT"/examples/.claude/hooks/*.sh;   do copy "$f" ".claude/hooks/$(basename "$f")"; done
copy "$KIT/examples/.claude/settings.json" ".claude/settings.json"
chmod +x .claude/hooks/*.sh 2>/dev/null || true
[[ "$WITH_SPEC" == "--with-spec" ]] && copy "$KIT/examples/specs/001-order-search" "specs/001-order-search"

command -v jq >/dev/null || echo "WARNING: jq not found; hooks need it."
echo "Done on branch $BRANCH. Review with: git status"
