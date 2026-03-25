# Platform-Specific UI Checklist

## Table of Contents
- [iOS Considerations](#ios-considerations)
- [Android Considerations](#android-considerations)
- [Shared Considerations](#shared-considerations)
- [Platform Detection Patterns](#platform-detection-patterns)
- [Screen-Level Template](#screen-level-template)

---

## iOS Considerations

### SafeArea

Every top-level screen MUST handle safe area insets:

```dart
// Top: status bar, Dynamic Island, notch
// Bottom: home indicator (iPhone X+)
Scaffold(
  body: SafeArea(
    child: content,
  ),
)
```

When using `CustomScrollView` or `Sliver` widgets:
```dart
CustomScrollView(
  slivers: [
    SliverSafeArea(
      sliver: SliverList(...),
    ),
  ],
)
```

### When NOT to use SafeArea

- `Scaffold` with `AppBar` already handles top safe area
- Full-screen images/maps — use `MediaQuery.paddingOf(context)` for manual control
- Bottom sheets — system handles safe area automatically
- `BottomNavigationBar` / `NavigationBar` — already safe-area aware

### iOS-Specific Behaviors

| Feature | Handling |
|---------|----------|
| **Large title navigation** | Use `CupertinoSliverNavigationBar` for iOS-style large titles |
| **Swipe back gesture** | Enabled by default with `CupertinoPageRoute`; do not block left-edge swipe |
| **Scroll-to-top** | Status bar tap scrolls to top — ensure `PrimaryScrollController` is set |
| **Haptic feedback** | Use `HapticFeedback.lightImpact()` for list reorder, toggle |
| **Home indicator** | On bottom-sheet-heavy screens, set `SystemChrome.setPreferredOrientations` |
| **Keyboard dismiss** | iOS keyboard has no built-in dismiss; add `GestureDetector` with `FocusScope.of(context).unfocus()` |

### iOS Version Constraints

```ruby
# ios/Podfile — check this matches package requirements
platform :ios, '13.0'  # minimum commonly required
```

Common package minimums:
- `firebase_core` → iOS 13.0+
- `google_maps_flutter` → iOS 14.0+
- `local_auth` → iOS 12.0+
- `camera` → iOS 12.0+

---

## Android Considerations

### System Navigation Bar

Android has three navigation modes. Handle ALL:

```dart
// 1. 3-button navigation (back, home, recent) — fixed bar at bottom
// 2. 2-button navigation (pill + back) — smaller bar
// 3. Gesture navigation — transparent overlay, swipe from edges

// Make content extend behind system bars:
SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

// Set transparent navigation bar:
SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
));
```

### Back Button / Gesture Handling

```dart
// Handle Android back button/gesture with PopScope
PopScope(
  canPop: false,
  onPopInvokedWithResult: (didPop, result) {
    if (didPop) return;
    // Show confirmation dialog, save draft, etc.
    _showExitConfirmation(context);
  },
  child: Scaffold(...),
)
```

### Android-Specific Behaviors

| Feature | Handling |
|---------|----------|
| **Edge-to-edge** | Set `SystemUiMode.edgeToEdge` + transparent nav bar |
| **Splash screen** | Use `flutter_native_splash` — Android 12+ has its own splash API |
| **Keyboard overlap** | `resizeToAvoidBottomInset: true` (Scaffold default) |
| **Back gesture (Android 14+)** | Predictive back; use `PopScope` not `WillPopScope` (deprecated) |
| **Display cutout** | Handled by SafeArea — same as iOS notch |
| **Foldable devices** | Test with `MediaQuery.sizeOf(context)` for responsive layout |

### Android Version Constraints

```groovy
// android/app/build.gradle
android {
    defaultConfig {
        minSdkVersion 23  // Android 6.0 — check package requirements
        targetSdkVersion 34
    }
}
```

Common package minimums:
- `firebase_core` → minSdk 21+
- `google_maps_flutter` → minSdk 21+
- `local_auth` → minSdk 23+ (biometric)
- `camera` → minSdk 21+
- `file_picker` → minSdk 21+

---

## Shared Considerations

### Keyboard Handling

```dart
// Detect keyboard visibility
final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
final isKeyboardOpen = keyboardHeight > 0;

// Scroll to focused field
Scrollable.ensureVisible(
  context,
  duration: const Duration(milliseconds: 300),
  curve: Curves.easeInOut,
);
```

### Orientation

```dart
// Lock orientation if needed
SystemChrome.setPreferredOrientations([
  DeviceOrientation.portraitUp,
  DeviceOrientation.portraitDown,
]);

// Respond to orientation changes
OrientationBuilder(
  builder: (context, orientation) {
    return orientation == Orientation.portrait
        ? _buildPortrait()
        : _buildLandscape();
  },
)
```

### Status Bar Styling

```dart
// Per-screen status bar style
AnnotatedRegion<SystemUiOverlayStyle>(
  value: SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,   // Android
    statusBarBrightness: Brightness.light,       // iOS
  ),
  child: Scaffold(...),
)
```

---

## Platform Detection Patterns

```dart
// Prefer theme-based detection over dart:io
import 'dart:io' show Platform;

// For UI differences (Cupertino vs Material)
final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

// For platform capabilities (camera, biometric)
if (Platform.isIOS) {
  // iOS-specific API call
} else if (Platform.isAndroid) {
  // Android-specific API call
}

// Adaptive widgets (automatically switch per platform)
Switch.adaptive(value: v, onChanged: onChanged)
CircularProgressIndicator.adaptive()
```

---

## Screen-Level Template

Every new screen should start from this structure:

```dart
class ExampleScreen extends StatelessWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.exampleTitle),
      ),
      body: SafeArea(
        top: false, // AppBar already handles top
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(), // dismiss keyboard
          child: const _ExampleBody(),
        ),
      ),
    );
  }
}
```
