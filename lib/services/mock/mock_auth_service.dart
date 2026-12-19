import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../models/user_model.dart';
import '../auth_service.dart';
import '../service_exception.dart';
import 'mock_data.dart';

class MockAuthService implements AuthService {
  static const _tokenKey = 'session_token';
  static const _nameKey = 'session_name';
  static const _emailKey = 'session_email';
  static const _roleKey = 'session_role';

  static String _normalize(String email) => email.trim().toLowerCase();

  static String _passwordKey(String email) =>
      'account_password_${_normalize(email)}';

  static String _accountNameKey(String email) =>
      'account_name_${_normalize(email)}';

  static String _accountRoleKey(String email) =>
      'account_role_${_normalize(email)}';

  static String _nameFromEmail(String email) {
    final local = _normalize(email).split('@').first;
    final parts = local
        .split(RegExp(r'[._\-+]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) => part.length == 1
              ? part.toUpperCase()
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .toList();
    if (parts.isEmpty) return 'Petugas PantauBusway';
    return parts.join(' ');
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    await Future<void>.delayed(AppConfig.mockDelay);
    final normalized = _normalize(email);
    if (normalized.isEmpty || password.length < 8) {
      throw const AuthException('Email atau password tidak valid.');
    }

    final prefs = await SharedPreferences.getInstance();
    final storedPassword = prefs.getString(_passwordKey(normalized));
    if (storedPassword != null && storedPassword != password) {
      throw AuthException(
        'Password untuk $normalized tidak sesuai. '
        'Gunakan "Lupa password?" untuk mengatur ulang.',
      );
    }
    if (storedPassword == null) {
      await prefs.setString(_passwordKey(normalized), password);
    }

    final name =
        prefs.getString(_accountNameKey(normalized)) ??
        _nameFromEmail(normalized);
    final role =
        prefs.getString(_accountRoleKey(normalized)) ?? MockData.user.role;
    if (!prefs.containsKey(_accountNameKey(normalized))) {
      await prefs.setString(_accountNameKey(normalized), name);
    }
    if (!prefs.containsKey(_accountRoleKey(normalized))) {
      await prefs.setString(_accountRoleKey(normalized), role);
    }

    final user = UserModel(
      id: MockData.user.id,
      name: name,
      email: normalized,
      role: role,
      token: MockData.user.token,
    );

    if (rememberMe) {
      await _saveSession(prefs, user);
    } else {
      await _clearSession(prefs);
    }
    return user;
  }

  @override
  Future<UserModel?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;
    final email = prefs.getString(_emailKey) ?? MockData.user.email;
    return UserModel(
      id: MockData.user.id,
      name:
          prefs.getString(_nameKey) ??
          prefs.getString(_accountNameKey(email)) ??
          _nameFromEmail(email),
      email: email,
      role:
          prefs.getString(_roleKey) ??
          prefs.getString(_accountRoleKey(email)) ??
          MockData.user.role,
      token: token,
    );
  }

  @override
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await _clearSession(prefs);
  }

  @override
  Future<UserModel> updateProfile({
    required UserModel user,
    required String name,
    required String email,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final prefs = await SharedPreferences.getInstance();
    final previousEmail = _normalize(user.email);
    final nextEmail = _normalize(email);
    if (nextEmail != previousEmail) {
      final storedPassword = prefs.getString(_passwordKey(previousEmail));
      if (storedPassword != null) {
        await prefs.setString(_passwordKey(nextEmail), storedPassword);
        await prefs.remove(_passwordKey(previousEmail));
      }
      final storedName = prefs.getString(_accountNameKey(previousEmail));
      if (storedName != null) {
        await prefs.remove(_accountNameKey(previousEmail));
      }
      final storedRole = prefs.getString(_accountRoleKey(previousEmail));
      if (storedRole != null) {
        await prefs.setString(_accountRoleKey(nextEmail), storedRole);
        await prefs.remove(_accountRoleKey(previousEmail));
      }
    }
    await prefs.setString(_accountNameKey(nextEmail), name);
    await prefs.setString(_accountRoleKey(nextEmail), user.role);
    final updated = user.copyWith(name: name, email: nextEmail);
    if (prefs.getString(_tokenKey)?.isNotEmpty ?? false) {
      await _saveSession(prefs, updated);
    }
    return updated;
  }

  @override
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final prefs = await SharedPreferences.getInstance();
    final normalized = _normalize(email);
    final storedPassword = prefs.getString(_passwordKey(normalized));
    if (storedPassword != null && storedPassword != currentPassword) {
      throw const AuthException('Password saat ini tidak sesuai.');
    }
    if (storedPassword == currentPassword) {
      throw const AuthException(
        'Password baru harus berbeda dari password lama.',
      );
    }
    await prefs.setString(_passwordKey(normalized), newPassword);
  }

  @override
  Future<void> resetPassword({required String email}) async {
    await Future<void>.delayed(AppConfig.mockDelay);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_passwordKey(email));
  }

  Future<void> _saveSession(SharedPreferences prefs, UserModel user) async {
    await prefs.setString(_tokenKey, user.token ?? '');
    await prefs.setString(_nameKey, user.name);
    await prefs.setString(_emailKey, user.email);
    await prefs.setString(_roleKey, user.role);
  }

  Future<void> _clearSession(SharedPreferences prefs) async {
    await prefs.remove(_tokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_roleKey);
  }
}
