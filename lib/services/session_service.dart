import 'package:shared_preferences/shared_preferences.dart';

/// Storage service to persist user authentication tokens and credentials
/// across browser refreshes and page reloads.
class SessionService {
  static const String _keyToken = 'vms_auth_token';
  static const String _keyUser = 'vms_auth_user';
  static const String _keyActiveView = 'vms_active_view';

  /// Save active route/view name into persistent browser storage so reload restores page
  Future<void> saveActiveView(String viewName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyActiveView, viewName);
    } catch (_) {
      // Storage unavailable fallback
    }
  }

  /// Retrieve saved active route/view name
  Future<String?> getActiveView() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final view = prefs.getString(_keyActiveView);
      if (view != null && view.isNotEmpty) {
        return view;
      }
    } catch (_) {
      // Storage unavailable fallback
    }
    return null;
  }

  /// Save session credentials into persistent browser local storage
  Future<void> saveSession({required String token, required String emailOrUsername}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyToken, token);
      await prefs.setString(_keyUser, emailOrUsername);
    } catch (_) {
      // Storage unavailable fallback
    }
  }

  /// Retrieve saved session on page load / refresh
  Future<Map<String, String>?> getSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_keyToken);
      final user = prefs.getString(_keyUser);
      if (token != null && token.isNotEmpty) {
        return {
          'token': token,
          'user': user ?? '',
        };
      }
    } catch (_) {
      // Storage unavailable fallback
    }
    return null;
  }

  /// Remove session on user logout
  Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyToken);
      await prefs.remove(_keyUser);
      await prefs.remove(_keyActiveView);
    } catch (_) {
      // Storage unavailable fallback
    }
  }
}
