# Module Boundaries

Each feature module owns a specific domain. Modules communicate only
through Riverpod providers — never through direct widget or repository
references across feature boundaries.

---

## Module Overview

```
┌──────────────────────────────────────────────────────────────────┐
│                            core/                                  │
│  router  │  services/notification  │  config/api_keys            │
└──────────────────────────────────────────────────────────────────┘
        ▲ used by all features

┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌────────────┐
│    auth/    │  │   pantry/   │  │  recipes/   │  │  scanner/  │
│             │  │             │  │             │  │            │
│ AuthRepo    │  │ PantryRepo  │  │ RecipeSvc   │  │ ProductRepo│
│ authState   │  │ pantryItems │  │ recipes     │  │            │
│ Provider    │  │ Provider    │  │ Notifier    │  │            │
└─────────────┘  └─────────────┘  └─────────────┘  └────────────┘

┌─────────────┐  ┌─────────────┐  ┌─────────────┐
│   stores/   │  │  profile/   │  │   splash/   │
│             │  │             │  │             │
│ StoresRepo  │  │ (reads auth │  │ (UI only)   │
│ location    │  │  provider)  │  │             │
│ Provider    │  │             │  │             │
└─────────────┘  └─────────────┘  └─────────────┘
```

---

## Module Responsibilities

### `core/`
- **router** — Defines all named routes and the auth redirect guard.
  Owns the `routerProvider`.
- **services/notification_service** — Manages `flutter_local_notifications`.
  Schedules and cancels expiry notifications. No UI logic.
- **config/api_keys** — Single file holding all external API credentials.

**Rule:** `core/` never imports from `features/`.

---

### `auth/`

| Layer     | Responsibility                                             |
|-----------|------------------------------------------------------------|
| `data/`   | `AuthRepository` — wraps Firebase Auth sign-in/out methods |
| `providers/` | `authStateProvider` — exposes `Stream<User?>` via Riverpod |
| `screens/`| `LoginScreen`, `RegisterScreen` — form UI, error handling  |

**Exports to other modules:** `authStateProvider`, `authRepositoryProvider`  
**Imports from:** nothing in `features/`

---

### `pantry/`

| Layer     | Responsibility                                                  |
|-----------|-----------------------------------------------------------------|
| `models/` | `PantryItem` — data class with Firestore serialization + computed properties (`isExpired`, `expiresSoon`) |
| `data/`   | `PantryRepository` — Firestore CRUD + real-time stream          |
| `providers/` | `pantryItemsProvider` (scoped by userId), `expiryNotificationProvider` (side-effect) |
| `screens/`| `PantryScreen` (list + search), `AddItemSheet` (add/edit form)  |

**Exports to other modules:** `pantryItemsProvider`, `PantryItem` model  
**Imports from:** `auth/providers` (for `userId`)

---

### `recipes/`

| Layer      | Responsibility                                                       |
|------------|----------------------------------------------------------------------|
| `models/`  | `Recipe` — data class with `availableIngredients` cross-reference    |
| `data/`    | `RecipeService` — builds Groq prompt, calls API, parses JSON         |
| `providers/` | `RecipesNotifier` — manages loading/data/error state, exposes `generate()` |
| `screens/` | `RecipesScreen` — shows recipe cards with expandable steps           |

**Exports to other modules:** nothing  
**Imports from:** `auth/providers`, `pantry/providers`

---

### `scanner/`

| Layer     | Responsibility                                                    |
|-----------|-------------------------------------------------------------------|
| `data/`   | `ProductLookupRepository` — calls OpenFoodFacts API, maps category|
| `screens/`| `ScannerScreen` — camera overlay, barcode detection, opens `AddItemSheet` |

**Exports to other modules:** nothing  
**Imports from:** `auth/providers`, `pantry/screens` (AddItemSheet)

---

### `stores/`

| Layer      | Responsibility                                                  |
|------------|-----------------------------------------------------------------|
| `models/`  | `Store` — data class (name, type, location, hours, address)     |
| `data/`    | `StoresRepository` — Overpass API query, result parsing         |
| `providers/`| `userLocationProvider`, `nearbyStoresProvider`                 |
| `screens/` | `NearbyStoresScreen` — flutter_map with store markers + info card |

**Exports to other modules:** nothing  
**Imports from:** nothing in `features/`

---

### `profile/`

| Layer     | Responsibility                                        |
|-----------|-------------------------------------------------------|
| `screens/`| `ProfileScreen` — displays user info, logout button   |

**Exports to other modules:** nothing  
**Imports from:** `auth/providers`

---

### `home/`

| Layer     | Responsibility                                                       |
|-----------|----------------------------------------------------------------------|
| `screens/`| `HomeScreen` — bottom nav tab container, `_DashboardTab` with summary cards, quick actions |

**Exports to other modules:** nothing  
**Imports from:** `auth/providers`, `pantry/providers`, `pantry/screens`, `recipes/screens`

---

### `splash/`

| Layer     | Responsibility                                    |
|-----------|---------------------------------------------------|
| `screens/`| `SplashScreen` — animated logo, then `/login`     |

**Exports to other modules:** nothing  
**Imports from:** nothing in `features/`

---

## Cross-Module Communication Rules

| Allowed                                          | Not Allowed                              |
|--------------------------------------------------|------------------------------------------|
| Feature A watches a provider from Feature B      | Feature A instantiates Feature B's repo  |
| Feature A pushes to Feature B's screen via router| Feature A imports Feature B's widgets directly |
| `core/` provides shared infrastructure           | `core/` imports from `features/`         |
