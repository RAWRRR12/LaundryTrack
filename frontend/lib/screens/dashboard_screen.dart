import 'package:flutter/material.dart';
import '../core/session_manager.dart';
import '../services/auth_service.dart';
import '../services/order_service.dart';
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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final user = await SessionManager.getUser();
      final tenant = await SessionManager.getTenant();
      final orders = await OrderService.getOrders();
      setState(() {
        _user = user;
        _tenant = tenant;
        _orders = orders;
      });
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
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _showCreateOrderDialog() async {
    List services = [];
    try {
      services = await OrderService.getServices();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil layanan: $e')),
      );
      return;
    }

    if (services.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outlet belum memiliki layanan aktif.')),
      );
      return;
    }

    if (!mounted) return;

    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();
    String selectedServiceId = services.first['id'] as String;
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
                    TextField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'Email Pelanggan *'),
                    ),
                    TextField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(labelText: 'No. HP Pelanggan'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedServiceId,
                      decoration: const InputDecoration(labelText: 'Pilih Layanan'),
                      items: services.map<DropdownMenuItem<String>>((s) {
                        return DropdownMenuItem<String>(
                          value: s['id'] as String,
                          child: Text('${s['name']} (Rp ${s['price']}/${s['unit']})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedServiceId = val);
                        }
                      },
                    ),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Berat / Jumlah (Kg / Pcs) *'),
                    ),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: paymentStatus,
                      decoration: const InputDecoration(labelText: 'Status Pembayaran'),
                      items: const [
                        DropdownMenuItem(value: 'UNPAID', child: Text('Belum Bayar (UNPAID)')),
                        DropdownMenuItem(value: 'PAID', child: Text('Lunas (PAID)')),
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

  Future<void> _showCustomerOrderDialog() async {
    List tenants = [];
    try {
      tenants = await OrderService.getPublicTenants();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil daftar outlet: $e')),
      );
      return;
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
    List currentServices = selectedTenant['services'] as List;
    String selectedServiceId = currentServices.first['id'] as String;
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Pesan Laundry'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedTenant['id'] as String,
                      decoration: const InputDecoration(labelText: 'Pilih Outlet Laundry'),
                      items: availableTenants.map<DropdownMenuItem<String>>((t) {
                        return DropdownMenuItem<String>(
                          value: t['id'] as String,
                          child: Text(t['name'] ?? ''),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          final found = availableTenants.firstWhere((t) => t['id'] == val) as Map;
                          final srvs = found['services'] as List;
                          setDialogState(() {
                            selectedTenant = found;
                            currentServices = srvs;
                            selectedServiceId = srvs.first['id'] as String;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedServiceId,
                      decoration: const InputDecoration(labelText: 'Pilih Layanan'),
                      items: currentServices.map<DropdownMenuItem<String>>((s) {
                        return DropdownMenuItem<String>(
                          value: s['id'] as String,
                          child: Text('${s['name']} (Rp ${s['price']}/${s['unit']})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedServiceId = val);
                        }
                      },
                    ),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Perkiraan Berat / Jumlah (Kg / Pcs) *'),
                    ),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Catatan / Alamat Jemput (opsional)'),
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

  @override
  Widget build(BuildContext context) {
    final role = (_user?['role'] as String?) ?? '';
    final isStaffOrOwner = role == 'OWNER' || role == 'STAFF';
    final isCustomer = role == 'CUSTOMER';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tenant?['name'] ?? 'LaundryTrack'),
            Text(
              '${_user?['name'] ?? ''} ($role)',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (role == 'OWNER')
            IconButton(
              tooltip: 'Kelola Outlet (Layanan & Staf)',
              icon: const Icon(Icons.storefront),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManageOutletScreen()),
                );
              },
            ),
          IconButton(
            tooltip: 'Lacak Resi',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TrackOrderScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Profil Saya',
            icon: const Icon(Icons.account_circle),
            onPressed: () async {
              final updated = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
              if (updated == true) _loadInitialData();
            },
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loadInitialData,
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: isStaffOrOwner
          ? FloatingActionButton.extended(
              onPressed: _showCreateOrderDialog,
              icon: const Icon(Icons.add),
              label: const Text('Order Baru'),
            )
          : isCustomer
              ? FloatingActionButton.extended(
                  onPressed: _showCustomerOrderDialog,
                  icon: const Icon(Icons.local_laundry_service),
                  label: const Text('Pesan Laundry'),
                )
              : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? const Center(child: Text('Belum ada transaksi order.'))
              : RefreshIndicator(
                  onRefresh: _loadInitialData,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final order = _orders[index] as Map;
                      final customer = order['customer'] as Map?;
                      final orderTenant = order['tenant'] as Map?;
                      final isPaid = order['paymentStatus'] == 'PAID';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                order['orderCode'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Chip(
                                label: Text(
                                  order['status'] ?? '',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCustomer
                                    ? 'Outlet: ${orderTenant?['name'] ?? '-'}'
                                    : 'Pelanggan: ${customer?['name'] ?? '-'}',
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    'Rp ${order['totalPrice']}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isPaid ? Colors.green.shade100 : Colors.orange.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      order['paymentStatus'] ?? 'UNPAID',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isPaid ? Colors.green.shade900 : Colors.orange.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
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
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
