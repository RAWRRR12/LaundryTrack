import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';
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
  bool _hasChanged = false;

  static const _statusOptions = [
    {'value': 'PENDING', 'label': 'Menunggu Antrean'},
    {'value': 'WASHING', 'label': 'Sedang Dicuci'},
    {'value': 'DRYING', 'label': 'Sedang Dikeringkan'},
    {'value': 'IRONING', 'label': 'Sedang Disetrika'},
    {'value': 'READY', 'label': 'Siap Diambil'},
    {'value': 'DELIVERED', 'label': 'Selesai'},
    {'value': 'CANCELLED', 'label': 'Dibatalkan'},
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

  Future<void> _showUpdateSheet() async {
    if (_order == null) return;

    String selectedStatus = (_order!['status'] as String?) ?? 'PENDING';
    String paymentStatus = (_order!['paymentStatus'] as String?) ?? 'UNPAID';
    final noteCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Perbarui Status (${_order!['orderCode']})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(labelText: 'Tahap Pengerjaan'),
                    items: _statusOptions
                        .map((s) => DropdownMenuItem(
                              value: s['value'],
                              child: Text(s['label']!),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedStatus = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Progres (misal: Masuk mesin pengering)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: paymentStatus,
                    decoration: const InputDecoration(labelText: 'Status Pembayaran'),
                    items: const [
                      DropdownMenuItem(value: 'UNPAID', child: Text('Belum Bayar')),
                      DropdownMenuItem(value: 'PAID', child: Text('Sudah Lunas')),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => paymentStatus = val);
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await OrderService.updateOrderStatus(
                          _order!['id'] as String,
                          selectedStatus,
                          note: noteCtrl.text.trim(),
                        );
                        if (paymentStatus != _order!['paymentStatus']) {
                          await OrderService.updatePaymentStatus(
                            _order!['id'] as String,
                            paymentStatus,
                          );
                        }
                        _hasChanged = true;
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Status pesanan diperbarui!')),
                        );
                        _loadDetail();
                      },
                      child: const Text('Simpan Perubahan'),
                    ),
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
    final items = (_order?['items'] as List?) ?? [];
    final trackings = (_order?['trackings'] as List?) ?? [];
    final customer = _order?['customer'] as Map?;
    final tenant = _order?['tenant'] as Map?;
    final isPaid = _order?['paymentStatus'] == 'PAID';
    final status = (_order?['status'] as String?) ?? 'PENDING';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _hasChanged);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _hasChanged),
          ),
          title: const Text('Detail Pesanan'),
          actions: [
            IconButton(
              tooltip: 'Muat Ulang',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadDetail,
            ),
          ],
        ),
        floatingActionButton: isStaffOrOwner && _order != null
            ? FloatingActionButton.extended(
                onPressed: _showUpdateSheet,
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Update Status'),
              )
            : null,
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _order == null
                ? const Center(child: Text('Data pesanan tidak ditemukan.'))
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: RefreshIndicator(
                        onRefresh: _loadDetail,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                          children: [
                            // Header Card: Order Code & Status
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _order!['orderCode'] ?? '',
                                            style: const TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Salin Kode Resi',
                                          icon: const Icon(Icons.copy_rounded, size: 20),
                                          onPressed: () {
                                            Clipboard.setData(
                                              ClipboardData(text: _order!['orderCode'] ?? ''),
                                            );
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Kode resi disalin!'),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        AppTheme.buildStatusBadge(status),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isPaid
                                                ? Colors.green.shade100
                                                : Colors.orange.shade100,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            isPaid ? 'SUDAH LUNAS' : 'BELUM BAYAR',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: isPaid
                                                  ? Colors.green.shade900
                                                  : Colors.orange.shade900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 24),
                                    if (tenant != null)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 6),
                                        child: Text(
                                          'Outlet: ${tenant['name']}${tenant['phone'] != null ? ' (${tenant['phone']})' : ''}',
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    if (customer != null)
                                      Text(
                                        'Pelanggan: ${customer['name']}${customer['phone'] != null && (customer['phone'] as String).isNotEmpty ? ' • ${customer['phone']}' : ''}',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    if (_order!['notes'] != null &&
                                        (_order!['notes'] as String).isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppTheme.border),
                                        ),
                                        child: Text(
                                          'Catatan: ${_order!['notes']}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Items Card
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Rincian Layanan & Biaya',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ...items.map((item) {
                                      final srv = item['service'] as Map?;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${srv?['name'] ?? 'Layanan'} (${item['quantity']} ${srv?['unit'] ?? ''})',
                                                style: const TextStyle(fontSize: 14),
                                              ),
                                            ),
                                            Text(
                                              'Rp ${item['subtotal']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    const Divider(height: 24),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Total Pembayaran',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          'Rp ${_order!['totalPrice']}',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Timeline Card
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Riwayat Progres Cucian',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    if (trackings.isEmpty)
                                      const Text(
                                        'Belum ada catatan progres.',
                                        style: TextStyle(color: AppTheme.textSecondary),
                                      )
                                    else
                                      ...trackings.reversed.toList().asMap().entries.map((entry) {
                                        final idx = entry.key;
                                        final t = entry.value as Map;
                                        final isLatest = idx == 0;
                                        final tStatus = (t['status'] as String?) ?? '';

                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 14),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                isLatest
                                                    ? Icons.radio_button_checked_rounded
                                                    : Icons.check_circle_rounded,
                                                color: isLatest
                                                    ? AppTheme.primary
                                                    : Colors.green,
                                                size: 22,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '${AppTheme.statusLabel(tStatus)}',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 14,
                                                        color: isLatest
                                                            ? AppTheme.primaryDark
                                                            : AppTheme.textPrimary,
                                                      ),
                                                    ),
                                                    if (t['note'] != null &&
                                                        (t['note'] as String).isNotEmpty)
                                                      Padding(
                                                        padding: const EdgeInsets.only(top: 2),
                                                        child: Text(
                                                          t['note'] as String,
                                                          style: const TextStyle(
                                                            fontSize: 13,
                                                            color: AppTheme.textSecondary,
                                                          ),
                                                        ),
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
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
      ),
    );
  }
}






