# `lib/features/pantry/providers/pantry_provider.dart`

## Purpose

Declares the two Riverpod providers that expose pantry data to the widget
tree: a singleton repository provider and a per-user real-time stream
provider.

---

## Responsibilities

- Create and hold a single `PantryRepository` instance via
  `pantryRepositoryProvider`.
- Stream the live list of pantry items for any given `userId` via
  `pantryItemsProvider`.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:flutter_riverpod/flutter_riverpod.dart` | `Provider`, `StreamProvider.family` |
| `../data/pantry_repository.dart` | `PantryRepository` |
| `../models/pantry_item.dart` | `PantryItem` (generic type parameter) |

---

## Exports / Public API

### `pantryRepositoryProvider`

```dart
final pantryRepositoryProvider = Provider<PantryRepository>((ref) {
  return PantryRepository();
});
```

Singleton. Used by `AddItemSheet` (`addItem`, `updateItem`) and
`PantryScreen` (`deleteItem`).

### `pantryItemsProvider`

```dart
final pantryItemsProvider =
    StreamProvider.family<List<PantryItem>, String>((ref, userId) {
  return ref.watch(pantryRepositoryProvider).watchItems(userId);
});
```

`StreamProvider.family` — creates a separate provider instance per `userId`
string. Scoping by `userId` means:
- Items only load when a user is known.
- The stream is automatically disposed and recreated if the user changes.

Emits `AsyncLoading → AsyncData(List<PantryItem>)` and keeps updating on
every Firestore write.

---

## Usage Pattern

```dart
// In any ConsumerWidget / ConsumerStatefulWidget:
final user = ref.watch(authStateProvider).valueOrNull;
if (user != null) {
  final itemsAsync = ref.watch(pantryItemsProvider(user.uid));
  itemsAsync.when(
    loading: () => ...,
    error: (e, _) => ...,
    data: (items) => ...,
  );
}
```

---

## Consumers

| File | Access |
|------|--------|
| `features/home/screens/home_screen.dart` | `ref.watch(pantryItemsProvider(user.uid))` — dashboard + shopping tab |
| `features/pantry/screens/pantry_screen.dart` | `ref.watch(pantryItemsProvider(userId))` — full item list |
| `features/pantry/providers/expiry_notification_provider.dart` | `ref.watch(pantryItemsProvider(user.uid))` — side-effect |
| `features/recipes/providers/recipes_provider.dart` | `ref.read(pantryItemsProvider(user.uid))` — snapshot for recipe generation |

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/pantry/data/pantry_repository.dart` | Consumed by both providers |
| `features/pantry/models/pantry_item.dart` | Generic type parameter of `pantryItemsProvider` |
