# Dependency Relationships

## Module Dependency Graph

Arrows show "depends on" (imports from / watches provider of).

```
splash ──────────────────────────────→ core/router

auth ────────────────────────────────→ (nothing in features/)
  └─ provides: authStateProvider
               authRepositoryProvider

pantry ──────────────────────────────→ auth (authStateProvider)
  └─ provides: pantryItemsProvider
               pantryRepositoryProvider
               expiryNotificationProvider → core/notification_service

recipes ─────────────────────────────→ auth (authStateProvider)
         ────────────────────────────→ pantry (pantryItemsProvider)
         ────────────────────────────→ core/config (ApiKeys.groq)

scanner ─────────────────────────────→ auth (authStateProvider)
         ────────────────────────────→ pantry/screens (AddItemSheet)
         ────────────────────────────→ core/config (no API key needed)

stores ──────────────────────────────→ (nothing in features/)

profile ─────────────────────────────→ auth (authStateProvider, authRepositoryProvider)

home ────────────────────────────────→ auth (authStateProvider)
      ──────────────────────────────→ pantry (pantryItemsProvider, expiryNotificationProvider)
      ──────────────────────────────→ pantry/screens (PantryScreen, AddItemSheet via tab)
      ──────────────────────────────→ recipes/screens (RecipesScreen via tab)
      ──────────────────────────────→ core/router (AppRoutes)

core/router ─────────────────────────→ auth (authStateProvider)
             ────────────────────────→ all screen widgets (imports to build routes)
```

---

## Dependency Matrix

| Module    | auth | pantry | recipes | scanner | stores | profile | home | core |
|-----------|:----:|:------:|:-------:|:-------:|:------:|:-------:|:----:|:----:|
| auth      | —    |        |         |         |        |         |      | ✓    |
| pantry    | ✓    | —      |         |         |        |         |      | ✓    |
| recipes   | ✓    | ✓      | —       |         |        |         |      | ✓    |
| scanner   | ✓    | ✓      |         | —       |        |         |      | ✓    |
| stores    |      |        |         |         | —      |         |      | ✓    |
| profile   | ✓    |        |         |         |        | —       |      |      |
| home      | ✓    | ✓      |         |         |        |         | —    | ✓    |
| core      |      |        |         |         |        |         |      | —    |

---

## External Dependency Graph

```
                    ┌─────────────────────────┐
                    │      Firebase Auth        │
                    │  (sign in / sign out)     │
                    └───────────┬─────────────┘
                                │
                         authStateProvider
                                │
             ┌──────────────────┼──────────────────┐
             ▼                  ▼                   ▼
    ┌─────────────────┐  ┌──────────┐     ┌────────────────┐
    │ Cloud Firestore  │  │GoRouter  │     │ ProfileScreen  │
    │  (pantry items) │  │(redirect)│     │ (display name) │
    └────────┬────────┘  └──────────┘     └────────────────┘
             │
    pantryItemsProvider
             │
     ┌───────┼──────────┐
     ▼       ▼          ▼
  PantryUI  Dashboard  RecipesNotifier
                            │
                            ▼
                   ┌─────────────────┐
                   │   Groq API       │
                   │ llama-3.3-70b    │
                   └─────────────────┘

ScannerScreen
     │
     ▼
OpenFoodFacts API ──→ AddItemSheet ──→ Firestore

NearbyStoresScreen
     │
     ├─ Geolocator (device GPS)
     │
     └─ Overpass API (OSM) ──→ flutter_map tiles
```

---

## Flutter Package Dependencies

```
pubspec.yaml
├── flutter_riverpod       ← state management
├── go_router              ← navigation
├── firebase_core          ← Firebase init
├── firebase_auth          ← authentication
├── cloud_firestore        ← database
├── mobile_scanner         ← camera + barcode
├── geolocator             ← device GPS
├── flutter_map            ← interactive map widget
├── latlong2               ← coordinate model for flutter_map
├── dio                    ← HTTP client (Groq + OpenFoodFacts)
├── flutter_local_notifications ← push notifications
├── timezone               ← required by local notifications scheduling
├── hive_flutter           ← local storage (available, currently unused)
├── uuid                   ← UUID generation for Firestore document IDs
└── intl                   ← date/number formatting
```

---

## Key Architectural Constraints

1. **`authStateProvider` is the single source of truth for user identity.**
   Every feature that needs `userId` reads it from here, never from
   a local variable or singleton.

2. **Repositories are stateless.** They hold no data — they only translate
   between the app's domain models and external APIs/Firestore.

3. **Screens never call repositories directly.** Screens read from providers;
   providers read from repositories. This keeps UI code clean and testable.

4. **`core/` has zero dependencies on `features/`.** Data flows one way:
   `features/` → `core/`, never the reverse.

5. **Real-time data (Firestore) vs on-demand data (Groq).**
   Pantry items use a live stream — always fresh, no refresh needed.
   Recipes are generated only when the user explicitly requests them.
