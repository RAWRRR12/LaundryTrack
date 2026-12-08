import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/order_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final String role;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    required this.role,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Map? _order;
  bool _isLoading = true;
  bool _hasChanges = false;

  static const List<String> _orderStatuses = [
    'PENDING',
    'PICKED_UP',
    'WASHING',
    'DRYING',
    'IRONING',
    'READY',
    'DELIVERED',
    'CANCELLED',
  ];

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    try {
      final data = await OrderService.getOrderById(widget.orderId);
      if (mounted) {
        setState(() => _order = data);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat detail: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $h:$min';
  }

  Future<void> _showUpdateSheet() async {
    if (_order == null) return;
    String selectedStatus = _order!['status'] as String;
    String selectedPayment = _order!['paymentStatus'] as String;
    final noteCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Update Order ${_order!['orderCode']}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status Pengerjaan',
                      border: OutlineInputBorder(),
                    ),
                    items: _orderStatuses
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedStatus = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Progres (misal: Sedang disetrika)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedPayment,
                    decoration: const InputDecoration(
                      labelText: 'Status Pembayaran',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'UNPAID', child: Text('UNPAID')),
                      DropdownMenuItem(value: 'PAID', child: Text('PAID')),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedPayment = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final id = _order!['id'] as String;
                      bool changed = false;
                      if (selectedStatus != _order!['status'] || noteCtrl.text.isNotEmpty) {
                        await OrderService.updateOrderStatus(
                          id,
                          selectedStatus,
                          note: noteCtrl.text.trim(),
                        );
                        changed = true;
                      }
                      if (selectedPayment != _order!['paymentStatus']) {
                        await OrderService.updatePaymentStatus(id, selectedPayment);
                        changed = true;
                      }
                      if (changed) {
                        _hasChanges = true;
                        _loadDetail();
                      }
                    },
                    child: const Text('Simpan Perubahan'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isStaffOrOwner = widget.role == 'OWNER' || widget.role == 'STAFF';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _hasChanges);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Pesanan'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: _loadDetail,
            ),
          ],
        ),
        bottomNavigationBar: (!_isLoading && _order != null && isStaffOrOwner)
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    onPressed: _showUpdateSheet,
                    icon: const Icon(Icons.edit_note),
                    label: const Text('Update Status & Pembayaran'),
                  ),
                ),
              )
            : null,
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _order == null
                ? const Center(child: Text('Data order tidak ditemukan.'))
                : RefreshIndicator(
                    onRefresh: _loadDetail,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeaderCard(),
                          const SizedBox(height: 12),
                          _buildInfoCard(),
                          const SizedBox(height: 12),
                          _buildItemsCard(),
                          const SizedBox(height: 12),
                          _buildTimelineCard(),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    final orderCode = (_order!['orderCode'] as String?) ?? '-';
    final status = (_order!['status'] as String?) ?? '-';
    final paymentStatus = (_order!['paymentStatus'] as String?) ?? 'UNPAID';
    final isPaid = paymentStatus == 'PAID';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    orderCode,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: orderCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kode resi berhasil disalin!')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Salin Resi'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Dibuat: ${_formatDateTime(_order!['createdAt'] as String?)}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Chip(label: Text(status)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPaid ? Colors.green.shade100 : Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isPaid ? 'LUNAS (PAID)' : 'BELUM BAYAR (UNPAID)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isPaid ? Colors.green.shade900 : Colors.orange.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    final tenant = _order!['tenant'] as Map?;
    final customer = _order!['customer'] as Map?;
    final notes = (_order!['notes'] as String?) ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Outlet & Pelanggan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Text('Outlet: ${tenant?['name'] ?? '-'}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (tenant?['address'] != null && (tenant!['address'] as String).isNotEmpty)
              Text('Alamat Outlet: ${tenant['address']}', style: const TextStyle(fontSize: 13)),
            if (tenant?['phone'] != null && (tenant!['phone'] as String).isNotEmpty)
              Text('Telp Outlet: ${tenant['phone']}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            Text('Pelanggan: ${customer?['name'] ?? '-'}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (customer?['phone'] != null && (customer!['phone'] as String).isNotEmpty)
              Text('No. HP: ${customer['phone']}', style: const TextStyle(fontSize: 13)),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Text('Catatan: $notes', style: const TextStyle(fontSize: 13)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemsCard() {
    final items = (_order!['items'] as List?) ?? [];
    final totalPrice = _order!['totalPrice'] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rincian Layanan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            ...items.map((item) {
              final mapItem = item as Map;
              final service = mapItem['service'] as Map?;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            service?['name'] ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${mapItem['quantity']} ${service?['unit'] ?? ''} x Rp${service?['price'] ?? 0}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Rp ${mapItem['subtotal'] ?? 0}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              );
            }),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Tagihan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                Text(
                  'Rp $totalPrice',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineCard() {
    final trackings = (_order!['trackings'] as List?) ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat Progres Cucian',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            if (trackings.isEmpty)
              const Text('Belum ada riwayat progres.')
            else
              ...trackings.reversed.map((t) {
                final trk = t as Map;
                final updatedBy = trk['updatedBy'] as Map?;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Icon(Icons.check_circle, size: 18, color: Colors.blue),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trk['status'] ?? '-',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (trk['note'] != null && (trk['note'] as String).isNotEmpty)
                              Text(trk['note'] as String),
                            Text(
                              '${_formatDateTime(trk['createdAt'] as String?)}${updatedBy != null ? ' • oleh ${updatedBy['name']} (${updatedBy['role']})' : ''}',
                              style: const TextStyle(fontSize: 11, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
