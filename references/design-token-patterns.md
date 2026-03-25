# Design Token Patterns

## Table of Contents
- [Why Tokens](#why-tokens)
- [Color Tokens via ColorScheme](#color-tokens-via-colorscheme)
- [Custom Colors via ThemeExtension](#custom-colors-via-themeextension)
- [Typography Tokens](#typography-tokens)
- [Spacing and Sizing Tokens](#spacing-and-sizing-tokens)
- [Border Radius Tokens](#border-radius-tokens)
- [Shadow Tokens](#shadow-tokens)
- [Complete Theme Setup Example](#complete-theme-setup-example)

---

## Why Tokens

Hardcoded styles cause:
- Inconsistency across screens
- Painful theme changes (find & replace everywhere)
- No dark mode support
- Designer-developer disconnect

Tokens solve this by centralizing all design values.

---

## Color Tokens via ColorScheme

Use Material 3 `ColorScheme` as the primary color system:

```dart
// Define via seed color
final lightScheme = ColorScheme.fromSeed(
  seedColor: const Color(0xFF6750A4),
  brightness: Brightness.light,
);

final darkScheme = ColorScheme.fromSeed(
  seedColor: const Color(0xFF6750A4),
  brightness: Brightness.dark,
);

// Usage — ALWAYS use semantic names
Theme.of(context).colorScheme.primary
Theme.of(context).colorScheme.onPrimary
Theme.of(context).colorScheme.surface
Theme.of(context).colorScheme.error
```

### Color Usage Rules

| Purpose | Token | NOT this |
|---------|-------|----------|
| Primary action | `colorScheme.primary` | `Color(0xFF6200EE)` |
| Text on primary | `colorScheme.onPrimary` | `Colors.white` |
| Background | `colorScheme.surface` | `Colors.white` |
| Error state | `colorScheme.error` | `Colors.red` |
| Disabled | `colorScheme.onSurface.withValues(alpha: 0.38)` | `Colors.grey` |

---

## Custom Colors via ThemeExtension

For app-specific colors not covered by `ColorScheme`:

```dart
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.success,
    required this.warning,
    required this.info,
    required this.cardBackground,
    required this.shimmer,
  });

  final Color success;
  final Color warning;
  final Color info;
  final Color cardBackground;
  final Color shimmer;

  // Light theme instance
  static const light = AppColors(
    success: Color(0xFF4CAF50),
    warning: Color(0xFFFFC107),
    info: Color(0xFF2196F3),
    cardBackground: Color(0xFFF5F5F5),
    shimmer: Color(0xFFE0E0E0),
  );

  // Dark theme instance
  static const dark = AppColors(
    success: Color(0xFF81C784),
    warning: Color(0xFFFFD54F),
    info: Color(0xFF64B5F6),
    cardBackground: Color(0xFF1E1E1E),
    shimmer: Color(0xFF2C2C2C),
  );

  @override
  AppColors copyWith({
    Color? success,
    Color? warning,
    Color? info,
    Color? cardBackground,
    Color? shimmer,
  }) {
    return AppColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      cardBackground: cardBackground ?? this.cardBackground,
      shimmer: shimmer ?? this.shimmer,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      shimmer: Color.lerp(shimmer, other.shimmer, t)!,
    );
  }
}

// Usage via extension for convenience
extension AppColorsX on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}

// In widgets:
Container(color: context.appColors.success)
```

---

## Typography Tokens

Use Material 3 `TextTheme` and customize:

```dart
// Define custom text theme
final appTextTheme = TextTheme(
  displayLarge: GoogleFonts.pretendard(
    fontSize: 57, fontWeight: FontWeight.w400, letterSpacing: -0.25,
  ),
  headlineLarge: GoogleFonts.pretendard(
    fontSize: 32, fontWeight: FontWeight.w600,
  ),
  titleLarge: GoogleFonts.pretendard(
    fontSize: 22, fontWeight: FontWeight.w500,
  ),
  titleMedium: GoogleFonts.pretendard(
    fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: 0.15,
  ),
  bodyLarge: GoogleFonts.pretendard(
    fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: 0.5,
  ),
  bodyMedium: GoogleFonts.pretendard(
    fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: 0.25,
  ),
  labelLarge: GoogleFonts.pretendard(
    fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1,
  ),
);

// Usage
Text('Title', style: Theme.of(context).textTheme.titleLarge)
```

### Custom Typography via ThemeExtension

For text styles beyond Material's `TextTheme`:

```dart
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.caption,
    required this.overline,
    required this.badge,
  });

  final TextStyle caption;
  final TextStyle overline;
  final TextStyle badge;

  static final instance = AppTypography(
    caption: GoogleFonts.pretendard(fontSize: 11, fontWeight: FontWeight.w400),
    overline: GoogleFonts.pretendard(fontSize: 10, fontWeight: FontWeight.w600,
        letterSpacing: 1.5),
    badge: GoogleFonts.pretendard(fontSize: 10, fontWeight: FontWeight.w700),
  );

  @override
  AppTypography copyWith({TextStyle? caption, TextStyle? overline, TextStyle? badge}) {
    return AppTypography(
      caption: caption ?? this.caption,
      overline: overline ?? this.overline,
      badge: badge ?? this.badge,
    );
  }

  @override
  AppTypography lerp(AppTypography? other, double t) {
    if (other is! AppTypography) return this;
    return AppTypography(
      caption: TextStyle.lerp(caption, other.caption, t)!,
      overline: TextStyle.lerp(overline, other.overline, t)!,
      badge: TextStyle.lerp(badge, other.badge, t)!,
    );
  }
}
```

---

## Spacing and Sizing Tokens

Define as `abstract final class` with `static const`:

```dart
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;
}

// Usage
Padding(padding: const EdgeInsets.all(AppSpacing.md))
SizedBox(height: AppSpacing.sm)
```

For `EdgeInsets` shortcuts:

```dart
abstract final class AppInsets {
  static const screenH = EdgeInsets.symmetric(horizontal: AppSpacing.md);
  static const screenAll = EdgeInsets.all(AppSpacing.md);
  static const cardPadding = EdgeInsets.all(AppSpacing.lg);
  static const listItemPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: AppSpacing.sm,
  );
}
```

---

## Border Radius Tokens

```dart
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;

  static final borderXs = BorderRadius.circular(xs);
  static final borderSm = BorderRadius.circular(sm);
  static final borderMd = BorderRadius.circular(md);
  static final borderLg = BorderRadius.circular(lg);
  static final borderXl = BorderRadius.circular(xl);
  static final borderFull = BorderRadius.circular(full);
}
```

---

## Shadow Tokens

```dart
abstract final class AppShadows {
  static const sm = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
  ];
  static const md = [
    BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 4)),
  ];
  static const lg = [
    BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 8)),
  ];
}
```

---

## Complete Theme Setup Example

```dart
ThemeData buildLightTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF6750A4),
    brightness: Brightness.light,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    textTheme: appTextTheme,
    extensions: const [
      AppColors.light,
      AppTypography.instance,
    ],
    // Component themes using tokens
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: AppRadius.borderSm),
      contentPadding: AppInsets.listItemPadding,
    ),
  );
}

// In MaterialApp
MaterialApp(
  theme: buildLightTheme(),
  darkTheme: buildDarkTheme(),
  themeMode: ThemeMode.system,
)
```
