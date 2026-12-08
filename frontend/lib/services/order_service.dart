import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import '../core/session_manager.dart';

class OrderService {
  static Future _authHeaders() async {
    final token = await SessionManager.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future getOrders() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/orders'),
      headers: Map.from(await _authHeaders()),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return body['data'] as List;
    }
    throw Exception(body['message'] ?? 'Gagal mengambil daftar order.');
  }

  static Future getOrderById(String orderId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId'),
      headers: Map.from(await _authHeaders()),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return body['data'] as Map;
    }
    throw Exception(body['message'] ?? 'Gagal mengambil detail order.');
  }

  static Future getServices() async {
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

  static Future getPublicTenants() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/tenants'),
      headers: {'Content-Type': 'application/json'},
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return body['data'] as List;
    }
    throw Exception(body['message'] ?? 'Gagal mengambil daftar outlet.');
  }

  static Future createOrder({
    required String customerName,
    required String customerEmail,
    String? customerPhone,
    required String serviceId,
    required double quantity,
    String? notes,
    String paymentStatus = 'UNPAID',
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/orders'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'notes': notes,
        'paymentStatus': paymentStatus,
        'items': [
          {'serviceId': serviceId, 'quantity': quantity}
        ],
      }),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 201 && body['status'] == 'OK') {
      return {'success': true, 'data': body['data']};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Gagal membuat order.',
    };
  }

  static Future createCustomerOrder({
    required String tenantId,
    required String serviceId,
    required double quantity,
    String? notes,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/orders'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({
        'tenantId': tenantId,
        'notes': notes,
        'items': [
          {'serviceId': serviceId, 'quantity': quantity}
        ],
      }),
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 201 && body['status'] == 'OK') {
      return {'success': true, 'data': body['data']};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Gagal membuat pesanan.',
    };
  }

  static Future updateOrderStatus(String orderId, String status, {String? note}) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/status'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({
        'status': status,
        if (note != null && note.isNotEmpty) 'note': note,
      }),
    );
    return response.statusCode == 200;
  }

  static Future updatePaymentStatus(String orderId, String paymentStatus) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/payment'),
      headers: Map.from(await _authHeaders()),
      body: jsonEncode({'paymentStatus': paymentStatus}),
    );
    return response.statusCode == 200;
  }

  static Future trackByCode(String orderCode) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/orders/track/${orderCode.trim()}'),
      headers: {'Content-Type': 'application/json'},
    );

    final body = jsonDecode(response.body) as Map;
    if (response.statusCode == 200 && body['status'] == 'OK') {
      return {'success': true, 'data': body['data']};
    }
    return {
      'success': false,
      'message': body['message'] ?? 'Kode order tidak ditemukan.',
    };
  }
}
