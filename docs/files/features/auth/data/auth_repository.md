# `lib/features/auth/data/auth_repository.dart`

## Purpose

Wraps the Firebase Auth SDK with a thin, domain-focused interface. All
Firebase Auth calls in the app go through this class, keeping Firebase
details out of the UI and provider layers.

---

## Responsibilities

- Expose a `Stream<User?>` that emits on every auth-state change (login,
  logout, profile update).
- Provide `register`, `login`, and `logout` methods that delegate to
  Firebase Auth.
- Hide Firebase-specific types from consumers — callers only need to
  know about the returned `UserCredential` or `void`.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:firebase_auth/firebase_auth.dart` | `FirebaseAuth`, `User`, `UserCredential` |

---

## Exports / Public API

### `AuthRepository`

| Member | Type | Description |
|--------|------|-------------|
| `currentUser` | `User?` (getter) | Synchronous snapshot of the current user; `null` if not logged in |
| `authStateChanges` | `Stream<User?>` (getter) | Real-time auth stream backed by `FirebaseAuth.userChanges()` |
| `register({email, password})` | `Future<UserCredential>` | Creates a new Firebase Auth account |
| `login({email, password})` | `Future<UserCredential>` | Signs in with email/password |
| `logout()` | `Future<void>` | Signs out the current user |

---

## Important Implementation Detail

```dart
Stream<User?> get authStateChanges => _auth.userChanges();
```

This uses `userChanges()` rather than `authStateChanges()`. The difference:

| Method | Fires on |
|--------|---------|
| `authStateChanges()` | Sign-in / sign-out only |
| `userChanges()` | Sign-in, sign-out, **and profile updates** (display name, photo URL) |

Using `userChanges()` ensures that after `RegisterScreen` calls
`credential.user?.updateDisplayName(name)`, the display name appears in
`ProfileScreen` immediately without requiring a re-login.

---

## Execution Flow

```
AuthRepository()
  └─ _auth = FirebaseAuth.instance

authStateChanges  →  _auth.userChanges() stream (persistent)

register(email, password)
  └─ _auth.createUserWithEmailAndPassword(email, password)
       └─ Future<UserCredential>

login(email, password)
  └─ _auth.signInWithEmailAndPassword(email, password)
       └─ Future<UserCredential>

logout()
  └─ _auth.signOut()
```

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/auth/providers/auth_provider.dart` | Creates and exposes `AuthRepository`; streams `authStateChanges` |
| `features/auth/screens/login_screen.dart` | Calls `login()` via `authRepositoryProvider` |
| `features/auth/screens/register_screen.dart` | Calls `register()` then `updateDisplayName()` |
| `features/profile/screens/profile_screen.dart` | Calls `logout()` via `authRepositoryProvider` |
