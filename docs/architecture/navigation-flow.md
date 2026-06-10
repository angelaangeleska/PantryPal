# Navigation Flow

## Router

Navigation is handled by **GoRouter** (`lib/core/router/app_router.dart`).
The router instance is exposed as `routerProvider` (a Riverpod `Provider<GoRouter>`)
and watched directly by `MyApp`.

---

## Route Table

| Route constant          | Path              | Screen                  | Auth required |
|-------------------------|-------------------|-------------------------|---------------|
| `AppRoutes.splash`      | `/`               | SplashScreen            | No            |
| `AppRoutes.login`       | `/login`          | LoginScreen             | No            |
| `AppRoutes.register`    | `/register`       | RegisterScreen          | No            |
| `AppRoutes.home`        | `/home`           | HomeScreen              | Yes           |
| `AppRoutes.scanner`     | `/scanner`        | ScannerScreen           | Yes           |
| `AppRoutes.profile`     | `/profile`        | ProfileScreen           | Yes           |
| `AppRoutes.nearbyStores`| `/nearby-stores`  | NearbyStoresScreen      | Yes           |
| `AppRoutes.settings`    | `/settings`       | *(placeholder)*         | Yes           |

---

## Screen Map

```
/splash  (auto-redirects)
    │
    ├──[not logged in]──→  /login
    │                          └──→  /register  (push, back returns to login)
    │
    └──[logged in]──→  /home
                          │
                          ├── Tab 0: Dashboard
                          │       ├── [profile avatar]  ──push──→  /profile
                          │       ├── [Скенирај]         ──push──→  /scanner
                          │       └── [Продавници]       ──push──→  /nearby-stores
                          │
                          ├── Tab 1: Шпајз (PantryScreen)
                          │       └── [FAB / scan icon]  ──push──→  /scanner
                          │
                          ├── Tab 2: Рецепти (RecipesScreen)
                          │
                          └── Tab 3: Набавки (ShoppingTab)
```

---

## Navigation Methods

The app uses **two navigation methods** with distinct semantics:

### `context.push()` — used for overlay screens
Pushes a new screen on top of the existing stack.
The back button (hardware + AppBar) returns to the previous screen.

Used for:
- `/scanner` — opened from Dashboard or Шпајз FAB
- `/profile` — opened from Dashboard profile avatar
- `/nearby-stores` — opened from Dashboard quick action
- `/register` — opened from Login screen

### `context.go()` — used for auth transitions only
Replaces the entire navigation stack.
Used only inside GoRouter's redirect guard for auth-driven navigation
(e.g., after logout → `/login`, after login → `/home`).

> **Rule:** Never use `context.go()` for screens the user should be able
> to return from. Always use `context.push()` for those.

---

## Tab Navigation

`HomeScreen` manages its own internal tab state with a simple integer index.
Tabs are **not GoRouter routes** — they are `IndexedStack`-style widgets
held in the `_HomeScreenState`.

```dart
// HomeScreen builds screens list in build() so callbacks can reference setState
final screens = [
  _DashboardTab(onTabChange: _changeTab),  // can switch to any tab
  const _PantryTab(),
  const _RecipesTab(),
  const _ShoppingTab(),
];
```

`_DashboardTab` receives an `onTabChange` callback so its quick-action
buttons can switch the active tab (e.g., "Рецепти" button → tab index 2).

---

## Back Navigation

| Screen         | Back action             | Method                     |
|----------------|-------------------------|----------------------------|
| RegisterScreen | Back to LoginScreen     | `Navigator.pop(context)`   |
| ScannerScreen  | Back to previous screen | `context.pop()`            |
| ProfileScreen  | Back to HomeScreen      | AppBar auto back button    |
| NearbyStores   | Back to HomeScreen      | AppBar auto back button    |

---

## Key Files

| File                              | Role                                        |
|-----------------------------------|---------------------------------------------|
| `lib/core/router/app_router.dart` | All routes, redirect guard, routerProvider  |
| `lib/features/home/screens/home_screen.dart` | Tab state management              |
