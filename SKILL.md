---
name: flutter-quality-guard
description: >
  Flutter code quality guardrail that enforces best practices on every code change.
  Use when writing, reviewing, or modifying Flutter/Dart code — especially UI widgets,
  state management, styling, localization, or platform-specific logic.
  Triggers: Flutter, Dart, widget, UI, screen, page, theme, color, font, l10n, i18n,
  SafeArea, platform, analyze, modularize, refactor, style, design token.
---

# Flutter Quality Guard

Mandatory quality checklist enforced on every Flutter code change. Run through each
applicable section BEFORE considering a task complete.

## Workflow

On every Flutter code modification, execute these phases in order:

### Phase 1: Pre-Write — Reuse Check

Before writing new code:

1. **Search for existing implementations** — Grep the codebase for similar widgets,
   utilities, or logic. Reuse or extend existing code instead of duplicating.
2. **Check shared modules** — Look in `lib/core/`, `lib/shared/`, `lib/common/` or
   equivalent directories for reusable components.
3. **Verify package availability** — Check if a well-maintained package already solves
   the problem before writing custom code.

> Detail: See [references/modularization-rules.md](references/modularization-rules.md)

### Phase 2: Write — Enforce Standards

While writing code, enforce ALL of the following:

#### A. No Hardcoded Styles

- Colors → `Theme.of(context).colorScheme.*` or `ThemeExtension`
- Fonts → `Theme.of(context).textTheme.*` or `ThemeExtension`
- Spacing/Sizing → Constant tokens (`AppSpacing.sm`, `AppRadius.md`, etc.)
- NEVER use raw `Color(0xFF...)`, `TextStyle(fontSize: 14)`, or `EdgeInsets.all(16)` inline

> Detail: See [references/design-token-patterns.md](references/design-token-patterns.md)

#### B. Platform-Aware UI

Every screen/widget MUST account for:

- **iOS**: SafeArea (notch, Dynamic Island, home indicator)
- **Android**: System navigation bar overlap, back button/gesture area
- **Both**: Keyboard overlap (`MediaQuery.viewInsetsOf(context)`), landscape orientation
- Use `Platform.isIOS` / `Platform.isAndroid` or `Theme.of(context).platform`
  for platform-specific behavior only when necessary

> Detail: See [references/platform-checklist.md](references/platform-checklist.md)

#### C. Localization Ready

- All user-visible strings MUST use l10n (`AppLocalizations.of(context)!.key` or
  equivalent generated accessor)
- After adding/modifying `.arb` files, run:
  ```bash
  flutter gen-l10n
  ```
- Verify generated files compile without errors

#### D. State-UI Sync

When modifying state (provider, bloc, notifier, etc.):

1. **Trace all consumers** — Find every widget that watches/listens to the changed state
2. **Verify rebuild paths** — Ensure each consumer rebuilds correctly on state change
3. **Check derived state** — Update computed/derived providers if the source changed
4. **Test edge cases** — Loading, error, empty, and success states must all be handled

#### E. Modularization Rules

- Widget appears 2+ times → Extract to shared widget
- Logic appears 2+ times → Extract to utility/extension
- A widget's `build()` exceeds ~80 lines → Split into smaller widgets
- API call pattern repeats → Extract to repository method

> Detail: See [references/modularization-rules.md](references/modularization-rules.md)

### Phase 3: Post-Write — Verification

After writing code, execute ALL of the following:

#### A. Static Analysis

```bash
dart analyze
```

Fix ALL issues before proceeding. Zero warnings, zero errors.

#### B. Package Version Check

When adding or updating packages:

1. Check `ios/Podfile` minimum iOS version matches package requirement
2. Check `android/app/build.gradle` `minSdkVersion` matches package requirement
3. Verify with context7 or pub.dev that the API signatures are up-to-date

#### C. Build Verification

```bash
flutter build ios --no-codesign --debug  # or flutter build apk --debug
```

Confirm no compile errors.

#### D. Test Execution

```bash
flutter test
```

All existing tests must pass. Add tests for new logic when applicable.

> Detail: See [references/verification-workflow.md](references/verification-workflow.md)

### Phase 4: Cross-Cutting Concerns

Check these on every change regardless of scope:

| Concern | Rule |
|---------|------|
| **Accessibility** | All interactive elements: Semantics label, min touch target 48x48 |
| **Responsive** | Test on small (375px), medium (414px), large (768px+) widths |
| **Memory** | Dispose controllers, cancel subscriptions, close streams in `dispose()` |
| **Error handling** | Network/parse errors caught and shown via UI (snackbar, error widget) |
| **Image optimization** | Use `CachedNetworkImage`, provide `placeholder` and `errorWidget` |
| **Deep link** | New screens must be reachable via URI, auth guard applied |
| **Latest API** | Verify external package usage matches latest stable API via context7 |

## Quick Reference: Common Violations

```
BAD:  Color(0xFF2196F3)
GOOD: Theme.of(context).colorScheme.primary

BAD:  TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
GOOD: Theme.of(context).textTheme.titleMedium

BAD:  EdgeInsets.all(16)
GOOD: EdgeInsets.all(AppSpacing.md)

BAD:  Text('Hello World')
GOOD: Text(context.l10n.greeting)

BAD:  Scaffold(body: Column(...))  // ignores safe area
GOOD: Scaffold(body: SafeArea(child: Column(...)))

BAD:  ref.watch(userProvider)  // watches entire object
GOOD: ref.watch(userProvider.select((u) => u.name))  // watches only what's needed
```
