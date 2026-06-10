# `lib/main.dart`

## Purpose

Application entry point. Bootstraps all platform services (Firebase, local
notifications) before the Flutter widget tree is created, then mounts the
Riverpod `ProviderScope` and the root widget.

---

## Responsibilities

- Call `WidgetsFlutterBinding.ensureInitialized()` so platform channels are
  ready before any `async` work runs.
- Initialize Firebase via `Firebase.initializeApp()` with platform-specific
  options from `firebase_options.dart`.
- Initialize the `NotificationService` singleton so the notification plugin is
  configured at startup.
- Wrap the entire app in `ProviderScope` (required for Riverpod to work).
- Define `MyApp`, the root `ConsumerWidget` that drives routing.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:firebase_core/firebase_core.dart` | `Firebase.initializeApp()` |
| `package:flutter/material.dart` | Flutter widget toolkit |
| `package:flutter_riverpod/flutter_riverpod.dart` | `ProviderScope`, `ConsumerWidget` |
| `core/router/app_router.dart` | `routerProvider` |
| `core/services/notification_service.dart` | `NotificationService()` |
| `firebase_options.dart` | `DefaultFirebaseOptions.currentPlatform` |

---

## Exports / Public API

None — this file is the program entry point, not a library.

---

## Important Functions / Classes

### `main()` — `Future<void>`

Async top-level function. Sequential steps:
1. `WidgetsFlutterBinding.ensureInitialized()`
2. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
3. `NotificationService().initialize()`
4. `runApp(const ProviderScope(child: MyApp()))`

### `MyApp` — `ConsumerWidget`

Root widget. Watches `routerProvider` with `ref.watch()` so the router is
rebuilt only when the auth state actually changes. Returns `MaterialApp.router`
configured with the GoRouter instance.

```dart
class MyApp extends ConsumerWidget {
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'PantryPal',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    );
  }
}
```

---

## Execution Flow

```
app launch
  └─ main()
       ├─ ensureInitialized()
       ├─ Firebase.initializeApp()
       ├─ NotificationService().initialize()
       └─ runApp(ProviderScope → MyApp)
                               └─ watch(routerProvider) → MaterialApp.router
```

---

## Related Files

| File | Relationship |
|------|-------------|
| `firebase_options.dart` | Provides `DefaultFirebaseOptions` |
| `core/router/app_router.dart` | Provides `routerProvider` |
| `core/services/notification_service.dart` | Initialized here |
