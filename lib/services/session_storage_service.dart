import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// StockLink Local Session & Credential Storage Service.
/// Manages persistent login details, "Remember Me" preferences,
/// and session expiration handling (30 days default).
class SessionStorageService {
  static final SessionStorageService _instance = SessionStorageService._internal();
  factory SessionStorageService() => _instance;
  SessionStorageService._internal();

  static const String _keyRememberMe = 'stocklink_remember_me';
  static const String _keySavedEmail = 'stocklink_saved_email';
  static const String _keySavedPassword = 'stocklink_saved_password';
  static const String _keyLastLoginTimestamp = 'stocklink_last_login_timestamp';
  static const String _keySessionDurationDays = 'stocklink_session_duration_days';
  static const String _keyUserRole = 'stocklink_user_role';

  /// Save login details & active session parameters.
  Future<void> saveLoginSession({
    required String email,
    bool rememberMe = true,
    String? role,
    int sessionDurationDays = 30,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyRememberMe, rememberMe);

      if (rememberMe) {
        await prefs.setString(_keySavedEmail, email.trim());
        await prefs.remove(_keySavedPassword);
        await prefs.setInt(_keyLastLoginTimestamp, DateTime.now().millisecondsSinceEpoch);
        await prefs.setInt(_keySessionDurationDays, sessionDurationDays);
        if (role != null) {
          await prefs.setString(_keyUserRole, role.trim().toLowerCase());
        }
      } else {
        await prefs.remove(_keySavedEmail);
        await prefs.remove(_keySavedPassword);
        await prefs.remove(_keyLastLoginTimestamp);
        await prefs.remove(_keySessionDurationDays);
        await prefs.remove(_keyUserRole);
      }
    } catch (e) {
      debugPrint('Error saving session details: $e');
    }
  }

  /// Get "Remember Me" preference (Defaults to true).
  Future<bool> isRememberMeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyRememberMe) ?? true;
    } catch (e) {
      return true;
    }
  }

  /// Get saved login email.
  Future<String?> getSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keySavedEmail);
    } catch (e) {
      return null;
    }
  }

  /// Check if the stored session is still valid (not expired beyond session duration).
  Future<bool> isSessionValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keySavedPassword);
      final rememberMe = prefs.getBool(_keyRememberMe) ?? false;
      if (!rememberMe) return false;

      final lastLogin = prefs.getInt(_keyLastLoginTimestamp);
      if (lastLogin == null) return false;

      final durationDays = prefs.getInt(_keySessionDurationDays) ?? 30;
      final expiryDate = DateTime.fromMillisecondsSinceEpoch(lastLogin).add(Duration(days: durationDays));

      return DateTime.now().isBefore(expiryDate);
    } catch (e) {
      return false;
    }
  }

  /// Clear session state on explicit Logout.
  Future<void> clearSession({bool keepEmail = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString(_keySavedEmail);

      await prefs.remove(_keySavedPassword);
      await prefs.remove(_keyLastLoginTimestamp);
      await prefs.remove(_keyUserRole);

      if (!keepEmail) {
        await prefs.remove(_keySavedEmail);
        await prefs.setBool(_keyRememberMe, false);
      } else if (savedEmail != null) {
        await prefs.setString(_keySavedEmail, savedEmail);
      }
    } catch (e) {
      debugPrint('Error clearing session details: $e');
    }
  }
}
