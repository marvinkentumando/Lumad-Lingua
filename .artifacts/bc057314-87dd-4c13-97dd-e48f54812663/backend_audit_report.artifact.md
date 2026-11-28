# Comprehensive Backend Audit Report - Lumad Lingua

## Executive Summary

A deep architectural and functional backend audit of the **Lumad Lingua** Flutter application was conducted. The application integrates Firebase Authentication, Cloud Firestore (with multi-collection real-time streaming, atomic transactions, and offline queue syncing), Supabase, and local SQLite databases (`lumad_dictionary.db` and `lumad_offline_queue.db`).

Overall backend integrity is **Strong**, featuring proper atomic transactions for lesson progress (`updateLessonProgress`), secure Firestore security rules with ownership checks (`isOwner`), and array-union classroom joining logic. However, several potential edge cases, query limitations, and error-handling vulnerabilities were identified across Firestore operations and offline sync recovery.

---

## Feature-by-Feature Backend Trace & Verification

### 1. Authentication & User Profiles (`users/{userId}`)
- **Trace**: [FirebaseAuthRepository](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/repositories/firebase_auth_repository.dart) handles email/password registration, login, and profile document creation in Firestore under `users/{userId}`.
- **Verification**: Properly checks auth state and merges updates via `SetOptions(merge: true)`.
- **Finding**: When registering, display names and initial user models (`totalXp: 0`, `level: 1`, `streakDays: 1`) are initialized correctly.

### 2. Learning Units & Lessons (`learning_units`, `lessons`, `learning_activities`)
- **Trace**: [FirestoreService](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/firestore_service.dart) fetches units and lessons, evaluating unlock status based on previous lesson completion.
- **Verification**: Firestore indexes exist for `unitId` + `lessonOrder` and `unitNumber`.
- **Finding**: Querying all lessons via `_lessonsCol.get()` without filtering by unit ID at the Firestore query level can lead to excessive read operations as the lesson dataset grows.

### 3. User Progress & Transactions (`user_progress/{userId}`)
- **Trace**: [FirestoreService#updateLessonProgress](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/firestore_service.dart#L190) uses `_firestore.runTransaction` to atomically update user progress and add 50 XP to the user profile.
- **Verification**: Excellent implementation of Firestore transactions ensuring race-condition safety.
- **Finding**: Fallback to `OfflineSyncService` correctly queues failed network operations for auto-sync upon reconnection.

### 4. Vocabulary & Dictionary (`vocabulary`)
- **Trace**: Fetches vocabulary from Firestore and caches JSON locally via `LocalCacheService` and SQLite `DatabaseService`.
- **Verification**: Graceful fallback to `mockVocabularyList` when offline or when Firestore is unpopulated.

### 5. Classrooms (`classrooms/{classId}`)
- **Trace**: [ClassroomService](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/classroom_service.dart) allows students to join via code and updates `studentIds` using `FieldValue.arrayUnion`.
- **Verification**: Firestore security rules restrict classroom writes to specific `studentIds` array updates matching `request.auth.uid`.

### 6. Lingua Duels Arena (`duel_sessions/{sessionId}`)
- **Trace**: [DuelService](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/duel_service.dart) handles matchmaking, waiting rooms, private room codes, and AI bot battles.
- **Verification**: Sessions are stored in `duel_sessions` and cleaned up upon match completion if playing against AI.

---

## Security Rules (`firestore.rules`) Audit

- **Users (`/users/{userId}`)**: `allow read: if isAuthenticated(); allow write: if isOwner(userId);` — Secure.
- **Learning Content (`/learning_units`, `/lessons`, `/learning_activities`, `/vocabulary`)**: Public read, write disabled for clients — Secure.
- **User Progress (`/user_progress/{userId}`)**: Owner-restricted read/write — Secure.
- **Classrooms (`/classrooms/{classId}`)**: Strict array-diff validation permitting student join/leave operations — Secure.
- **Duels (`/duel_sessions/{sessionId}`)**: Authenticated read/create/update — Functional, though broader than strictly necessary (could enforce player1/player2 ownership).
- **Sentiment Logs (`/sentiment_logs/{logId}`)**: Create-only for authenticated users — Secure.

---

## Prioritized Backend Audit Finding Table

| ID | Category | Issue | Location/File | Severity | Recommended Fix |
|----|----------|-------|--------------|----------|-----------------|
| BE-01 | Query Optimization | `getLessonsForUnitInternal` fetches all documents via `_lessonsCol.get()` instead of querying by `unitId`, causing unnecessary read amplification. | [FirestoreService.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/firestore_service.dart#L60) | **MEDIUM** | Query lessons filtered by `unitId` (`_lessonsCol.where('unitId', isEqualTo: unitId).get()`). |
| BE-02 | Field Inconsistency | `addXp` updates field `'xp'`, whereas `updateLessonProgress` transaction updates `'totalXp'`. This creates field divergence in the user document. | [FirestoreService.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/firestore_service.dart#L241) | **HIGH** | Unify XP field name to `'totalXp'` in `addXp`. |
| BE-03 | Security Rules | `duel_sessions` allows any authenticated user to update any session without verifying session participation. | [firestore.rules](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/firestore.rules#L60) | **MEDIUM** | Restrict `duel_sessions` update rule to participants (`resource.data.player1Id == request.auth.uid || resource.data.player2Id == request.auth.uid`). |
| BE-04 | Error Handling | `addXp` and `updateStreak` catch blocks queue offline actions, but lack input payload validation for missing user IDs. | [FirestoreService.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/firestore_service.dart#L241) | **LOW** | Add null/empty checks for `userId` before queuing offline actions. |

---

## Recommended Action Plan

1. **Fix Field Inconsistency (`BE-02`)**: Update `addXp` in `FirestoreService` to increment `'totalXp'` instead of `'xp'` to match user model persistence.
2. **Optimize Lesson Queries (`BE-01`)**: Scope lesson fetches by `unitId` directly in Firestore queries.
3. **Tighten Duel Security (`BE-03`)**: Add participant ownership checks to `duel_sessions` rules in `firestore.rules`.

*Waiting for user approval before implementing backend fixes.*
