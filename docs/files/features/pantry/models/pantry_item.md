# `lib/features/pantry/models/pantry_item.dart`

## Purpose

Immutable data class that represents a single item in the user's pantry.
Handles serialisation to/from Firestore, provides a `copyWith` factory for
immutable updates, and exposes computed expiry-status properties.

---

## Responsibilities

- Model all pantry-item fields: name, quantity, unit, category, dates.
- Deserialise a Firestore `DocumentSnapshot` into a typed `PantryItem`.
- Serialise a `PantryItem` back into the `Map<String, dynamic>` format
  expected by Firestore.
- Compute `isExpired` and `expiresSoon` without requiring repository access.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:cloud_firestore/cloud_firestore.dart` | `DocumentSnapshot`, `Timestamp` |

---

## Exports / Public API

### `PantryItem`

#### Fields

| Field | Type | Notes |
|-------|------|-------|
| `id` | `String` | Firestore document ID; empty string (`''`) for new unsaved items |
| `userId` | `String` | Firebase Auth UID of the owner |
| `name` | `String` | Product name |
| `quantity` | `double` | Numeric amount |
| `unit` | `String` | Unit label (`кг`, `г`, `л`, `мл`, `број`, `пакет`, `кутија`) |
| `category` | `String` | Macedonian category name |
| `expiryDate` | `DateTime?` | Optional — `null` means no expiry set |
| `createdAt` | `DateTime` | Timestamp of when the item was added |

#### Computed Properties

| Property | Returns | Logic |
|----------|---------|-------|
| `isExpired` | `bool` | `expiryDate != null && expiryDate!.isBefore(DateTime.now())` |
| `expiresSoon` | `bool` | `expiryDate` is 0–3 days in the future (not already expired) |

#### Factory Constructors / Methods

| Method | Description |
|--------|-------------|
| `PantryItem.fromFirestore(DocumentSnapshot doc)` | Deserialises from Firestore; converts `Timestamp` → `DateTime` |
| `toFirestore() → Map<String, dynamic>` | Serialises to Firestore format; converts `DateTime` → `Timestamp` |
| `copyWith({...}) → PantryItem` | Returns a new instance with selected fields replaced |

---

## Firestore Schema

```
{
  userId:     string,
  name:       string,
  quantity:   number,
  unit:       string,
  category:   string,
  expiryDate: timestamp | null,
  createdAt:  timestamp
}
```

The document ID is not stored in the document body — it is pulled from
`doc.id` in `fromFirestore`.

---

## Expiry Logic Detail

```dart
bool get isExpired {
  if (expiryDate == null) return false;
  return expiryDate!.isBefore(DateTime.now());  // past today
}

bool get expiresSoon {
  if (expiryDate == null) return false;
  final daysLeft = expiryDate!.difference(DateTime.now()).inDays;
  return daysLeft >= 0 && daysLeft <= 3;        // today through 3 days out
}
```

Note: a product expiring today (`daysLeft == 0`) satisfies `expiresSoon`
but not `isExpired` until `expiryDate` is in the past.

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/pantry/data/pantry_repository.dart` | Creates `PantryItem` via `fromFirestore`; calls `toFirestore()` |
| `features/pantry/providers/pantry_provider.dart` | Streams `List<PantryItem>` |
| `features/pantry/screens/pantry_screen.dart` | Renders items; reads `isExpired`, `expiresSoon` |
| `features/pantry/screens/add_item_sheet.dart` | Creates / updates `PantryItem`; calls `copyWith()` |
| `core/services/notification_service.dart` | Reads `isExpired`, `expiresSoon`, `name` |
| `features/recipes/data/recipe_service.dart` | Reads item list to build AI prompt |
| `features/home/screens/home_screen.dart` | Reads `isExpired`, `expiresSoon` for dashboard counts |
