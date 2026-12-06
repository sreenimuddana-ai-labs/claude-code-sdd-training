#!/usr/bin/env bash
# Stop hook. Runs when Claude tries to finish its turn.
# If Java sources changed and the module no longer compiles, exit 2 sends Claude back to work
# with the compiler errors (stderr). Claude Code stops honouring repeated blocks after a cap,
# so this can't loop forever.

INPUT=$(cat)
# Avoid re-blocking when Claude is already continuing because of this hook.
if [[ "$(echo "$INPUT" | jq -r '.stop_hook_active // false')" == "true" ]]; then
  exit 0
fi

cd "$CLAUDE_PROJECT_DIR" || exit 0
git diff --name-only HEAD 2>/dev/null | grep -q '\.java$' || exit 0   # nothing Java changed

if ! OUT=$(./mvnw -q -o compile test-compile 2>&1); then
  echo "Build is broken after your changes. Fix these compile errors before finishing:" >&2
  echo "$OUT" | grep -E 'ERROR|error:' | head -30 >&2
  exit 2
fi
exit 0
