# In-App Password Change Implementation Plan

Implement an in-app password change feature allowing authenticated users to update their account password securely by re-authenticating with their current password and entering a new password with confirmation and validation.

## User Review Required

> [!IMPORTANT]
> Firebase Authentication requires recent login credentials (re-authentication) before updating a password to ensure account security. Users will be prompted to enter their current password along with their new password.

## Open Questions

- None. Re-authentication with current password is standard best practice for Firebase Auth password updates.

## Proposed Changes

### Authentication & Repository Layer
#### [MODIFY] [auth_repository.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/repositories/auth_repository.dart)
- Add `Future<void> updatePassword(String currentPassword, String newPassword)` to the abstract repository interface.

#### [MODIFY] [firebase_auth_repository.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/repositories/firebase_auth_repository.dart)
- Implement `updatePassword` using Firebase Auth: re-authenticate user with `EmailAuthProvider.credential(email: user.email!, password: currentPassword)` and call `user.updatePassword(newPassword)`.

#### [MODIFY] [auth_provider.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/providers/auth_provider.dart)
- Add `updatePassword(String currentPassword, String newPassword)` method to `AuthStateNotifier` / `AuthProvider` handling errors and success states.

### UI & Navigation Layer
#### [MODIFY] [routes.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/config/routes.dart)
- Add route `/change-password` pointing to `ChangePasswordScreen`.

#### [NEW] [change_password_screen.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/screens/profile/change_password_screen.dart)
- Create `ChangePasswordScreen` with text fields for current password, new password, and confirm new password, including validation, visibility toggling, password strength indicator, and error handling.

#### [MODIFY] [settings_screen.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/screens/profile/settings_screen.dart)
- Add a "Change Password" list tile or menu item navigating to `/change-password`.

#### [MODIFY] [app_localizations.dart](file:///C:/Users/Aspire-3/Desktop/lumad_lingua/lib/utils/app_localizations.dart)
- Add localized strings for English, Cebuano, and Tagalog related to change password (e.g., current password, new password, password successfully updated, etc.).

## Verification Plan

### Automated Tests
- Run existing test suite (`flutter test`).
- Add unit/widget test for validators and change password flow.

### Manual Verification
- Deploy app to emulator/device, log in, navigate to Settings -> Change Password.
- Test validation errors (empty fields, mismatched passwords, weak password).
- Test changing password with correct current password and verify success message.
- Test entering incorrect current password and verify error handling.
