# `lib/features/auth/screens/register_screen.dart`

## Purpose

Full-screen registration form. Creates a new Firebase Auth account, then
immediately sets the user's display name so it is available in `ProfileScreen`
without requiring a re-login. Successful registration is detected by the
GoRouter auth guard which automatically redirects to `/home`.

---

## Responsibilities

- Render name, email, password, and confirm-password fields with validation.
- Show/hide password toggles for both password fields.
- Create the Firebase account via `authRepositoryProvider.register()`.
- Call `credential.user?.updateDisplayName()` right after account creation.
- Show Macedonian-language error messages for registration-specific failures.
- Navigate back to `LoginScreen` via `Navigator.pop()` (both AppBar back
  button and "Веќе имаш сметка?" TextButton).

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:flutter/material.dart` | Widget toolkit |
| `package:flutter_riverpod/flutter_riverpod.dart` | `ConsumerStatefulWidget`, `ref` |
| `features/auth/providers/auth_provider.dart` | `authRepositoryProvider` |

---

## Exports / Public API

### `RegisterScreen` — `ConsumerStatefulWidget`

No constructor parameters. Registered at `AppRoutes.register` (`/register`).
Pushed onto the stack from `LoginScreen` so the hardware/AppBar back button
returns to login.

---

## Important Methods

### `_authError(dynamic e) → String`

| Firebase code | Macedonian message |
|--------------|-------------------|
| `email-already-in-use` | Емаил адресата е веќе регистрирана |
| `invalid-email` | Невалидна емаил адреса |
| `weak-password` | Лозинката е пресилно слаба |
| `network-request-failed` | Нема интернет конекција |
| `too-many-requests` | Премногу обиди. Обидете се подоцна |
| *(fallback)* | Грешка при регистрација. Обиди се повторно |

### `_register() → Future<void>`

1. Validates all form fields (including password-match check).
2. Sets `_isLoading = true`.
3. Calls `ref.read(authRepositoryProvider).register(email, password)` →
   returns `UserCredential`.
4. Calls `credential.user?.updateDisplayName(_nameController.text.trim())`.
5. GoRouter redirect guard detects the new auth state and navigates to `/home`.
6. On failure: shows a floating `SnackBar` with `_authError(e)`.

---

## Form Validation Rules

| Field | Rules |
|-------|-------|
| Name | Required (non-empty) |
| Email | Required, must contain `@` |
| Password | Required, minimum 6 characters |
| Confirm Password | Required, must equal password field |

---

## UI Structure

```
Scaffold
  ├─ AppBar (transparent, back arrow → Navigator.pop)
  └─ SafeArea → SingleChildScrollView → Form
       ├─ "Креирај сметка" heading
       ├─ Name TextFormField
       ├─ Email TextFormField
       ├─ Password TextFormField (visibility toggle)
       ├─ Confirm Password TextFormField (visibility toggle)
       ├─ ElevatedButton "Регистрирај се" (spinner while loading)
       └─ TextButton "Веќе имаш сметка? Логирај се" → Navigator.pop
```

---

## Execution Flow

```
User fills form → taps "Регистрирај се"
  └─ _register()
       ├─ validate form
       ├─ isLoading = true
       ├─ authRepository.register(email, password)  → UserCredential
       ├─ credential.user.updateDisplayName(name)
       │    └─ userChanges() stream fires → authStateProvider emits new User
       │         └─ router guard redirects to /home
       └─ on error → SnackBar(_authError(e))
```

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/auth/providers/auth_provider.dart` | `authRepositoryProvider` consumed |
| `features/auth/screens/login_screen.dart` | Pushes to this screen; back returns here |
| `features/auth/data/auth_repository.dart` | `register()` and `userChanges()` (via `authStateChanges`) |
| `core/router/app_router.dart` | Route registered at `/register` |
