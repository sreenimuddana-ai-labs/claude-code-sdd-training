#!/usr/bin/env bash
# PreToolUse hook (matcher: Edit|Write).
# Blocks edits to files that must never be changed by Claude. Exit code 2 = block;
# the message on stderr is sent back to Claude so it can change approach.
# Requires: jq.  On Windows, run Claude Code with Git Bash or WSL.

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')
FILE_PATH="${FILE_PATH//\\//}"   # normalise Windows separators

PROTECTED_PATTERNS=(
  ".env"
  "application-prod.yml"
  "application-prod.properties"
  "/generated/"
  ".git/"
)

for pattern in "${PROTECTED_PATTERNS[@]}"; do
  if [[ "$FILE_PATH" == *"$pattern"* ]]; then
    echo "Blocked by .claude/hooks/protect-files.sh: '$FILE_PATH' matches protected pattern '$pattern'. Change the source of truth instead (e.g. the OpenAPI spec for generated code) or ask the user." >&2
    exit 2
  fi
done

# Flyway: allow NEW migrations, block edits to migrations that are already committed.
if [[ "$FILE_PATH" == *"/db/migration/"* ]] && git ls-files --error-unmatch "$FILE_PATH" >/dev/null 2>&1; then
  echo "Blocked: '$FILE_PATH' is a committed Flyway migration and is immutable. Create a new V<next>__<description>.sql instead." >&2
  exit 2
fi

exit 0
