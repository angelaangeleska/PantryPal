# `lib/core/router/app_router.dart`

## Purpose

Defines the complete route table for the app and exposes a Riverpod
`routerProvider` that gives every widget tree access to the GoRouter instance.
Contains the authentication redirect guard that enforces route-level access
control based on Firebase Auth state.

---

## Responsibilities

- Declare all route path constants in `AppRoutes`.
- Create and configure the `GoRouter` instance (initial location, redirect
  guard, route builders).
- Watch `authStateProvider` so the router reacts whenever the user logs in or
  out and redirects automatically.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:flutter/material.dart` | `Scaffold`, `Text` (placeholder route) |
| `package:flutter_riverpod/flutter_riverpod.dart` | `Provider`, `ref.watch` |
| `package:go_router/go_router.dart` | `GoRouter`, `GoRoute`, `BuildContext` extensions |
| `features/auth/providers/auth_provider.dart` | `authStateProvider` |
| `features/auth/screens/login_screen.dart` | `LoginScreen` |
| `features/auth/screens/register_screen.dart` | `RegisterScreen` |
| `features/home/screens/home_screen.dart` | `HomeScreen` |
| `features/profile/screens/profile_screen.dart` | `ProfileScreen` |
| `features/scanner/screens/scanner_screen.dart` | `ScannerScreen` |
| `features/splash/screens/spalsh_screen.dart` | `SplashScreen` |
| `features/stores/screens/nearby_stores_screen.dart` | `NearbyStoresScreen` |

---

## Exports / Public API

### `AppRoutes`

Namespace class with all route path constants.

| Constant | Path | Auth required |
|----------|------|:---:|
| `splash` | `/` | No |
| `login` | `/login` | No |
| `register` | `/register` | No |
| `home` | `/home` | Yes |
| `scanner` | `/scanner` | Yes |
| `settings` | `/settings` | Yes (placeholder) |
| `profile` | `/profile` | Yes |
| `nearbyStores` | `/nearby-stores` | Yes |

### `routerProvider`

```dart
final routerProvider = Provider<GoRouter>((ref) { ... });
```

Riverpod `Provider` that holds the `GoRouter` singleton. Watched by `MyApp`.
Re-creates the router (and therefore re-evaluates the redirect) whenever
`authStateProvider` emits a new value.

---

## Redirect Guard Logic

```
redirect(context, state):
  isLoggedIn  = authState.valueOrNull != null
  isSplash    = matchedLocation == '/'
  isAuthRoute = matchedLocation in ['/login', '/register']

  isSplash          → null  (no redirect — splash handles itself)
  !isLoggedIn && !isAuthRoute → '/login'
  isLoggedIn && isAuthRoute   → '/home'
  otherwise                   → null (no redirect)
```

The splash screen is explicitly excluded from the guard so it can run its
3-second animation before `context.go(AppRoutes.login)` fires internally.

---

## Navigation Semantics

| Method | When to use |
|--------|------------|
| `context.push()` | All user-navigable screens (scanner, profile, stores, register) — back button works |
| `context.go()` | Only inside the redirect guard or `SplashScreen` — replaces the stack |

---

## Related Files

| File | Relationship |
|------|-------------|
| `main.dart` | Watches `routerProvider` via `ref.watch` |
| `features/auth/providers/auth_provider.dart` | Watched to drive redirect guard |
| `features/home/screens/home_screen.dart` | References `AppRoutes` constants for `context.push()` calls |
