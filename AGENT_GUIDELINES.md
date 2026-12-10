# Lumad Lingua - Project Engineering & Design Guidelines

> **PRODUCTION STATUS**: This application is currently live in **PRODUCTION**. All architectural changes, database schema updates, API contracts, offline synchronization routines, and UI modifications must adhere strictly to production-grade stability, backward compatibility, zero data loss, and zero breaking changes.

## 1. Code Editing & Communication Discipline
- Clarification First: Always ask and clarify with the user BEFORE making code changes if there is any ambiguity or design choice.
- Precision First: Deliver meticulous, zero-mistake code changes.
- No Over-Apologizing: Keep responses professional, direct, concise, and focused on accurate execution.

## 2. Production Environment Standards
- Production Stability: Treat all database operations (Firestore, SQLite, SharedPreferences), API calls, and sync queues as production-live. Ensure atomic updates, conflict resolution (`UPSERT`), and graceful offline fallbacks.
- Non-Breaking Changes: Ensure all updates maintain backward compatibility with existing user data, local database caches, and active user sessions.

## 3. UI / UX & Emoji Usage
- Pedagogical Emojis Only: Retain functional/educational emojis that are part of learning content (e.g., sentiment face icons 😊, 😐, 🙁 for children's sentiment analysis).
- No Unnecessary Decorative Emojis: Do NOT add decorative or unnecessary emojis to button labels, tabs, dialogs, titles, or chat responses.

## 4. Theme & Accessibility Standards
- Color Contrast (WCAG Compliance): Always ensure high color contrast for both Light Mode and Dark Mode.
- Dynamic Theme Color Helpers: Use AppColors.textColor(context), AppColors.cardColor(context), AppColors.subtitleColor(context), and theme brightness checks (Theme.of(context).brightness == Brightness.dark) instead of hardcoding static white or light gold colors on light backgrounds.

## 5. Localization & Multi-Language Standards
- No Hardcoded UI Strings: Retrieve user-facing strings using `RegionalStrings.get(langCode, key)` via `AppLocalizations` to maintain full 3-language support (English, Cebuano, Tagalog).

## 6. Riverpod & State Management Rules
- Watch vs. Read Discipline: Use `ref.watch` inside `build()` methods for reactive UI rendering, and `ref.read` strictly inside button callbacks/event handlers to prevent unnecessary rebuild cycles.
- Provider Invalidation: Invalidate or update relevant providers (`ref.invalidate()`) immediately after mutating local or Firestore data so the UI reflects updates instantly.

## 7. Audio & Resource Lifecycle Management
- Resource Disposal: Always explicitly call `.stop()` and `.dispose()` on `AudioPlayer` and `AudioRecorder` in `dispose()` lifecycle methods to prevent memory leaks.
- Background Music Pause/Resume: Pause `BackgroundMusicService` during voice recording or audio playback sessions, and resume upon exit.

## 8. Guest Access & Permission Handling
- Guest Locks: Guard registered-only features (Pronunciation Lab, Sentiment Lab, Daily Quests, Classroom, PvP Arena) with `showGuestLockDialog` for guest users (`id == 'guest'`).
- Graceful Permissions: Always check hardware permissions (e.g. microphone) gracefully with user settings prompt fallbacks before invoking recording APIs.

## 9. Layout & Rendering Performance
- Nested Scroll Physics: Use `physics: const NeverScrollableScrollPhysics()` and `shrinkWrap: true` when nesting list views inside `SingleChildScrollView` to prevent scroll assertion crashes.
- Const Constructors: Prefer `const` constructors on immutable widgets to optimize Flutter rebuild performance.

## 10. Code Quality & Static Analysis
- Zero Warning Policy: Verify all modified files with static analysis tools (analyze_file) before completing tasks to guarantee 0 errors and 0 warnings.
