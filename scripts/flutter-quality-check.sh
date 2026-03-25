#!/usr/bin/env bash
# flutter-quality-check.sh — Flutter code quality validator
# Part of flutter-quality-guard skill
#
# Usage:
#   flutter-quality-check.sh [file_or_directory...]
#   flutter-quality-check.sh                          # checks all .dart files under lib/
#   flutter-quality-check.sh lib/features/home.dart   # checks a specific file
#   flutter-quality-check.sh lib/features/            # checks a directory

set -uo pipefail

# ── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
GREEN='\033[0;32m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Config ──────────────────────────────────────────────────────────────────
# Use temp files for counters (subshells can't modify parent vars)
TMPDIR_FQG=$(mktemp -d)
echo 0 > "$TMPDIR_FQG/violations"
echo 0 > "$TMPDIR_FQG/warnings"
FILES_CHECKED=0
trap 'rm -rf "$TMPDIR_FQG"' EXIT

# Config: env vars for customization
IGNORE_RULES="${FQG_IGNORE_RULES:-}"
SEVERITY="${FQG_SEVERITY:-all}"

# ── Helpers ─────────────────────────────────────────────────────────────────
inc_violations() {
  local v
  v=$(cat "$TMPDIR_FQG/violations")
  echo $((v + 1)) > "$TMPDIR_FQG/violations"
}

inc_warnings() {
  local v
  v=$(cat "$TMPDIR_FQG/warnings")
  echo $((v + 1)) > "$TMPDIR_FQG/warnings"
}

is_ignored() {
  local rule="$1"
  if [[ -n "$IGNORE_RULES" ]] && echo "$IGNORE_RULES" | tr ',' '\n' | grep -qx "$rule"; then
    return 0
  fi
  return 1
}

violation() {
  local file="$1" line="$2" rule="$3" msg="$4"
  if is_ignored "$rule"; then return; fi
  echo -e "  ${RED}error${RESET} ${file}:${line}  ${BOLD}[${rule}]${RESET} ${msg}"
  inc_violations
}

warning() {
  local file="$1" line="$2" rule="$3" msg="$4"
  if [[ "$SEVERITY" == "error" ]]; then return; fi
  if is_ignored "$rule"; then return; fi
  echo -e "  ${YELLOW}warn ${RESET} ${file}:${line}  ${BOLD}[${rule}]${RESET} ${msg}"
  inc_warnings
}

section() {
  echo -e "\n${CYAN}-- $1 --${RESET}"
}

is_comment() {
  echo "$1" | grep -qE '^\s*(//|///)'
}

# ── Collect target files ────────────────────────────────────────────────────
collect_files() {
  local targets=("$@")
  if [[ ${#targets[@]} -eq 0 ]]; then
    targets=("lib/")
  fi

  for target in "${targets[@]}"; do
    if [[ -f "$target" ]]; then
      echo "$target"
    elif [[ -d "$target" ]]; then
      find "$target" -name '*.dart' \
        -not -name '*.g.dart' \
        -not -name '*.freezed.dart' \
        -not -name '*.gen.dart' \
        -not -path '*/generated/*' 2>/dev/null || true
    fi
  done
}

# ── Rule checks ─────────────────────────────────────────────────────────────

check_hardcoded_colors() {
  local file="$1"

  # Color(0x...) — skip theme definition files
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    if echo "$content" | grep -qE '(ThemeExtension|ColorScheme\.fromSeed|static const.*=.*Color|copyWith|lerp)'; then
      continue
    fi
    is_comment "$content" && continue
    violation "$file" "$line" "hardcoded-color" "Hardcoded Color() — use Theme.of(context).colorScheme.* or ThemeExtension"
  done < <(grep -n 'Color(0x' "$file" 2>/dev/null || true)

  # Colors.xxx direct usage
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    if echo "$content" | grep -qE '(Colors\.transparent|systemNavigationBarColor|statusBarColor|lerp)'; then
      continue
    fi
    is_comment "$content" && continue
    violation "$file" "$line" "hardcoded-color" "Direct Colors.* usage — use Theme.of(context).colorScheme.* or ThemeExtension"
  done < <(grep -n 'Colors\.' "$file" 2>/dev/null || true)
}

check_hardcoded_textstyle() {
  local file="$1"

  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    if echo "$content" | grep -qE '(ThemeExtension|TextTheme|GoogleFonts|static|copyWith|lerp|@override)'; then
      continue
    fi
    is_comment "$content" && continue
    if echo "$content" | grep -qE 'fontSize'; then
      violation "$file" "$line" "hardcoded-textstyle" "Inline TextStyle(fontSize:...) — use Theme.of(context).textTheme.* or ThemeExtension"
    fi
  done < <(grep -n 'TextStyle(' "$file" 2>/dev/null || true)
}

check_hardcoded_spacing() {
  local file="$1"

  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    # Skip if using named constants
    if echo "$content" | grep -qE '(App[A-Z]|Spacing\.|Insets\.|Dimens\.|kPadding)'; then
      continue
    fi
    # Check for raw numeric values
    if echo "$content" | grep -qE 'EdgeInsets\.(all|symmetric|only|fromLTRB)\s*\(\s*[0-9]'; then
      warning "$file" "$line" "hardcoded-spacing" "EdgeInsets with raw number — consider using spacing tokens (e.g. AppSpacing.md)"
    fi
  done < <(grep -n 'EdgeInsets\.' "$file" 2>/dev/null || true)
}

check_raw_strings() {
  local file="$1"

  # Skip test files
  if echo "$file" | grep -q '_test\.dart$'; then return; fi

  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue

    # Match Text('literal') or Text("literal")
    if echo "$content" | grep -qE "Text\(\s*['\"]"; then
      local str
      str=$(echo "$content" | sed -n "s/.*Text([[:space:]]*['\"]//p" | sed "s/['\"].*//")
      if [[ ${#str} -gt 1 ]]; then
        warning "$file" "$line" "raw-string" "Hardcoded string in Text() — use l10n (e.g. context.l10n.key)"
      fi
    fi
  done < <(grep -n "Text(" "$file" 2>/dev/null || true)
}

check_deprecated_apis() {
  local file="$1"

  # WillPopScope
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    violation "$file" "$line" "deprecated-api" "WillPopScope is deprecated — use PopScope with onPopInvokedWithResult"
  done < <(grep -n 'WillPopScope' "$file" 2>/dev/null || true)

  # FlatButton / RaisedButton
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    violation "$file" "$line" "deprecated-api" "FlatButton/RaisedButton removed — use TextButton/ElevatedButton"
  done < <(grep -n -E '(FlatButton|RaisedButton)' "$file" 2>/dev/null || true)

  # .withOpacity()
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    warning "$file" "$line" "deprecated-api" ".withOpacity() has performance issues — use .withValues(alpha:)"
  done < <(grep -n '\.withOpacity(' "$file" 2>/dev/null || true)

  # Old text theme names
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    violation "$file" "$line" "deprecated-api" "Old TextTheme names — use bodyLarge/bodyMedium/displayLarge etc."
  done < <(grep -n -E '\.(bodyText1|bodyText2|headline[1-6]|subtitle1|subtitle2|caption|overline|button)\b' "$file" 2>/dev/null || true)

  # MaterialColor
  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    warning "$file" "$line" "deprecated-api" "MaterialColor is M2 pattern — use ColorScheme.fromSeed for Material 3"
  done < <(grep -n 'MaterialColor' "$file" 2>/dev/null || true)
}

check_print_usage() {
  local file="$1"

  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    warning "$file" "$line" "avoid-print" "print() usage — use debugPrint() or a logger"
  done < <(grep -n -E '^\s*print\(' "$file" 2>/dev/null || true)
}

check_missing_dispose() {
  local file="$1"
  local has_controller=false
  local has_dispose=false

  if grep -qE '(TextEditingController|ScrollController|AnimationController|TabController|FocusNode|StreamSubscription)\b' "$file" 2>/dev/null; then
    has_controller=true
  fi
  if grep -qE '(\.dispose\(\)|\.cancel\(\)|\.close\(\))' "$file" 2>/dev/null; then
    has_dispose=true
  fi

  if $has_controller && ! $has_dispose; then
    local first_line
    first_line=$(grep -n -E '(TextEditingController|ScrollController|AnimationController|TabController|FocusNode|StreamSubscription)\b' "$file" 2>/dev/null | head -1)
    if [[ -n "$first_line" ]]; then
      local line content
      line=$(echo "$first_line" | cut -d: -f1)
      content=$(echo "$first_line" | cut -d: -f2-)
      if ! is_comment "$content"; then
        warning "$file" "$line" "missing-dispose" "Controller/Subscription declared but no dispose()/cancel()/close() found"
      fi
    fi
  fi
}

check_safe_area() {
  local file="$1"

  # Only check files that look like screens/pages
  if ! echo "$file" | grep -qiE '(screen|page)'; then
    return
  fi

  if grep -qE 'Scaffold\(' "$file" 2>/dev/null; then
    if ! grep -qE '(SafeArea|SliverSafeArea|appBar\s*:)' "$file" 2>/dev/null; then
      local first_line
      first_line=$(grep -n 'Scaffold(' "$file" 2>/dev/null | head -1)
      if [[ -n "$first_line" ]]; then
        local line
        line=$(echo "$first_line" | cut -d: -f1)
        warning "$file" "$line" "missing-safe-area" "Scaffold without SafeArea or AppBar — may clip under notch/home indicator"
      fi
    fi
  fi
}

check_accessibility() {
  local file="$1"

  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    # Check if Semantics is nearby (within 5 lines)
    local start=$((line > 5 ? line - 5 : 1))
    local end=$((line + 5))
    if ! sed -n "${start},${end}p" "$file" 2>/dev/null | grep -qE '(Semantics|semanticsLabel|Tooltip|tooltip)'; then
      warning "$file" "$line" "missing-semantics" "GestureDetector/InkWell without Semantics — add semanticsLabel for accessibility"
    fi
  done < <(grep -n -E '(GestureDetector|InkWell)\(' "$file" 2>/dev/null || true)
}

check_image_optimization() {
  local file="$1"

  while IFS=: read -r line content; do
    [[ -z "$line" ]] && continue
    is_comment "$content" && continue
    warning "$file" "$line" "image-no-cache" "Image.network() — use CachedNetworkImage with placeholder and errorWidget"
  done < <(grep -n 'Image\.network(' "$file" 2>/dev/null || true)
}

# ── Main ────────────────────────────────────────────────────────────────────
main() {
  echo -e "${BOLD}Flutter Quality Guard${RESET} — checking code quality...\n"

  local files
  files=$(collect_files "$@")

  if [[ -z "$files" ]]; then
    echo -e "${YELLOW}No .dart files found to check.${RESET}"
    exit 0
  fi

  section "Hardcoded Styles"
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    ((FILES_CHECKED++)) || true
    check_hardcoded_colors "$file"
    check_hardcoded_textstyle "$file"
    check_hardcoded_spacing "$file"
  done <<< "$files"

  section "Localization"
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    check_raw_strings "$file"
  done <<< "$files"

  section "Deprecated APIs"
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    check_deprecated_apis "$file"
  done <<< "$files"

  section "Platform & SafeArea"
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    check_safe_area "$file"
  done <<< "$files"

  section "Code Quality"
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    check_print_usage "$file"
    check_missing_dispose "$file"
  done <<< "$files"

  section "Accessibility & Performance"
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    check_accessibility "$file"
    check_image_optimization "$file"
  done <<< "$files"

  # ── Summary ─────────────────────────────────────────────────────────────
  local total_violations total_warnings
  total_violations=$(cat "$TMPDIR_FQG/violations")
  total_warnings=$(cat "$TMPDIR_FQG/warnings")

  echo -e "\n${BOLD}================================================${RESET}"
  echo -e " Files checked: ${BOLD}${FILES_CHECKED}${RESET}"

  if [[ $total_violations -eq 0 ]] && [[ $total_warnings -eq 0 ]]; then
    echo -e " Result: ${GREEN}${BOLD}All checks passed!${RESET}"
    echo -e "${BOLD}================================================${RESET}"
    exit 0
  fi

  if [[ $total_violations -gt 0 ]]; then
    echo -e " Errors:   ${RED}${BOLD}${total_violations}${RESET}"
  fi
  if [[ $total_warnings -gt 0 ]]; then
    echo -e " Warnings: ${YELLOW}${BOLD}${total_warnings}${RESET}"
  fi
  echo -e "${BOLD}================================================${RESET}"

  if [[ $total_violations -gt 0 ]]; then
    exit 1
  fi
  exit 0
}

main "$@"
