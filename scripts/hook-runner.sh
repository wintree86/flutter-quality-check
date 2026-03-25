#!/usr/bin/env bash
# hook-runner.sh — Claude Code PostToolUse hook for flutter-quality-guard
# Reads JSON from stdin (Claude Code hook protocol), extracts file_path,
# and runs flutter-quality-check.sh if the file is a .dart file.

set -euo pipefail

# Read hook input from stdin
input=$(cat)

# Extract file_path from tool_input JSON
file_path=$(echo "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

# Skip if not a .dart file
if [[ -z "$file_path" ]] || [[ "$file_path" != *.dart ]]; then
  exit 0
fi

# Skip generated files
if [[ "$file_path" == *.g.dart ]] || [[ "$file_path" == *.freezed.dart ]] || [[ "$file_path" == *.gen.dart ]]; then
  exit 0
fi

# Skip if file doesn't exist (was deleted)
if [[ ! -f "$file_path" ]]; then
  exit 0
fi

# Resolve script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK_SCRIPT="$SCRIPT_DIR/flutter-quality-check.sh"

if [[ ! -f "$CHECK_SCRIPT" ]]; then
  # Fallback: try CLAUDE_SKILL_DIR
  CHECK_SCRIPT="${CLAUDE_SKILL_DIR:-$HOME/.claude/skills/flutter-quality-guard}/scripts/flutter-quality-check.sh"
fi

if [[ -f "$CHECK_SCRIPT" ]]; then
  bash "$CHECK_SCRIPT" "$file_path"
fi
