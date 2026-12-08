import 'package:flutter/material.dart';
import '../services/order_service.dart';

class TrackOrderScreen extends StatefulWidget {
  const TrackOrderScreen({super.key});

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _orderData;

  Future<void> _searchOrder() async {
    if (_codeController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _orderData = null;
    });

    try {
      final result = await OrderService.trackByCode(_codeController.text);
      setState(() {
        if (result['success'] == true) {
          _orderData = result['data'] as Map<String, dynamic>;
        } else {
          _errorMessage = result['message'] as String?;
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal terhubung ke server: $e';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trackings = (_orderData?['trackings'] as List<dynamic>?) ?? [];
    final items = (_orderData?['items'] as List<dynamic>?) ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lacak Status Laundry'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Kode Resi Order',
                      hintText: 'Contoh: LT-20261206-1107',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _searchOrder(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _isLoading ? null : _searchOrder,
                    icon: const Icon(Icons.search),
                    label: const Text('Lacak'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_isLoading) const CircularProgressIndicator(),
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade800),
                ),
              ),
            if (_orderData != null)
              Expanded(
                child: ListView(
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _orderData!['orderCode'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    _orderData!['status'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Outlet: ${_orderData!['tenant']?['name'] ?? '-'}'),
                            Text('Total: Rp ${_orderData!['totalPrice']} (${_orderData!['paymentStatus']})'),
                            if (_orderData!['notes'] != null)
                              Text('Catatan: ${_orderData!['notes']}'),
                            const Divider(height: 24),
                            const Text(
                              'Rincian Layanan:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            ...items.map((item) => Text(
                                  '• ${item['service']?['name']} (${item['quantity']} ${item['service']?['unit']}) — Rp ${item['subtotal']}',
                                )),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Riwayat Pengerjaan',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...trackings.reversed.map((t) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.check_circle, color: Colors.teal),
                            title: Text(
                              t['status'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(t['note'] ?? ''),
                          ),
                        )),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}