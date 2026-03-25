# Modularization Rules

## Table of Contents
- [Extraction Triggers](#extraction-triggers)
- [Directory Convention](#directory-convention)
- [Widget Extraction Patterns](#widget-extraction-patterns)
- [Logic Extraction Patterns](#logic-extraction-patterns)
- [Pre-Write Search Protocol](#pre-write-search-protocol)
- [Naming Conventions](#naming-conventions)

---

## Extraction Triggers

Extract code when ANY of these conditions is true:

| Condition | Action |
|-----------|--------|
| Same widget used 2+ times | Extract to `lib/shared/widgets/` |
| Same logic used 2+ times | Extract to utility class or extension |
| `build()` method exceeds ~80 lines | Split into smaller private widgets |
| Same API call pattern repeats | Extract to repository method |
| Same validation logic repeats | Extract to `lib/core/validators/` |
| Same model transformation repeats | Extract to model extension or mapper |
| Same theme/style query repeats 3+ times | Extract to BuildContext extension |

---

## Directory Convention

```
lib/
├── app/                    # App-level config (router, theme, l10n)
│   ├── router/
│   ├── theme/
│   └── l10n/
├── core/                   # Framework-level utilities (no business logic)
│   ├── extensions/         # Dart/Flutter extensions
│   ├── constants/          # App-wide constants
│   ├── network/            # HTTP client, interceptors
│   ├── storage/            # Local storage abstraction
│   └── validators/         # Input validators
├── shared/                 # Shared UI components
│   ├── widgets/            # Reusable widgets
│   └── dialogs/            # Common dialogs, bottom sheets
└── features/               # Feature modules
    └── feature_name/
        ├── data/           # Repository, data sources, DTOs
        ├── domain/         # Models, use cases (optional)
        ├── presentation/   # Screens, widgets, state
        │   ├── screens/
        │   ├── widgets/    # Feature-specific widgets
        │   └── providers/  # or bloc/, controller/
        └── feature_name.dart  # Barrel file (optional)
```

### Rules

- **shared/widgets/** — Used across 2+ features
- **features/X/presentation/widgets/** — Used only within feature X
- Promote from feature-specific to shared when reused across features

---

## Widget Extraction Patterns

### Private Widget Extraction (within same file)

When `build()` is too long, split into private widgets in the same file:

```dart
// BEFORE — monolithic build()
class OrderScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // 30 lines of header...
          // 40 lines of item list...
          // 20 lines of total section...
        ],
      ),
    );
  }
}

// AFTER — composed from focused widgets
class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Column(
        children: [
          _OrderHeader(),
          Expanded(child: _OrderItemList()),
          _OrderTotal(),
        ],
      ),
    );
  }
}

class _OrderHeader extends StatelessWidget { ... }
class _OrderItemList extends StatelessWidget { ... }
class _OrderTotal extends StatelessWidget { ... }
```

### Shared Widget Extraction

When the same widget pattern appears in 2+ places:

```dart
// BEFORE — duplicated in two screens
// screen_a.dart
Container(
  padding: const EdgeInsets.all(AppSpacing.md),
  decoration: BoxDecoration(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: AppRadius.borderMd,
    boxShadow: AppShadows.sm,
  ),
  child: child,
)

// AFTER — shared/widgets/app_card.dart
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: AppRadius.borderMd,
        boxShadow: AppShadows.sm,
      ),
      child: child,
    );
  }
}
```

### Parameterization over Duplication

```dart
// BAD — two nearly identical widgets
class PrimaryButton extends StatelessWidget { ... }
class SecondaryButton extends StatelessWidget { ... } // 90% same code

// GOOD — one widget with variants
enum AppButtonVariant { primary, secondary, text }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;

  @override
  Widget build(BuildContext context) { ... }
}
```

---

## Logic Extraction Patterns

### Extension Methods

```dart
// core/extensions/context_extensions.dart
extension BuildContextX on BuildContext {
  // Theme shortcuts
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;

  // l10n shortcut
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  // MediaQuery shortcuts
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;
  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  // Navigation shortcut
  void showAppSnackBar(String message) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
```

### Repository Pattern

```dart
// BEFORE — API calls scattered in state management
class UserNotifier extends _$UserNotifier {
  @override
  Future<User> build(String id) async {
    final response = await ref.read(dioProvider).get('/users/$id');
    return User.fromJson(response.data);
  }
}

// AFTER — centralized in repository
// features/user/data/user_repository.dart
class UserRepository {
  UserRepository(this._dio);
  final Dio _dio;

  Future<User> getUser(String id) async {
    final response = await _dio.get('/users/$id');
    return User.fromJson(response.data);
  }
}
```

---

## Pre-Write Search Protocol

Before writing ANY new widget or utility, execute this search:

```bash
# 1. Search for similar widget names
grep -r "class.*Widget\|class.*Screen\|class.*Page" lib/ --include="*.dart"

# 2. Search for similar function names
grep -r "def\|void\|Future.*fetch\|Future.*get\|Future.*load" lib/ --include="*.dart"

# 3. Search shared directories
ls lib/shared/widgets/ lib/core/extensions/ lib/core/utils/ 2>/dev/null

# 4. Search for existing patterns
grep -rn "PATTERN_YOU_ARE_ABOUT_TO_WRITE" lib/ --include="*.dart"
```

If a match is found:
1. Read the existing implementation
2. Determine if it can be reused as-is
3. If not, extend it with optional parameters rather than creating a duplicate

---

## Naming Conventions

| Type | Pattern | Example |
|------|---------|---------|
| Screen widget | `{Feature}Screen` | `OrderScreen` |
| Page (with route) | `{Feature}Page` | `OrderPage` |
| Shared widget | `App{Widget}` | `AppCard`, `AppButton` |
| Feature widget | `{Feature}{Widget}` | `OrderItemCard` |
| Extension | `{Type}X` | `BuildContextX`, `StringX` |
| Repository | `{Entity}Repository` | `UserRepository` |
| Provider | `{entity}{Action}Provider` | `userListProvider` |
| Validator | `{Field}Validator` | `EmailValidator` |
