import '../models/user_model.dart';
import '../data/mock_users.dart';

abstract class AuthRepository {
  Future<UserModel?> getCurrentUser();
  Future<UserModel> login(String email, String password);
  Future<UserModel> register(String name, String email, String password);
  Future<void> logout();
  Future<void> saveUser(UserModel user);
  Future<void> sendPasswordResetEmail(String email);
  Future<void> updatePassword(String currentPassword, String newPassword);
  Future<void> sendEmailVerification();
  Future<bool> checkEmailVerified();
}

class MockAuthRepository implements AuthRepository {
  UserModel? _currentUser;

  @override
  Future<UserModel?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _currentUser;
  }

  @override
  Future<UserModel> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = mockCurrentUser.copyWith(email: email);
    return _currentUser!;
  }

  @override
  Future<UserModel> register(String name, String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      totalXp: 0,
      weeklyXp: 0,
      level: 1,
      streakDays: 0,
      longestStreak: 0,
      crystals: 0,
      currentUnitId: 'unit_1',
      currentLessonId: 'lesson_1_1',
    );
    return _currentUser!;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _currentUser = null;
  }

  @override
  Future<void> saveUser(UserModel user) async {
    _currentUser = user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> sendEmailVerification() async {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<bool> checkEmailVerified() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }
}
