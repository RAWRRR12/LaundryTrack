import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import '../core/session_manager.dart';

class OutletService {
  static Future _authHeaders() async {
    final token = await SessionManager.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- SERVICES ---
  static Future getMyServices() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/services'),
      headers: Map.from(await _authHeaders()),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return body['data'] as List;
    }
    throw Exception(body['message'] ?? 'Gagal mengambil daftar layanan.');
  }

  static Future createService({
    required String name,
    required int price,
    required String unit,
    int estimatedHours = 24,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/services'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({
        'name': name,
        'price': price,
        'unit': unit,
        'estimatedHours': estimatedHours,
      }),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 201 && body['status'] == 'OK') {
      return {'success': true, 'data': body['data']};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Gagal menambahkan layanan.',
    };
  }

  static Future updateService(
    String id, {
    String? name,
    int? price,
    String? unit,
    int? estimatedHours,
    bool? isActive,
  }) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/services/$id'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({
        if (name != null) 'name': name,
        if (price != null) 'price': price,
        if (unit != null) 'unit': unit,
        if (estimatedHours != null) 'estimatedHours': estimatedHours,
        if (isActive != null) 'isActive': isActive,
      }),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return {'success': true, 'data': body['data']};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Gagal memperbarui layanan.',
    };
  }

  // --- STAFF ---
  static Future getMyStaff() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/staff'),
      headers: Map.from(await _authHeaders()),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return body['data'] as List;
    }
    throw Exception(body['message'] ?? 'Gagal mengambil daftar staf.');
  }

  static Future createStaff({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/staff'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      }),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 201 && body['status'] == 'OK') {
      return {'success': true, 'data': body['data']};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Gagal membuat akun staf.',
    };
  }
}
