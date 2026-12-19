import '../models/user_model.dart';

abstract class AuthService {
  Future<UserModel> login({
    required String email,
    required String password,
    required bool rememberMe,
  });

  Future<UserModel?> restoreSession();

  Future<void> logout();

  Future<UserModel> updateProfile({
    required UserModel user,
    required String name,
    required String email,
  });

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  });

  Future<void> resetPassword({required String email});
}
