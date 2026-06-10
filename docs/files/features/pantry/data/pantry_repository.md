# `lib/features/pantry/data/pantry_repository.dart`

## Purpose

Stateless repository that translates between the app's `PantryItem` domain
model and Cloud Firestore. All Firestore read/write operations for pantry
items are centralised here.

---

## Responsibilities

- Build the per-user Firestore collection reference
  (`users/{userId}/pantry`).
- Stream real-time updates to the pantry item list (ordered by `createdAt`
  descending).
- Perform one-time fetches of the full item list.
- Add, update, and delete individual items.
- Generate UUIDs for new items via the `uuid` package.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:cloud_firestore/cloud_firestore.dart` | `FirebaseFirestore`, `CollectionReference`, `DocumentSnapshot` |
| `package:uuid/uuid.dart` | `Uuid().v4()` — generate Firestore document IDs |
| `../models/pantry_item.dart` | `PantryItem.fromFirestore()`, `toFirestore()` |

---

## Exports / Public API

### `PantryRepository`

| Method | Signature | Description |
|--------|-----------|-------------|
| `watchItems` | `Stream<List<PantryItem>> watchItems(String userId)` | Real-time Firestore stream, ordered by `createdAt` descending |
| `getItems` | `Future<List<PantryItem>> getItems(String userId)` | One-time fetch, same ordering |
| `addItem` | `Future<void> addItem(PantryItem item)` | Writes a new document; generates UUID if `item.id` is empty |
| `updateItem` | `Future<void> updateItem(PantryItem item)` | Updates an existing document using `item.id` |
| `deleteItem` | `Future<void> deleteItem({required String userId, required String itemId})` | Deletes a document by ID |

---

## Firestore Path

```
users/
  {userId}/
    pantry/
      {itemId}/  ← each PantryItem
```

The helper `_userPantry(userId)` returns the `pantry` collection reference
for the given user.

---

## Key Behaviour

### `addItem`

```dart
Future<void> addItem(PantryItem item) async {
  final id = item.id.isEmpty ? _uuid.v4() : item.id;
  await _userPantry(item.userId).doc(id).set(item.toFirestore());
}
```

If `item.id` is empty (new item from `AddItemSheet`), a v4 UUID is generated.
If the scanner pre-populates an item with `id: ''`, the same logic applies.

### `watchItems`

Returns a live Firestore `snapshots()` stream. Any write to the collection
(from any method) automatically propagates to all active listeners via
Firestore's gRPC streaming connection.

---

## Execution Flow

```
watchItems(userId)
  └─ _userPantry(userId).orderBy('createdAt', descending: true).snapshots()
       └─ map → List<PantryItem> via fromFirestore()

addItem(item)
  ├─ id = item.id.isEmpty ? uuid.v4() : item.id
  └─ _userPantry(item.userId).doc(id).set(item.toFirestore())

updateItem(item)
  └─ _userPantry(item.userId).doc(item.id).update(item.toFirestore())

deleteItem(userId, itemId)
  └─ _userPantry(userId).doc(itemId).delete()
```

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/pantry/providers/pantry_provider.dart` | Instantiates via `pantryRepositoryProvider`; calls `watchItems` |
| `features/pantry/screens/add_item_sheet.dart` | Calls `addItem` / `updateItem` |
| `features/pantry/screens/pantry_screen.dart` | Calls `deleteItem` |
| `features/pantry/models/pantry_item.dart` | Domain model used in all method signatures |
