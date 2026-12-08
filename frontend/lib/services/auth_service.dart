import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import '../core/session_manager.dart';

class AuthService {
  static Future login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    final body = jsonDecode(response.body) as Map;

    if (response.statusCode == 200 && body['status'] == 'OK') {
      final data = body['data'] as Map;
      await SessionManager.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map,
        tenant: data['tenant'] as Map?,
      );
      return {'success': true, 'data': data};
    }

    return {
      'success': false,
      'message': body['message'] ?? 'Login gagal. Periksa email dan password.',
    };
  }

  static Future registerCustomer({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register-customer'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      }),
    );

    final body = jsonDecode(response.body) as Map;

    if (response.statusCode == 201 && body['status'] == 'OK') {
      final data = body['data'] as Map;
      await SessionManager.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map,
        tenant: null,
      );
      return {'success': true, 'data': data};
    }

    return {
      'success': false,
      'message': body['message'] ?? 'Registrasi pelanggan gagal.',
    };
  }

  static Future registerOwner({
    required String name,
    required String email,
    required String password,
    String? phone,
    required String outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register-owner'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'outletName': outletName,
        if (outletAddress != null && outletAddress.isNotEmpty) 'outletAddress': outletAddress,
        if (outletPhone != null && outletPhone.isNotEmpty) 'outletPhone': outletPhone,
      }),
    );

    final body = jsonDecode(response.body) as Map;

    if (response.statusCode == 201 && body['status'] == 'OK') {
      final data = body['data'] as Map;
      await SessionManager.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map,
        tenant: data['tenant'] as Map?,
      );
      return {'success': true, 'data': data};
    }

    return {
      'success': false,
      'message': body['message'] ?? 'Registrasi outlet gagal.',
    };
  }

  static Future updateProfile({
    required String name,
    String? phone,
    String? password,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final token = await SessionManager.getToken();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/auth/profile'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'phone': phone ?? '',
        if (password != null && password.isNotEmpty) 'password': password,
        if (outletName != null) 'outletName': outletName,
        if (outletAddress != null) 'outletAddress': outletAddress,
        if (outletPhone != null) 'outletPhone': outletPhone,
      }),
    );

    final body = jsonDecode(response.body) as Map;

    if (response.statusCode == 200 && body['status'] == 'OK') {
      final data = body['data'] as Map;
      if (token != null) {
        await SessionManager.saveSession(
          token: token,
          user: data['user'] as Map,
          tenant: data['tenant'] as Map?,
        );
      }
      return {'success': true, 'message': body['message'] ?? 'Profil diperbarui.'};
    }

    return {
      'success': false,
      'message': body['message'] ?? 'Gagal memperbarui profil.',
    };
  }

  static Future logout() async {
    await SessionManager.clearSession();
  }
}
