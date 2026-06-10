# API Flow

The app integrates with **three external APIs** and **one backend (Firebase)**.

---

## 1. Firebase Cloud Firestore

**Purpose:** Persistent storage for pantry items.  
**Client:** Firebase Firestore SDK (not HTTP — uses gRPC streaming)

### Data Structure

```
Firestore
└── users/
    └── {userId}/
        └── pantry/
            └── {itemId}/
                ├── userId:     string
                ├── name:       string
                ├── quantity:   number
                ├── unit:       string
                ├── category:   string
                ├── expiryDate: timestamp | null
                └── createdAt:  timestamp
```

### Security Rules

```js
match /users/{userId}/{document=**} {
  allow read, write: if request.auth != null
                     && request.auth.uid == userId;
}
```

Users can only access their own data.

### Operations

| Method                      | Firestore call                            |
|-----------------------------|-------------------------------------------|
| `watchItems(userId)`        | `.snapshots()` — real-time stream         |
| `getItems(userId)`          | `.get()` — one-time fetch                 |
| `addItem(item)`             | `.doc(id).set(item.toFirestore())`        |
| `updateItem(item)`          | `.doc(id).update(item.toFirestore())`     |
| `deleteItem(userId, itemId)`| `.doc(itemId).delete()`                   |

---

## 2. Groq API (AI Recipe Generation)

**Purpose:** Generate recipe suggestions based on pantry contents.  
**Base URL:** `https://api.groq.com/openai/v1`  
**Model:** `llama-3.3-70b-versatile`  
**Auth:** `Authorization: Bearer {ApiKeys.groq}`  
**Client:** Dio

### Request

```
POST /chat/completions
Content-Type: application/json
Authorization: Bearer gsk_...

{
  "model": "llama-3.3-70b-versatile",
  "messages": [
    { "role": "system", "content": "You are a professional chef..." },
    { "role": "user",   "content": "Достапни намирници:\n- Јајца...\n..." }
  ],
  "response_format": { "type": "json_object" },
  "temperature": 0.7
}
```

### Response (expected JSON shape)

```json
{
  "recipes": [
    {
      "name": "Палачинки",
      "description": "Класични палачинки...",
      "prepTime": "15 минути",
      "ingredients": ["јајца", "млеко", "брашно"],
      "steps": ["Измешај ги јајцата...", "Истури во тава..."]
    }
  ]
}
```

### Flow

```
RecipesNotifier.generate()
       │
       ├─ Build ingredient list from pantry items
       │   (marks items expiring soon with "истекува наскоро!")
       │
       ├─ POST to Groq API  (timeout: 60s)
       │
       ├─ jsonDecode(response.data['choices'][0]['message']['content'])
       │
       ├─ Recipe.fromJson() for each recipe
       │   + cross-reference with pantry names → availableIngredients
       │
       └─ Update recipesProvider state
```

### Free Tier Limits

| Metric             | Limit                        |
|--------------------|------------------------------|
| Requests / minute  | 30 RPM                       |
| Requests / day     | 14,400 RPD                   |
| Tokens / minute    | 6,000 TPM                    |

---

## 3. OpenFoodFacts API (Barcode Product Lookup)

**Purpose:** Resolve a barcode number to a product name and category.  
**Base URL:** `https://world.openfoodfacts.org/api/v0`  
**Auth:** None (public API)  
**Client:** Dio

### Request

```
GET /product/{barcode}.json
```

### Response handling

```dart
if (data['status'] != 1) return null;  // product not found

final name = product['product_name'];
final categoryTags = product['categories_tags'];  // e.g. ["en:dairy"]
```

### Category Mapping

Category tags from OpenFoodFacts are English keywords.
`_mapCategory()` maps them to Macedonian app categories:

| Keywords detected              | App category    |
|-------------------------------|-----------------|
| dairy, milk, cheese, yogurt   | Млечни          |
| meat, beef, pork, chicken     | Месо            |
| vegetable, salad, tomato      | Зеленчук        |
| fruit, apple, banana, orange  | Овошје          |
| beverage, juice, coffee, beer | Пијалоци        |
| cereal, pasta, bread, flour   | Суви продукти   |
| frozen, ice                   | Замрзнати       |
| *(no match)*                  | Друго           |

### Timeout

Both `connectTimeout` and `receiveTimeout` are set to **8 seconds**.
If the lookup fails or times out, `null` is returned — the scanner
opens the AddItemSheet in manual-entry mode.

---

## 4. OpenStreetMap / Overpass API (Nearby Stores)

**Purpose:** Find grocery stores near the user's location.  
**Used by:** `StoresRepository`  
**Tiles:** `https://tile.openstreetmap.org/{z}/{x}/{y}.png` (flutter_map)

The Overpass API is queried with the user's coordinates to find
`amenity=supermarket`, `shop=convenience`, and `shop=grocery` nodes
within a 2km radius.

---

## Error Handling Summary

| API            | On error                                          |
|----------------|---------------------------------------------------|
| Firestore      | SnackBar with Macedonian message                  |
| Groq           | `recipesProvider` → `AsyncError` → `_ErrorView`  |
| OpenFoodFacts  | Returns `null` → manual entry mode in scanner     |
| Overpass/OSM   | `nearbyStoresProvider` → `AsyncError` → `_ErrorView` |

---

## Key Files

| File                                                    | Role                          |
|---------------------------------------------------------|-------------------------------|
| `lib/features/pantry/data/pantry_repository.dart`       | Firestore CRUD                |
| `lib/features/recipes/data/recipe_service.dart`         | Groq API integration          |
| `lib/features/scanner/data/product_lookup_repository.dart` | OpenFoodFacts API          |
| `lib/features/stores/data/stores_repository.dart`       | Overpass API + OSM            |
| `lib/core/config/api_keys.dart`                         | API credential storage        |
