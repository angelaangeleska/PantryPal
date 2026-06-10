# State Flow

## State Management Library

**Riverpod 2.x** — all state lives in providers declared at the top level
(outside any widget). Widgets access state via `ref.watch()` (reactive)
or `ref.read()` (one-shot, inside callbacks).

---

## Provider Graph

```
FirebaseAuth.instance
       │
       └─ authStateProvider  ─────────────────────────────────┐
       (StreamProvider<User?>)                                 │
              │                                               │
              ├─ routerProvider  (GoRouter redirect guard)    │
              │                                               │
              ├─ pantryItemsProvider(user.uid)                │
              │  (StreamProvider.family<List<PantryItem>>)    │
              │          │                                    │
              │          ├─ DashboardTab  (summary cards)     │
              │          ├─ PantryScreen  (item list)         │
              │          ├─ ShoppingTab   (expiring items)    │
              │          ├─ recipesProvider (reads items)     │
              │          └─ expiryNotificationProvider        │
              │                    │                          │
              │                    └─ NotificationService     │
              │                                               │
              └─ recipeServiceProvider                        │
                 (Provider<RecipeService>)                    │
                        │                                     │
                        └─ recipesProvider  ←────────────────┘
                           (AsyncNotifierProvider<List<Recipe>>)
                                  │
                                  └─ RecipesScreen
```

---

## Provider Types Used

| Provider type              | Used for                                       |
|----------------------------|------------------------------------------------|
| `StreamProvider`           | Firebase Auth state, Firestore real-time stream|
| `StreamProvider.family`    | Pantry items scoped per `userId`               |
| `Provider`                 | Singleton services (repositories, RecipeService)|
| `AsyncNotifierProvider`    | On-demand recipe generation with loading state |

---

## Pantry State Flow

Firestore maintains a real-time connection. Any write (add/update/delete)
immediately propagates through the stream to all widgets watching it.

```
User adds item via AddItemSheet
        │
        ▼
PantryRepository.addItem()  →  Firestore write
                                      │
                                      ▼
                          Firestore snapshot event
                                      │
                                      ▼
                    pantryItemsProvider emits new List<PantryItem>
                                      │
                          ┌───────────┼───────────┐
                          ▼           ▼           ▼
                    PantryScreen  Dashboard   ShoppingTab
                    (rebuilds)   (rebuilds)   (rebuilds)
                                      │
                                      ▼
                          expiryNotificationProvider
                          (re-schedules notifications)
```

---

## Recipe State Flow

Recipes are generated **on demand** (not automatic). The `RecipesNotifier`
holds the state and exposes a `generate()` method.

```
User taps "Генерирај рецепти"
        │
        ▼
RecipesNotifier.generate()
        │
        ├─ state = AsyncLoading()   →  RecipesScreen shows spinner
        │
        ├─ ref.read(pantryItemsProvider(uid))  ← reads current pantry
        │
        ├─ RecipeService.suggestRecipes(items)
        │       │
        │       └─ Groq API HTTP POST → JSON response
        │
        ├─ state = AsyncData(List<Recipe>)  →  RecipesScreen shows list
        │
        └─ on error: state = AsyncError(e)  →  RecipesScreen shows error
```

---

## Expiry Notification State Flow

`expiryNotificationProvider` is a side-effect provider — it has no
UI consumers. It exists purely to react to pantry changes and schedule
local notifications.

```
expiryNotificationProvider  (Provider<void>)
        │
        ├─ watches authStateProvider → gets current user
        ├─ watches pantryItemsProvider(uid) → gets current items
        │
        └─ on data: NotificationService.scheduleExpiryNotifications(items)
                    Schedules:
                    ├─ Immediate: if items expired today
                    ├─ Immediate: if items expiring in ≤3 days
                    └─ Daily 9:00 AM reminder: if any issues exist
```

This provider is activated once in `HomeScreen.initState()`:
```dart
Future.microtask(() => ref.read(expiryNotificationProvider));
```

---

## State Access Patterns

```dart
// REACTIVE — widget rebuilds when value changes
final items = ref.watch(pantryItemsProvider(userId));

// ONE-SHOT — inside button callbacks, does not rebuild widget
final repo = ref.read(pantryRepositoryProvider);
await repo.addItem(newItem);

// FUTURE/STREAM value extraction — safe null handling
final user = ref.watch(authStateProvider).valueOrNull;
```

---

## Key Files

| File                                                         | Role                              |
|--------------------------------------------------------------|-----------------------------------|
| `lib/features/auth/providers/auth_provider.dart`             | `authStateProvider`               |
| `lib/features/pantry/providers/pantry_provider.dart`         | `pantryItemsProvider`             |
| `lib/features/pantry/providers/expiry_notification_provider.dart` | Side-effect notification watcher |
| `lib/features/recipes/providers/recipes_provider.dart`       | `RecipesNotifier` + `recipesProvider` |
| `lib/core/router/app_router.dart`                            | `routerProvider` (watches auth)   |
