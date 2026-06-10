# `lib/core/config/api_keys.dart`

## Purpose

Single source of truth for all external API credentials used by the app. Any
feature that needs a third-party API key reads it from here instead of
hard-coding it in the service file.

---

## Responsibilities

- Store the Groq API key as a compile-time constant.
- Make adding or rotating keys a one-file change.

---

## Imports / Dependencies

None — pure Dart, no imports.

---

## Exports / Public API

### `ApiKeys`

| Member | Type | Description |
|--------|------|-------------|
| `groq` | `static const String` | Bearer token for the Groq API (`gsk_…`) |

---

## Important Notes

- Currently only one key is defined (`groq`). Previous iterations stored a
  Gemini key here; that has been removed after migrating to Groq.
- The class has no constructor — it is a namespace-only class with all-static
  members.
- In a production app this file would be excluded from version control
  (added to `.gitignore`) and the key would be injected via environment
  variables or a secrets manager.

---

## Related Files

| File | Relationship |
|------|-------------|
| `features/recipes/data/recipe_service.dart` | Reads `ApiKeys.groq` to authenticate Groq HTTP requests |
