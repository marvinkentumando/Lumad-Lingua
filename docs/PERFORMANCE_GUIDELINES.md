# Lumad Lingua Performance Guidelines

This document outlines best practices for maintaining high UI performance, minimal recomposition overhead, and efficient data access in Lumad Lingua.

## 1. State Management & Recomposition (Flutter Provider)
- **Use `Selector`**: Instead of wrapping large widget subtrees in `Consumer<T>`, use `Selector<T, R>` to rebuild widgets only when specific properties change (e.g. user XP or streak count).
- **Const Constructors**: Always use `const` constructors on stateless widgets and immutable UI elements to allow Flutter to skip unnecessary subtree rebuilds.
- **Provider Granularity**: Keep providers scoped to relevant feature boundaries rather than placing global business logic in a single monolithic notifier.

## 2. Firestore & Database Access
- **Server-Side Ordering**: Always use `.orderBy()` in Firestore queries (e.g. `unitNumber`, `lessonOrder`) to offload sorting from the client.
- **SQLite Indexing**: SQLite tables (such as `cached_vocabulary`) utilize indices on search-heavy columns (`mansaka`, `english`, `category`) to ensure sub-millisecond query performance on mobile devices.
- **Batch Writes**: Group multi-document writes (like joining classrooms and updating user profile references) into atomic batch transactions or Firestore batches.

## 3. Audio & Asset Caching
- **Audio Pre-Caching**: Use `AudioCacheManager` to pre-cache pronunciation and audio assets in the background without blocking the UI thread.
