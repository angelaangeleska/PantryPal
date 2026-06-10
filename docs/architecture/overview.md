# PantryPal — Architecture Overview

## What is PantryPal?

PantryPal is a Flutter mobile application that helps users manage their home pantry.
It tracks food items, warns about expiring products, suggests AI-generated recipes
based on available ingredients, and shows nearby grocery stores on a map.

---

## Tech Stack

| Layer              | Technology                                      |
|--------------------|-------------------------------------------------|
| UI Framework       | Flutter 3.x (Dart)                              |
| State Management   | Riverpod 2.x                                    |
| Navigation         | GoRouter 13.x                                   |
| Auth & Database    | Firebase Auth + Cloud Firestore                 |
| HTTP Client        | Dio 5.x                                         |
| AI Recipes         | Groq API — `llama-3.3-70b-versatile`            |
| Product Lookup     | OpenFoodFacts REST API                          |
| Camera / Scanner   | mobile_scanner 5.x                              |
| Location & Map     | Geolocator 11.x + flutter_map 6.x + OpenStreetMap |
| Notifications      | flutter_local_notifications 17.x                |

---

## Architectural Pattern

The project uses **Feature-first layered architecture**.

```
lib/
├── core/          # Shared infrastructure (router, services, config)
└── features/      # Self-contained feature modules
    ├── auth/
    ├── home/
    ├── pantry/
    ├── recipes/
    ├── scanner/
    ├── stores/
    ├── profile/
    └── splash/
```

Each feature module is internally structured in three layers:

```
feature/
├── data/        # Repositories — external calls (Firestore, REST APIs)
├── models/      # Plain Dart data classes with serialization logic
├── providers/   # Riverpod providers — state + business logic bridge
└── screens/     # Flutter widgets (UI only, reads from providers)
```

---

## Documentation Index

| Document                                              | Description                              |
|-------------------------------------------------------|------------------------------------------|
| [startup-flow.md](startup-flow.md)                    | App initialization sequence              |
| [authentication-flow.md](authentication-flow.md)      | Register, login, logout, session guard   |
| [navigation-flow.md](navigation-flow.md)              | GoRouter structure and screen routing    |
| [state-flow.md](state-flow.md)                        | Riverpod provider graph and data streams |
| [api-flow.md](api-flow.md)                            | External API integrations                |
| [module-boundaries.md](module-boundaries.md)          | Feature module responsibilities          |
| [dependency-relationships.md](dependency-relationships.md) | Inter-module dependency graph       |
