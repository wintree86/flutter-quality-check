#!/usr/bin/env bash
# install.sh — Install flutter-quality-guard skill + hooks for Claude Code
#
# Usage:
#   ./install.sh              # Install globally (~/.claude/skills/)
#   ./install.sh --project    # Install to current project (.claude/skills/)
#   ./install.sh --uninstall  # Remove global installation
#   ./install.sh --hooks-only # Only configure hooks (skill already installed)

set -euo pipefail

# ── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Config ──────────────────────────────────────────────────────────────────
SKILL_NAME="flutter-quality-guard"
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GLOBAL_SKILLS_DIR="$HOME/.claude/skills"
GLOBAL_SETTINGS="$HOME/.claude/settings.json"

# ── Helpers ─────────────────────────────────────────────────────────────────
info()  { echo -e "${CYAN}INFO${RESET}  $*"; }
ok()    { echo -e "${GREEN}OK${RESET}    $*"; }
warn()  { echo -e "${YELLOW}WARN${RESET}  $*"; }
err()   { echo -e "${RED}ERROR${RESET} $*"; exit 1; }

check_jq() {
  if ! command -v jq &>/dev/null; then
    err "jq is required but not installed. Install it with: brew install jq (macOS) or apt install jq (Linux)"
  fi
}

# ── Install skill files ────────────────────────────────────────────────────
install_skill() {
  local target_dir="$1"
  local skill_dir="$target_dir/$SKILL_NAME"

  info "Installing skill to ${BOLD}$skill_dir${RESET}"

  mkdir -p "$skill_dir"
  mkdir -p "$skill_dir/scripts"
  mkdir -p "$skill_dir/references"
  mkdir -p "$skill_dir/hooks"

  # Copy core files
  cp "$SOURCE_DIR/SKILL.md" "$skill_dir/"
  cp "$SOURCE_DIR/README.md" "$skill_dir/"
  cp "$SOURCE_DIR/LICENSE" "$skill_dir/"
  cp "$SOURCE_DIR/CHANGELOG.md" "$skill_dir/"

  # Copy scripts
  cp "$SOURCE_DIR/scripts/flutter-quality-check.sh" "$skill_dir/scripts/"
  cp "$SOURCE_DIR/scripts/hook-runner.sh" "$skill_dir/scripts/"
  chmod +x "$skill_dir/scripts/"*.sh

  # Copy references
  cp "$SOURCE_DIR/references/"*.md "$skill_dir/references/"

  # Copy hook template
  cp "$SOURCE_DIR/hooks/settings.json" "$skill_dir/hooks/"

  ok "Skill files installed"
}

# ── Configure hooks ─────────────────────────────────────────────────────────
configure_hooks() {
  local skill_dir="$1"
  local settings_file="$2"

  info "Configuring hooks in ${BOLD}$settings_file${RESET}"

  # Build the hook command with the actual skill path
  local hook_command="bash $skill_dir/scripts/hook-runner.sh"

  # Create settings file if it doesn't exist
  if [[ ! -f "$settings_file" ]]; then
    echo '{}' > "$settings_file"
  fi

  # Read current settings
  local current
  current=$(cat "$settings_file")

  # Check if hooks already configured for this skill
  if echo "$current" | jq -e '.hooks.PostToolUse' &>/dev/null; then
    # Check if our hook already exists
    if echo "$current" | jq -e ".hooks.PostToolUse[] | select(.hooks[].command | contains(\"flutter-quality\"))" &>/dev/null; then
      # Update existing hook
      local updated
      updated=$(echo "$current" | jq --arg cmd "$hook_command" '
        .hooks.PostToolUse = [
          (.hooks.PostToolUse[] |
            if (.hooks | any(.command | contains("flutter-quality")))
            then .hooks = [.hooks[] | if (.command | contains("flutter-quality")) then .command = $cmd else . end]
            else .
            end
          )
        ]
      ')
      echo "$updated" | jq '.' > "$settings_file"
      ok "Hook updated"
      return
    fi

    # Append our hook to existing PostToolUse hooks
    local updated
    updated=$(echo "$current" | jq --arg cmd "$hook_command" '
      .hooks.PostToolUse += [{
        "matcher": "Edit|Write",
        "hooks": [{
          "type": "command",
          "command": $cmd
        }]
      }]
    ')
    echo "$updated" | jq '.' > "$settings_file"
  else
    # Add hooks section
    local updated
    updated=$(echo "$current" | jq --arg cmd "$hook_command" '
      .hooks = (.hooks // {}) |
      .hooks.PostToolUse = [{
        "matcher": "Edit|Write",
        "hooks": [{
          "type": "command",
          "command": $cmd
        }]
      }]
    ')
    echo "$updated" | jq '.' > "$settings_file"
  fi

  ok "Hook configured"
}

# ── Uninstall ───────────────────────────────────────────────────────────────
uninstall() {
  local skill_dir="$GLOBAL_SKILLS_DIR/$SKILL_NAME"

  info "Uninstalling $SKILL_NAME"

  # Remove skill directory
  if [[ -d "$skill_dir" ]]; then
    rm -rf "$skill_dir"
    ok "Removed skill files from $skill_dir"
  else
    warn "Skill directory not found at $skill_dir"
  fi

  # Remove hooks from settings
  if [[ -f "$GLOBAL_SETTINGS" ]]; then
    local current
    current=$(cat "$GLOBAL_SETTINGS")

    if echo "$current" | jq -e '.hooks.PostToolUse' &>/dev/null; then
      local updated
      updated=$(echo "$current" | jq '
        .hooks.PostToolUse = [
          .hooks.PostToolUse[] |
          select(.hooks | all(.command | contains("flutter-quality") | not))
        ] |
        if (.hooks.PostToolUse | length) == 0 then del(.hooks.PostToolUse) else . end |
        if (.hooks | length) == 0 then del(.hooks) else . end
      ')
      echo "$updated" | jq '.' > "$GLOBAL_SETTINGS"
      ok "Removed hooks from settings"
    fi
  fi

  ok "Uninstall complete"
}

# ── Main ────────────────────────────────────────────────────────────────────
main() {
  echo -e "\n${BOLD}Flutter Quality Guard — Installer${RESET}\n"

  local mode="global"
  for arg in "$@"; do
    case "$arg" in
      --project)    mode="project" ;;
      --uninstall)  mode="uninstall" ;;
      --hooks-only) mode="hooks-only" ;;
      --help|-h)
        echo "Usage: ./install.sh [OPTIONS]"
        echo ""
        echo "Options:"
        echo "  (default)      Install globally (~/.claude/skills/)"
        echo "  --project      Install to current project (.claude/skills/)"
        echo "  --hooks-only   Only configure hooks (skip file copy)"
        echo "  --uninstall    Remove global installation"
        echo "  --help         Show this help"
        exit 0
        ;;
      *) err "Unknown option: $arg" ;;
    esac
  done

  check_jq

  case "$mode" in
    global)
      install_skill "$GLOBAL_SKILLS_DIR"
      configure_hooks "$GLOBAL_SKILLS_DIR/$SKILL_NAME" "$GLOBAL_SETTINGS"
      ;;
    project)
      local project_skills=".claude/skills"
      local project_settings=".claude/settings.json"
      install_skill "$project_skills"
      configure_hooks "$project_skills/$SKILL_NAME" "$project_settings"
      ;;
    hooks-only)
      if [[ -d "$GLOBAL_SKILLS_DIR/$SKILL_NAME" ]]; then
        configure_hooks "$GLOBAL_SKILLS_DIR/$SKILL_NAME" "$GLOBAL_SETTINGS"
      else
        err "Skill not found at $GLOBAL_SKILLS_DIR/$SKILL_NAME. Install the skill first."
      fi
      ;;
    uninstall)
      uninstall
      ;;
  esac

  echo ""
  ok "${BOLD}Done!${RESET} Restart Claude Code to activate the hooks."
  echo ""
  echo -e "  ${CYAN}Verify:${RESET} Edit any .dart file and the quality check will run automatically."
  echo -e "  ${CYAN}Manual:${RESET} bash ~/.claude/skills/$SKILL_NAME/scripts/flutter-quality-check.sh lib/"
  echo ""
}

main "$@"
