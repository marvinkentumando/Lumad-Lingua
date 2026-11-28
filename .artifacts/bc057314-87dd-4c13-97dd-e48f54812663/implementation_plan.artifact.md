# Implementation Plan - Bug Fixes & Architecture Refinement

Implement approved fixes identified in the comprehensive audit report (`analysis_results.artifact.md`), addressing authentication repository wiring and offline sync resilience.

## Proposed Changes

### Authentication Provider
#### [MODIFY] [auth_provider.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/providers/auth_provider.dart)
- Update `authRepositoryProvider` to conditionally return `MockAuthRepository()` when `AppConfig.isMockBackend` is `true`, and `FirebaseAuthRepository()` otherwise.

### Offline Sync Service
#### [MODIFY] [offline_sync_service.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/services/offline_sync_service.dart)
- Wrap SQLite offline action deletion and sync queue execution steps in database transactions to ensure data integrity and atomicity.

## Verification Plan

### Automated Tests
- Run `flutter analyze` and check that all provider and repository files compile without errors.
- Verify that `authRepositoryProvider` correctly instantiates `MockAuthRepository` when `AppConfig.isMockBackend = true`.

### Manual Verification
- Test app startup in mock mode and verify authentication flow functions correctly without unhandled Firebase errors.
