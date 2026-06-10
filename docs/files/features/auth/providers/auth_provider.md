# `lib/features/auth/providers/auth_provider.dart`

## Purpose

Declares the two Riverpod providers that form the authentication backbone of
the entire app: `authRepositoryProvider` (the repository singleton) and
`authStateProvider` (the live auth stream). Every feature that needs to know
whether a user is logged in, or who that user is, reads from these providers.

---

## Responsibilities

- Instantiate `AuthRepository` as a singleton Riverpod `Provider`.
- Expose Firebase Auth state as a `StreamProvider<User?>` so widgets and
  other providers can reactively read the current user.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:firebase_auth/firebase_auth.dart` | `User` type used by `StreamProvider<User?>` |
| `package:flutter_riverpod/flutter_riverpod.dart` | `Provider`, `StreamProvider` |
| `../data/auth_repository.dart` | `AuthRepository` |

---

## Exports / Public API

### `authRepositoryProvider`

```dart
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});
```

Simple singleton provider. Consumed by any widget or provider that needs to
call `login`, `register`, or `logout`.

### `authStateProvider`

```dart
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});
```

Wraps `AuthRepository.authStateChanges` (which uses `userChanges()`) in a
Riverpod `StreamProvider`. Emits:
- `AsyncLoading` — while Firebase determines initial auth state.
- `AsyncData(User)` — when a user is signed in.
- `AsyncData(null)` — when no user is signed in.

Usage pattern across the codebase:
```dart
// Reactive (rebuilds on change)
final user = ref.watch(authStateProvider).valueOrNull;

// One-shot (inside callbacks)
final user = ref.read(authStateProvider).valueOrNull;
```

---

## Consumers

| File | What it reads |
|------|--------------|
| `core/router/app_router.dart` | `authStateProvider` — drives the redirect guard |
| `features/home/screens/home_screen.dart` | `authStateProvider` — gets user for display name / UID |
| `features/pantry/screens/pantry_screen.dart` | `authStateProvider` — gets UID for `pantryItemsProvider` |
| `features/pantry/screens/add_item_sheet.dart` | `authStateProvider` — gets UID before saving |
| `features/pantry/providers/expiry_notification_provider.dart` | `authStateProvider` — guards notification scheduling |
| `features/recipes/providers/recipes_provider.dart` | `authStateProvider` — reads UID before generating |
| `features/scanner/screens/scanner_screen.dart` | `authStateProvider` — reads UID before opening AddItemSheet |
| `features/profile/screens/profile_screen.dart` | `authStateProvider` — reads display name / email |
| `features/auth/screens/login_screen.dart` | `authRepositoryProvider` — calls `login()` |
| `features/auth/screens/register_screen.dart` | `authRepositoryProvider` — calls `register()` |
| `features/profile/screens/profile_screen.dart` | `authRepositoryProvider` — calls `logout()` |

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/auth/data/auth_repository.dart` | Implementation consumed by both providers |
