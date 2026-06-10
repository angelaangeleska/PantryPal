# Authentication Flow

## Overview

Authentication is handled entirely by **Firebase Auth** with email/password.
The auth state is exposed as a Riverpod stream that the entire app reacts to.

---

## Provider Chain

```
FirebaseAuth.instance
     │
     └─ AuthRepository.authStateChanges
          │  userChanges() stream — fires on login, logout, AND profile updates
          │
          └─ authStateProvider  (StreamProvider<User?>)
               │
               ├─ routerProvider  — redirect guard
               ├─ HomeScreen      — displays user name
               ├─ ProfileScreen   — displays user details
               ├─ pantryItemsProvider(user.uid)  — scoped data
               └─ expiryNotificationProvider     — scoped notifications
```

> **Why `userChanges()` instead of `authStateChanges()`?**
> `authStateChanges()` only fires on sign-in/sign-out.
> `userChanges()` also fires when `updateDisplayName()` is called during
> registration, so the profile name appears immediately without re-login.

---

## Registration Flow

```
RegisterScreen
     │
     ├─ 1. Validate form (name, email, password, confirm password)
     │
     ├─ 2. AuthRepository.register(email, password)
     │       → Firebase: createUserWithEmailAndPassword()
     │       → Returns UserCredential
     │
     ├─ 3. credential.user?.updateDisplayName(fullName)
     │       → Updates Firebase Auth profile
     │       → userChanges() stream emits updated User
     │
     └─ 4. authStateProvider emits User (non-null)
               → GoRouter redirect guard fires
               → Navigates to /home automatically
```

**Error handling** — Firebase errors are caught and mapped to Macedonian messages:

| Firebase error code         | Shown to user                          |
|-----------------------------|----------------------------------------|
| `email-already-in-use`      | Емаил адресата е веќе регистрирана     |
| `invalid-email`             | Невалидна емаил адреса                 |
| `weak-password`             | Лозинката е пресилно слаба             |
| `network-request-failed`    | Нема интернет конекција                |
| `too-many-requests`         | Премногу обиди. Обидете се подоцна     |

---

## Login Flow

```
LoginScreen
     │
     ├─ 1. Validate form (email, password)
     │
     ├─ 2. AuthRepository.login(email, password)
     │       → Firebase: signInWithEmailAndPassword()
     │
     └─ 3. authStateProvider emits User (non-null)
               → GoRouter redirect fires → /home
```

**Error handling** — Login-specific Firebase errors:

| Firebase error code                     | Shown to user                      |
|-----------------------------------------|------------------------------------|
| `invalid-credential` / `wrong-password` | Погрешен емаил или лозинка         |
| `user-not-found`                        | Погрешен емаил или лозинка         |
| `user-disabled`                         | Сметката е деактивирана            |
| `too-many-requests`                     | Премногу обиди. Обидете се подоцна |

---

## Logout Flow

```
ProfileScreen — "Одјави се" button
     │
     └─ AuthRepository.logout()
          → Firebase: signOut()
          → authStateProvider emits null
          → GoRouter redirect: non-auth route + null user → /login
```

---

## Session Persistence

Firebase Auth automatically persists the session to device storage.
On cold start, `authStateProvider` emits the cached `User` object immediately
(before any network call), which is why already-logged-in users skip the
login screen without any visible delay.

---

## GoRouter Auth Guard

```dart
// lib/core/router/app_router.dart
redirect: (context, state) {
  final isLoggedIn = authState.valueOrNull != null;
  final isSplash   = state.matchedLocation == '/';
  final isAuthRoute = location == '/login' || location == '/register';

  if (isSplash)              return null;           // always allow splash
  if (!isLoggedIn && !isAuthRoute) return '/login'; // protect all routes
  if (isLoggedIn && isAuthRoute)   return '/home';  // skip login if authed
  return null;
}
```

---

## Key Files

| File                                               | Role                              |
|----------------------------------------------------|-----------------------------------|
| `lib/features/auth/data/auth_repository.dart`      | Firebase Auth wrapper             |
| `lib/features/auth/providers/auth_provider.dart`   | `authStateProvider` definition    |
| `lib/features/auth/screens/login_screen.dart`      | Login UI + error handling         |
| `lib/features/auth/screens/register_screen.dart`   | Register UI + display name setup  |
| `lib/core/router/app_router.dart`                  | Auth redirect guard               |
