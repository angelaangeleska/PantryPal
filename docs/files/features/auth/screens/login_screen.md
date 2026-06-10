# `lib/features/auth/screens/login_screen.dart`

## Purpose

Full-screen login form. Validates user input, calls Firebase Auth via
`authRepositoryProvider`, and shows Macedonian-language error messages for
common failure codes. Successful login triggers an automatic redirect to
`/home` through the GoRouter auth guard.

---

## Responsibilities

- Render email and password fields with client-side validation.
- Show/hide password toggle.
- Disable the submit button and show a spinner while the login request is
  in flight.
- Map Firebase Auth error codes to human-readable Macedonian messages.
- Navigate to `RegisterScreen` using `context.push()` (so the back button
  returns to login).

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:flutter/material.dart` | Widget toolkit |
| `package:flutter_riverpod/flutter_riverpod.dart` | `ConsumerStatefulWidget`, `ref` |
| `package:go_router/go_router.dart` | `context.push()` |
| `core/router/app_router.dart` | `AppRoutes.register` |
| `features/auth/providers/auth_provider.dart` | `authRepositoryProvider` |

---

## Exports / Public API

### `LoginScreen` — `ConsumerStatefulWidget`

No constructor parameters. Registered at `AppRoutes.login` (`/login`).

---

## Important Methods

### `_authError(dynamic e) → String`

Maps Firebase Auth error codes to Macedonian error messages:

| Firebase code | Macedonian message |
|--------------|-------------------|
| `invalid-credential`, `wrong-password`, `user-not-found` | Погрешен емаил или лозинка |
| `invalid-email` | Невалидна емаил адреса |
| `too-many-requests` | Премногу обиди. Обидете се подоцна |
| `network-request-failed` | Нема интернет конекција |
| `user-disabled` | Сметката е деактивирана |
| *(fallback)* | Грешка при логирање. Обиди се повторно |

### `_login() → Future<void>`

1. Validates the form (`_formKey.currentState!.validate()`).
2. Sets `_isLoading = true`.
3. Calls `ref.read(authRepositoryProvider).login(email, password)`.
4. On success: GoRouter redirect guard fires `→ /home` automatically.
5. On failure: shows a floating `SnackBar` with `_authError(e)`.
6. Always resets `_isLoading = false` in `finally`.

---

## UI Structure

```
Scaffold (backgroundColor: #F5F5F5)
  └─ SafeArea → SingleChildScrollView → Form
       ├─ Logo container (green, 80×80, kitchen icon)
       ├─ "PantryPal" title
       ├─ "Добредојде!" heading
       ├─ Email TextFormField (validates @)
       ├─ Password TextFormField (visibility toggle, min 6 chars)
       ├─ ElevatedButton "Логирај се" (loading spinner while in-flight)
       └─ TextButton "Немаш сметка? Регистрирај се" → context.push(register)
```

---

## Execution Flow

```
User enters credentials → taps "Логирај се"
  └─ _login()
       ├─ validate form
       ├─ isLoading = true
       ├─ authRepository.login(email, password)
       │    ├─ success → router guard redirects to /home
       │    └─ error   → SnackBar(_authError(e))
       └─ isLoading = false
```

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/auth/providers/auth_provider.dart` | `authRepositoryProvider` consumed |
| `features/auth/screens/register_screen.dart` | Navigated to via `context.push()` |
| `core/router/app_router.dart` | Route registered at `/login` |
