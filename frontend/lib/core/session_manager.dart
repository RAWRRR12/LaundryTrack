import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const _tokenKey = 'auth_token';
  static const _userKey = 'user_data';
  static const _tenantKey = 'tenant_data';

  static Future saveSession({
    required String token,
    required Map user,
    Map? tenant,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
    if (tenant != null) {
      await prefs.setString(_tenantKey, jsonEncode(tenant));
    } else {
      await prefs.remove(_tenantKey);
    }
  }

  static Future getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map;
  }

  static Future getTenant() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tenantKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map;
  }

  static Future clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove(_tenantKey);
  }
}
