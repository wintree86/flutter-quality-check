# Changelog

## 1.1.0 — 2026-03-26

### Added
- Automated validation script (`scripts/flutter-quality-check.sh`) with 10 rule checks
  - `hardcoded-color`: Detects `Color(0x...)` and `Colors.*` in non-theme files
  - `hardcoded-textstyle`: Detects inline `TextStyle(fontSize:...)`
  - `hardcoded-spacing`: Detects `EdgeInsets` with raw numbers
  - `raw-string`: Detects hardcoded strings in `Text()` widgets
  - `deprecated-api`: Catches `WillPopScope`, `FlatButton`, `.withOpacity()`, old TextTheme names
  - `avoid-print`: Detects `print()` usage
  - `missing-dispose`: Detects controllers without `dispose()`
  - `missing-safe-area`: Warns screens without `SafeArea` or `AppBar`
  - `missing-semantics`: Warns `GestureDetector`/`InkWell` without `Semantics`
  - `image-no-cache`: Detects `Image.network()` without caching
- Claude Code hook integration (`scripts/hook-runner.sh`)
  - PostToolUse hook auto-runs checks on `.dart` file edits
  - Parses tool input JSON from stdin
  - Skips generated files (`.g.dart`, `.freezed.dart`)
- One-command installer (`install.sh`)
  - Global and project-level installation
  - Automatic hook configuration in `settings.json`
  - Uninstall support
- Configuration via environment variables
  - `FQG_IGNORE_RULES`: Skip specific rules
  - `FQG_SEVERITY`: Filter by severity level

## 1.0.0 — 2026-03-26

### Added
- Initial release
- 4-phase quality workflow: Pre-Write, Write, Post-Write, Cross-Cutting
- Platform checklist for iOS/Android differences (SafeArea, navigation bar, keyboard)
- Design token patterns (ColorScheme, ThemeExtension, spacing, radius, shadow)
- Modularization rules (extraction triggers, directory conventions, naming)
- Verification workflow (dart analyze, package version check, build, test)
- Localization enforcement with auto `flutter gen-l10n`
- State-UI sync tracing
- Cross-cutting concerns: accessibility, responsive, memory, error handling
