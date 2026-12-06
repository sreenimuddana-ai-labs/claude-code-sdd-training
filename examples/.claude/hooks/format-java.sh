#!/usr/bin/env bash
# PostToolUse hook (matcher: Edit|Write).
# Formats a Java file after Claude edits it. Silent on success; never blocks.
# Pick ONE formatter line below that matches your build, or delete this hook.

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')
[[ "$FILE_PATH" == *.java ]] || exit 0

cd "$CLAUDE_PROJECT_DIR" || exit 0

# Spotless (Maven plugin configured in pom.xml):
./mvnw -q spotless:apply -DspotlessFiles="$FILE_PATH" >/dev/null 2>&1 || true

# google-java-format CLI instead:
# google-java-format --replace "$FILE_PATH" || true

exit 0
