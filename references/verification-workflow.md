# Verification Workflow

## Table of Contents
- [Mandatory Steps](#mandatory-steps)
- [Static Analysis](#1-static-analysis)
- [Package Version Verification](#2-package-version-verification)
- [Build Verification](#3-build-verification)
- [Test Execution](#4-test-execution)
- [Localization Generation](#5-localization-generation)
- [Code Generation](#6-code-generation)
- [Latest API Verification](#7-latest-api-verification)

---

## Mandatory Steps

Execute these steps in order after EVERY code change. Do NOT skip any step.

```
[Code Change] → [1. Analyze] → [2. Package Check] → [3. Build] → [4. Test] → Done
                      ↓               ↓                  ↓            ↓
                 Fix errors     Update min ver       Fix errors   Fix failures
```

---

## 1. Static Analysis

```bash
dart analyze
```

### Expected Output
```
Analyzing my_app...
No issues found!
```

### Common Issues and Fixes

| Issue | Fix |
|-------|-----|
| `unused_import` | Remove the import |
| `unused_local_variable` | Remove or use the variable |
| `deprecated_member_use` | Update to recommended API |
| `missing_return` | Add return statement to all paths |
| `dead_code` | Remove unreachable code |
| `avoid_print` | Replace with logger or `debugPrint` |

### Zero Tolerance Policy

- **Zero errors** — must fix all before proceeding
- **Zero warnings** — must fix all before proceeding
- **Infos** — fix when practical, do not ignore `deprecated_member_use`

---

## 2. Package Version Verification

When adding or updating a package, cross-check platform minimum versions.

### Check Process

```bash
# 1. Check package requirements on pub.dev or CHANGELOG
# 2. Compare with project minimums:

# iOS minimum
grep -E "platform :ios" ios/Podfile

# Android minimum
grep -E "minSdk" android/app/build.gradle
# or for newer projects:
grep -E "minSdk" android/app/build.gradle.kts
```

### Common Version Conflicts

```yaml
# pubspec.yaml — adding a new package
dependencies:
  new_package: ^2.0.0  # requires iOS 14.0, minSdk 23

# VERIFY:
# ios/Podfile        → platform :ios, '14.0'  (was '12.0' → MUST UPDATE)
# build.gradle       → minSdkVersion 23       (was 21 → MUST UPDATE)
```

### Verification with context7

When using external packages, verify API signatures are current:

```
# Use context7 MCP tool to check latest docs
resolve-library-id → "flutter_package_name"
query-docs → "ClassName.methodName usage"
```

This prevents using deprecated or changed APIs from outdated training data.

---

## 3. Build Verification

Run a debug build for the target platform:

```bash
# iOS (macOS only)
flutter build ios --no-codesign --debug

# Android
flutter build apk --debug

# Both (if on macOS)
flutter build ios --no-codesign --debug && flutter build apk --debug
```

### Common Build Failures

| Error | Likely Cause | Fix |
|-------|-------------|-----|
| `CocoaPods` error | Pod version mismatch | `cd ios && pod install --repo-update` |
| `Gradle` sync fail | Android dependency conflict | Check `build.gradle` versions |
| `Missing import` | Incomplete refactoring | Add missing imports |
| `Type mismatch` | API signature changed | Check package migration guide |
| `Xcode build` error | iOS config mismatch | Check `ios/Runner.xcodeproj` settings |

### When Build Fails

1. Read the error message carefully
2. Fix the root cause (do NOT suppress warnings)
3. Re-run `dart analyze` after the fix
4. Re-run the build

---

## 4. Test Execution

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/features/user/user_test.dart

# Run with coverage
flutter test --coverage
```

### Test Requirements

| Change Type | Minimum Test |
|-------------|-------------|
| New widget | Widget test with key interactions |
| New provider/bloc | Unit test for state transitions |
| New repository method | Unit test with mocked HTTP |
| Bug fix | Regression test that reproduces the bug |
| Utility function | Unit test with edge cases |

### Test Checklist

- [ ] All existing tests pass
- [ ] New logic has corresponding tests
- [ ] Tests cover: success, error, loading, empty states
- [ ] No flaky tests introduced (no `sleep`, no real network)

---

## 5. Localization Generation

When `.arb` files are added or modified:

```bash
# Generate l10n files
flutter gen-l10n

# Verify no errors
dart analyze
```

### l10n Checklist

- [ ] All user-visible strings use l10n keys
- [ ] New strings added to ALL `.arb` files (at minimum the default)
- [ ] Placeholder variables use correct type (`String`, `int`, `DateTime`)
- [ ] `flutter gen-l10n` runs without errors
- [ ] Generated files compile cleanly

### l10n Configuration

Ensure `l10n.yaml` exists in project root:

```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
output-class: AppLocalizations
nullable-getter: false
```

---

## 6. Code Generation

When using code generation packages (`freezed`, `json_serializable`, `riverpod_generator`, etc.):

```bash
# One-time build
dart run build_runner build --delete-conflicting-outputs

# Watch mode during development
dart run build_runner watch -d
```

### When to Run

- After modifying any file with `part '*.g.dart'` or `part '*.freezed.dart'`
- After modifying `@riverpod`, `@freezed`, `@JsonSerializable` annotated classes
- After changing model classes that use code generation

### Verification

```bash
# Ensure generated files are up to date
dart run build_runner build --delete-conflicting-outputs && dart analyze
```

---

## 7. Latest API Verification

Before using any external package API:

1. **Check current version** in `pubspec.yaml`
2. **Verify API signature** using context7 or pub.dev documentation
3. **Check for breaking changes** in package CHANGELOG

### Red Flags (stale API usage)

| Pattern | Likely Outdated |
|---------|----------------|
| `WillPopScope` | Deprecated → use `PopScope` |
| `MaterialColor` as primary | Material 3 uses `ColorScheme.fromSeed` |
| `FlatButton` / `RaisedButton` | Removed → use `TextButton` / `ElevatedButton` |
| `bodyText1` / `bodyText2` | Renamed → use `bodyLarge` / `bodyMedium` |
| `headline1-6` | Renamed → use `displayLarge` etc. |
| `.withOpacity()` | Performance → use `.withValues(alpha: )` |
| `Navigator.push` (raw) | Consider `GoRouter` / declarative routing |

### Verification Command

```bash
# Check for deprecated API usage
dart analyze 2>&1 | grep -i "deprecated"
```
