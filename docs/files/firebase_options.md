# `lib/firebase_options.dart`

## Purpose

Auto-generated file produced by the **FlutterFire CLI**. Holds the
platform-specific Firebase configuration objects (API keys, project IDs, app
IDs) for every build target (Android, iOS, macOS, Web, Windows).

---

## Responsibilities

- Expose a single static getter `DefaultFirebaseOptions.currentPlatform` that
  returns the correct `FirebaseOptions` for the runtime platform.
- Store all Firebase project credentials in one place so `main.dart` can pass
  them to `Firebase.initializeApp()`.

---

## Imports / Dependencies

| Import | Role |
|--------|------|
| `package:firebase_core/firebase_core.dart` | `FirebaseOptions` type |
| `package:flutter/foundation.dart` | `defaultTargetPlatform`, `kIsWeb`, `TargetPlatform` |

---

## Exports / Public API

### `DefaultFirebaseOptions`

| Member | Type | Description |
|--------|------|-------------|
| `currentPlatform` | `static FirebaseOptions` (getter) | Returns the correct options object for the current runtime platform |
| `web` | `static const FirebaseOptions` | Web configuration |
| `android` | `static const FirebaseOptions` | Android configuration |
| `ios` | `static const FirebaseOptions` | iOS configuration |
| `macos` | `static const FirebaseOptions` | macOS configuration |
| `windows` | `static const FirebaseOptions` | Windows configuration |

---

## Execution Flow

```
currentPlatform getter
  ├─ kIsWeb == true  →  return web
  └─ switch(defaultTargetPlatform)
       ├─ android  →  return android
       ├─ iOS      →  return ios
       ├─ macOS    →  return macos
       ├─ windows  →  return windows
       └─ linux    →  throw UnsupportedError
```

---

## Notes

- **Do not edit manually.** Re-run `flutterfire configure` to regenerate this
  file when Firebase project settings change.
- The file is annotated with `// ignore_for_file: type=lint` to suppress
  linter warnings on generated code.

---

## Related Files

| File | Relationship |
|------|-------------|
| `main.dart` | Consumes `DefaultFirebaseOptions.currentPlatform` |
