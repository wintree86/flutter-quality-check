# flutter-quality-guard

A Claude Code skill that enforces Flutter/Dart code quality best practices on every code change — with **automated validation via hooks**.

## What It Does

This skill acts as an automated quality guardrail that checks your Flutter code against common pitfalls:

| Problem | How This Skill Helps |
|---------|---------------------|
| Hardcoded colors, fonts, spacing | Detects `Color(0x...)`, `Colors.*`, inline `TextStyle`, raw `EdgeInsets` |
| Missing localization | Detects hardcoded strings in `Text()` widgets |
| Deprecated APIs | Catches `WillPopScope`, `FlatButton`, `.withOpacity()`, old TextTheme names |
| Missing SafeArea | Warns when screens lack `SafeArea` or `AppBar` |
| Missing dispose | Detects controllers/subscriptions without `dispose()`/`cancel()` |
| print() usage | Suggests `debugPrint()` or logger |
| Missing accessibility | Warns `GestureDetector`/`InkWell` without `Semantics` |
| Uncached network images | Detects `Image.network()` without caching |
| Duplicated widgets/logic | Forces codebase search before writing new code |
| Code not verified after writing | Mandates `dart analyze` + build + test workflow |

## Installation

### Quick Install (Recommended)

```bash
git clone https://github.com/user/flutter-quality-guard.git
cd flutter-quality-guard
./install.sh
```

This will:
1. Copy the skill to `~/.claude/skills/flutter-quality-guard/`
2. Configure Claude Code hooks to auto-check `.dart` files after every edit

### Install Options

```bash
./install.sh              # Global install (all projects)
./install.sh --project    # Project-specific install (.claude/skills/)
./install.sh --hooks-only # Reconfigure hooks only
./install.sh --uninstall  # Remove installation
```

### Manual Installation

1. Copy the skill directory:

```bash
cp -r flutter-quality-guard ~/.claude/skills/
```

2. Add hooks to your `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/skills/flutter-quality-guard/scripts/hook-runner.sh"
          }
        ]
      }
    ]
  }
}
```

3. Restart Claude Code.

### Prerequisites

- **jq** — required for the hook runner to parse tool input
  ```bash
  brew install jq    # macOS
  apt install jq     # Ubuntu/Debian
  ```

## How It Works

### Automated Flow (Hooks)

```
You edit a .dart file with Claude Code
        |
        v
PostToolUse hook fires
        |
        v
hook-runner.sh extracts file_path from stdin JSON
        |
        v
flutter-quality-check.sh runs 10 rule checks
        |
        v
Violations/warnings reported inline
```

Every time Claude Code edits or writes a `.dart` file, the hook automatically runs the quality checker. Generated files (`.g.dart`, `.freezed.dart`) are skipped.

### Skill Workflow (4 Phases)

The SKILL.md also guides Claude through a structured workflow:

1. **Pre-Write** — Search for existing code to reuse before writing anything new
2. **Write** — Enforce no hardcoded styles, platform-aware UI, l10n, state-UI sync, modularization
3. **Post-Write** — Run `dart analyze`, verify package versions, build, and test
4. **Cross-Cutting** — Check accessibility, responsive layout, memory, error handling

## Validation Rules

### Errors (exit code 1)

| Rule ID | What It Catches |
|---------|----------------|
| `hardcoded-color` | `Color(0x...)`, `Colors.*` in non-theme files |
| `hardcoded-textstyle` | Inline `TextStyle(fontSize: ...)` |
| `deprecated-api` | `WillPopScope`, `FlatButton`, `RaisedButton`, old TextTheme names |

### Warnings (exit code 0)

| Rule ID | What It Catches |
|---------|----------------|
| `hardcoded-spacing` | `EdgeInsets.all(16)` with raw numbers |
| `raw-string` | `Text('Hello')` without l10n |
| `avoid-print` | `print()` usage |
| `missing-dispose` | Controllers without `dispose()` |
| `missing-safe-area` | Screen files with `Scaffold` but no `SafeArea`/`AppBar` |
| `missing-semantics` | `GestureDetector`/`InkWell` without `Semantics` |
| `image-no-cache` | `Image.network()` without caching |

## Manual Usage

Run the checker directly on any file or directory:

```bash
# Check all files under lib/
bash ~/.claude/skills/flutter-quality-guard/scripts/flutter-quality-check.sh lib/

# Check a specific file
bash ~/.claude/skills/flutter-quality-guard/scripts/flutter-quality-check.sh lib/features/home/home_screen.dart

# Check multiple paths
bash ~/.claude/skills/flutter-quality-guard/scripts/flutter-quality-check.sh lib/features/ lib/shared/
```

## Configuration

### Ignoring Rules

Set the `FQG_IGNORE_RULES` environment variable to skip specific rules:

```bash
# In your shell profile or .envrc
export FQG_IGNORE_RULES="raw-string,hardcoded-spacing"
```

### Severity Filter

Only show errors (skip warnings):

```bash
export FQG_SEVERITY="error"
```

## Project Structure

```
flutter-quality-guard/
├── SKILL.md                              # Core workflow and checklist
├── install.sh                            # One-command installer
├── scripts/
│   ├── flutter-quality-check.sh          # Validation script (10 rule checks)
│   └── hook-runner.sh                    # Claude Code hook adapter
├── hooks/
│   └── settings.json                     # Hook configuration template
└── references/
    ├── platform-checklist.md             # iOS/Android platform differences
    ├── design-token-patterns.md          # ThemeExtension, color/font/spacing tokens
    ├── modularization-rules.md           # Code reuse rules and extraction criteria
    └── verification-workflow.md          # dart analyze, build, test procedures
```

## Quick Reference

```dart
// Colors — use theme, not raw values
Theme.of(context).colorScheme.primary    // not Color(0xFF2196F3)

// Typography — use text theme
Theme.of(context).textTheme.titleMedium  // not TextStyle(fontSize: 16)

// Spacing — use tokens
EdgeInsets.all(AppSpacing.md)            // not EdgeInsets.all(16)

// Strings — use l10n
context.l10n.greeting                    // not 'Hello World'

// SafeArea — always wrap screen content
SafeArea(child: content)                 // not bare Column/ListView

// State — watch only what you need
ref.watch(provider.select((s) => s.name)) // not ref.watch(provider)
```

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## License

MIT License — see [LICENSE](LICENSE) for details.
