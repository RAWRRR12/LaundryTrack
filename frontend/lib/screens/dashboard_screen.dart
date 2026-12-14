import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/session_manager.dart';
import '../services/auth_service.dart';
import '../services/order_service.dart';
import '../services/outlet_service.dart';
import 'login_screen.dart';
import 'manage_outlet_screen.dart';
import 'order_detail_screen.dart';
import 'profile_screen.dart';
import 'track_order_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map? _user;
  Map? _tenant;
  List _orders = [];
  List _publicTenants = [];
  bool _isLoading = true;
  int _selectedTab = 0;
  String _orderFilter = 'ALL';
  String _revenueFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final user = await SessionManager.getUser() as Map?;
      final tenant = await SessionManager.getTenant() as Map?;
      final role = user?['role'] as String? ?? 'CUSTOMER';

      final orders = await OrderService.getOrders();
      List publicTenants = [];
      if (role == 'CUSTOMER') {
        publicTenants = await OrderService.getPublicTenants();
      }

      if (mounted) {
        setState(() {
          _user = user;
          _tenant = tenant;
          _orders = orders;
          _publicTenants = publicTenants;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Aplikasi'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _showCreateOrderDialog() async {
    List services = [];
    try {
      services = await OutletService.getMyServices();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil layanan: $e')),
      );
      return;
    }

    final activeServices =
        services.where((s) => s['isActive'] != false).toList();

    if (activeServices.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buat layanan aktif dulu di menu Kelola Outlet sebelum membuat order.'),
        ),
      );
      return;
    }

    if (!mounted) return;

    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();
    String selectedServiceId = activeServices.first['id'] as String;
    String paymentStatus = 'UNPAID';

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Buat Order Laundry Baru'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Pelanggan *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'Email Pelanggan *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(labelText: 'No. HP Pelanggan'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedServiceId,
                      isExpanded: true,
                      itemHeight: null,
                      decoration: const InputDecoration(labelText: 'Pilih Layanan'),
                      selectedItemBuilder: (ctx) => activeServices.map<Widget>((s) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${s['name']} (Rp ${s['price']}/${s['unit']})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      items: activeServices.map<DropdownMenuItem<String>>((s) {
                        return DropdownMenuItem<String>(
                          value: s['id'] as String,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${s['name']}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Rp ${s['price']} / ${s['unit']}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.primaryDark, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedServiceId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Berat / Jumlah (Kg / Pcs) *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: paymentStatus,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Status Pembayaran'),
                      items: const [
                        DropdownMenuItem(value: 'UNPAID', child: Text('Belum Bayar')),
                        DropdownMenuItem(value: 'PAID', child: Text('Lunas')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => paymentStatus = val);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    final qty = double.tryParse(qtyCtrl.text) ?? 0;
                    if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || qty <= 0) {
                      return;
                    }
                    Navigator.pop(ctx);
                    final res = await OrderService.createOrder(
                      customerName: nameCtrl.text.trim(),
                      customerEmail: emailCtrl.text.trim(),
                      customerPhone: phoneCtrl.text.trim(),
                      serviceId: selectedServiceId,
                      quantity: qty,
                      notes: notesCtrl.text.trim(),
                      paymentStatus: paymentStatus,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res['success'] == true
                              ? 'Order berhasil dibuat!'
                              : (res['message'] ?? 'Gagal membuat order'),
                        ),
                      ),
                    );
                    _loadInitialData();
                  },
                  child: const Text('Simpan Order'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showCustomerOrderDialog({
    String? preselectedTenantId,
    String? preselectedServiceId,
  }) async {
    List tenants = _publicTenants;
    if (tenants.isEmpty) {
      try {
        tenants = await OrderService.getPublicTenants();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil daftar outlet: $e')),
        );
        return;
      }
    }

    final availableTenants = tenants
        .where((t) => (t['services'] as List?)?.isNotEmpty == true)
        .toList();

    if (availableTenants.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada outlet yang membuka layanan.')),
      );
      return;
    }

    if (!mounted) return;

    Map selectedTenant = availableTenants.first as Map;
    if (preselectedTenantId != null) {
      final match = availableTenants.where((t) => t['id'] == preselectedTenantId);
      if (match.isNotEmpty) selectedTenant = match.first as Map;
    }

    List currentServices = selectedTenant['services'] as List;
    String selectedServiceId = currentServices.first['id'] as String;
    if (preselectedServiceId != null &&
        currentServices.any((s) => s['id'] == preselectedServiceId)) {
      selectedServiceId = preselectedServiceId;
    }

    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final outletAddress = (selectedTenant['address'] ?? '').toString();
            return AlertDialog(
              title: const Text('Pesan Laundry'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      key: ValueKey('tenant_${selectedTenant['id']}'),
                      initialValue: selectedTenant['id'] as String,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Pilih Outlet Laundry'),
                      items: availableTenants.map<DropdownMenuItem<String>>((t) {
                        return DropdownMenuItem<String>(
                          value: t['id'] as String,
                          child: Text(t['name'] ?? '', overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          final found =
                              availableTenants.firstWhere((t) => t['id'] == val) as Map;
                          final srvs = found['services'] as List;
                          setDialogState(() {
                            selectedTenant = found;
                            currentServices = srvs;
                            selectedServiceId = srvs.first['id'] as String;
                          });
                        }
                      },
                    ),
                    if (outletAddress.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                outletAddress,
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey('service_$selectedServiceId'),
                      initialValue: selectedServiceId,
                      isExpanded: true,
                      itemHeight: null,
                      decoration: const InputDecoration(labelText: 'Pilih Layanan'),
                      selectedItemBuilder: (ctx) => currentServices.map<Widget>((s) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${s['name']} (Rp ${s['price']}/${s['unit']})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      items: currentServices.map<DropdownMenuItem<String>>((s) {
                        return DropdownMenuItem<String>(
                          value: s['id'] as String,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${s['name']}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Rp ${s['price']} / ${s['unit']}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.primaryDark, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedServiceId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Perkiraan Berat / Jumlah (Kg / Pcs) *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan Pesanan (Opsional)',
                        hintText: 'Misal: pisahkan pakaian putih / parfum ekstra',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    final qty = double.tryParse(qtyCtrl.text) ?? 0;
                    if (qty <= 0) return;

                    Navigator.pop(ctx);
                    final res = await OrderService.createCustomerOrder(
                      tenantId: selectedTenant['id'] as String,
                      serviceId: selectedServiceId,
                      quantity: qty,
                      notes: notesCtrl.text.trim(),
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res['success'] == true
                              ? 'Pesanan berhasil dibuat!'
                              : (res['message'] ?? 'Gagal membuat pesanan'),
                        ),
                      ),
                    );
                    _loadInitialData();
                  },
                  child: const Text('Kirim Pesanan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openOrderDetail(Map order, String role) async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(
          orderId: order['id'] as String,
          role: role,
        ),
      ),
    );
    if (changed == true) _loadInitialData();
  }

  Widget _buildOrderCard(Map order, {required bool isCustomer, required String role}) {
    final customer = order['customer'] as Map?;
    final orderTenant = order['tenant'] as Map?;
    final isPaid = order['paymentStatus'] == 'PAID';
    final status = (order['status'] as String?) ?? 'PENDING';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openOrderDetail(order, role),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order['orderCode'] ?? '',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  AppTheme.buildStatusBadge(status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    isCustomer ? Icons.storefront_outlined : Icons.person_outline,
                    size: 16,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isCustomer
                          ? 'Outlet: ${orderTenant?['name'] ?? '-'}'
                          : 'Pelanggan: ${customer?['name'] ?? '-'}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                                                ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        'Rp ${order['totalPrice']}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isPaid ? Colors.green.shade100 : Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isPaid ? 'LUNAS' : 'BELUM BAYAR',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isPaid ? Colors.green.shade900 : Colors.orange.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffOwnerHome(String role) {
    final activeOrders = _orders
        .where((o) => o['status'] != 'DELIVERED' && o['status'] != 'CANCELLED')
        .toList();
    final readyOrders = _orders.where((o) => o['status'] == 'READY').toList();
        final now = DateTime.now();
    final paidOrders = _orders.where((o) {
      if (o['paymentStatus'] != 'PAID') return false;
      if (_revenueFilter == 'ALL') return true;
      final rawDate = (o['updatedAt'] ?? o['createdAt'])?.toString();
      if (rawDate == null) return false;
      final dt = DateTime.tryParse(rawDate)?.toLocal();
      if (dt == null) return false;
      if (_revenueFilter == 'TODAY') {
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      }
      if (_revenueFilter == 'MONTH') {
        return dt.year == now.year && dt.month == now.month;
      }
      return true;
    });
    final totalRevenue = paidOrders.fold<num>(
      0,
      (sum, o) => sum + ((o['totalPrice'] as num?) ?? 0),
    );

    return RefreshIndicator(
      onRefresh: _loadInitialData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryDark, AppTheme.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${_user?['name'] ?? 'Admin'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_tenant?['name'] ?? 'Outlet'} • ${role == 'OWNER' ? 'Pemilik Outlet' : 'Staff Operasional'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryDark,
                        ),
                        onPressed: _showCreateOrderDialog,
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('Order Baru'),
                      ),
                    ),
                    const SizedBox(width: 10),
                                        Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: role == 'OWNER'
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ManageOutletScreen(),
                                  ),
                                );
                              }
                            : () => setState(() => _selectedTab = 2),
                        icon: Icon(
                          role == 'OWNER'
                              ? Icons.store_mall_directory_outlined
                              : Icons.qr_code_scanner,
                        ),
                        label: Text(role == 'OWNER' ? 'Kelola Outlet' : 'Lacak Resi'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  title: 'Cucian Aktif',
                  value: '${activeOrders.length}',
                  icon: Icons.local_laundry_service_outlined,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatCard(
                  title: 'Siap Diambil',
                  value: '${readyOrders.length}',
                  icon: Icons.check_circle_outline,
                  color: Colors.teal,
                ),
              ),
            ],
          ),
          if (role == 'OWNER') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'Periode Pendapatan:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Spacer(),
                for (final item in const [
                  ('TODAY', 'Hari Ini'),
                  ('MONTH', 'Bulan Ini'),
                  ('ALL', 'Semua'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _revenueFilter == item.$1
                              ? Colors.white
                              : AppTheme.textPrimary,
                        ),
                      ),
                      selected: _revenueFilter == item.$1,
                      selectedColor: Colors.green.shade700,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onSelected: (_) =>
                          setState(() => _revenueFilter = item.$1),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _buildStatCard(
              title: _revenueFilter == 'TODAY'
                  ? 'Pendapatan Lunas (Hari Ini)'
                  : _revenueFilter == 'MONTH'
                      ? 'Pendapatan Lunas (Bulan Ini)'
                      : 'Total Pendapatan Lunas (Semua)',
              value: 'Rp $totalRevenue',
              icon: Icons.payments_outlined,
              color: Colors.green.shade700,
            ),
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Antrean Cucian Aktif',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedTab = 1),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (activeOrders.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 42,
                      color: AppTheme.textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Belum ada cucian aktif saat ini.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _showCreateOrderDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Buat Order Pertama'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...activeOrders
                .take(5)
                .map((order) => _buildOrderCard(order, isCustomer: false, role: role)),
        ],
      ),
    );
  }

  Widget _buildCustomerHome(String role) {
    final activeOrders = _orders
        .where((o) => o['status'] != 'DELIVERED' && o['status'] != 'CANCELLED')
        .toList();

    return RefreshIndicator(
      onRefresh: _loadInitialData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryDark, AppTheme.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${_user?['name'] ?? 'Pelanggan'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Antar cucian ke outlet terdekat & pantau statusnya real-time.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryDark,
                        ),
                        onPressed: () => _showCustomerOrderDialog(),
                        icon: const Icon(Icons.local_laundry_service),
                        label: const Text('Pesan Laundry'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const TrackOrderScreen()),
                          );
                        },
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Lacak Resi'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (activeOrders.isNotEmpty) ...[
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cucian Sedang Diproses',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedTab = 1),
                  child: const Text('Riwayat'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...activeOrders
                .take(3)
                .map((o) => _buildOrderCard(o, isCustomer: true, role: role)),
          ],
          const SizedBox(height: 20),
          const Text(
            'Outlet Laundry Tersedia',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (_publicTenants.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Belum ada outlet laundry terdaftar.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            ..._publicTenants.map((tenant) {
              final services = (tenant['services'] as List?) ?? [];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                            child: const Icon(Icons.storefront, color: AppTheme.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tenant['name'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (tenant['address'] != null &&
                                    (tenant['address'] as String).isNotEmpty)
                                                                    Text(
                                    tenant['address'] as String,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      if (services.isEmpty)
                        const Text(
                          'Belum ada layanan aktif.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: services.map((srv) {
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => _showCustomerOrderDialog(
                                      preselectedTenantId: tenant['id'] as String,
                                      preselectedServiceId: srv['id'] as String,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary.withValues(alpha: 0.06),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.add_shopping_cart,
                                            size: 16,
                                            color: AppTheme.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  '${srv['name']}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  'Rp ${srv['price']} / ${srv['unit']}',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppTheme.primaryDark,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              onPressed: () => _showCustomerOrderDialog(
                                preselectedTenantId: tenant['id'] as String,
                              ),
                              child: const Text('Pesan'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildOrderLogTab(String role) {
    final isCustomer = role == 'CUSTOMER';
    final filteredOrders = _orders.where((o) {
      if (_orderFilter == 'ACTIVE') {
        return o['status'] != 'DELIVERED' && o['status'] != 'CANCELLED';
      }
      if (_orderFilter == 'DONE') {
        return o['status'] == 'DELIVERED' || o['status'] == 'CANCELLED';
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadInitialData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Semua (${_orders.length})'),
                  selected: _orderFilter == 'ALL',
                  onSelected: (_) => setState(() => _orderFilter = 'ALL'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Sedang Proses'),
                  selected: _orderFilter == 'ACTIVE',
                  onSelected: (_) => setState(() => _orderFilter = 'ACTIVE'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Selesai'),
                  selected: _orderFilter == 'DONE',
                  onSelected: (_) => setState(() => _orderFilter = 'DONE'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filteredOrders.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Tidak ada data pesanan pada filter ini.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              ),
            )
          else
            ...filteredOrders
                .map((o) => _buildOrderCard(o, isCustomer: isCustomer, role: role)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = _user?['role'] as String? ?? 'CUSTOMER';
    final isCustomer = role == 'CUSTOMER';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isCustomer ? 'LaundryTrack' : (_tenant?['name'] ?? 'LaundryTrack'),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadInitialData,
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: (_selectedTab == 0 || _selectedTab == 1)
          ? FloatingActionButton.extended(
              onPressed:
                  isCustomer ? () => _showCustomerOrderDialog() : _showCreateOrderDialog,
              icon: const Icon(Icons.add),
              label: Text(isCustomer ? 'Pesan Laundry' : 'Order Baru'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) async {
          if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrackOrderScreen()),
            );
            return;
          }
          if (index == 3) {
            final updated = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
            if (updated == true) _loadInitialData();
            return;
          }
          setState(() => _selectedTab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner_rounded),
            label: 'Lacak Resi',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _selectedTab == 0
              ? (isCustomer ? _buildCustomerHome(role) : _buildStaffOwnerHome(role))
              : _buildOrderLogTab(role),
    );
  }
}




















