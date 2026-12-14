import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../services/outlet_service.dart';

class ManageOutletScreen extends StatefulWidget {
  const ManageOutletScreen({super.key});

  @override
  State<ManageOutletScreen> createState() => _ManageOutletScreenState();
}

class _ManageOutletScreenState extends State<ManageOutletScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List _services = [];
  List _staffList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final services = await OutletService.getMyServices();
      final staff = await OutletService.getMyStaff();
      if (mounted) {
        setState(() {
          _services = services as List;
          _staffList = staff as List;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showServiceDialog([Map? existing]) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name'] ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? '${existing['price']}' : '',
    );
    final estCtrl = TextEditingController(
      text: existing != null ? '${existing['estimatedHours']}' : '24',
    );
    String unit = (existing?['unit'] as String?) ?? 'KG';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Ubah Layanan' : 'Tambah Layanan Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Layanan (misal: Cuci Komplit) *',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga (Rp) *',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: unit,
                  decoration: const InputDecoration(labelText: 'Satuan Hitung'),
                  items: const [
                    DropdownMenuItem(value: 'KG', child: Text('Per Kilogram (KG)')),
                    DropdownMenuItem(value: 'PCS', child: Text('Per Satuan (PCS)')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => unit = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: estCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Estimasi Selesai (Jam)',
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
                final name = nameCtrl.text.trim();
                final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                final est = int.tryParse(estCtrl.text.trim()) ?? 24;
                if (name.isEmpty || price <= 0) return;

                Navigator.pop(ctx);
                final res = isEdit
                    ? await OutletService.updateService(
                        existing['id'] as String,
                        name: name,
                        price: price,
                        unit: unit,
                        estimatedHours: est,
                      )
                    : await OutletService.createService(
                        name: name,
                        price: price,
                        unit: unit,
                        estimatedHours: est,
                      );

                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      res['success'] == true
                          ? (isEdit ? 'Layanan diperbarui!' : 'Layanan ditambahkan!')
                          : (res['message'] ?? 'Operasi gagal'),
                    ),
                  ),
                );
                _loadData();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateStaffDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Akun Staf'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email Login *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'No. HP (Opsional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata Sandi Awal *'),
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
              if (nameCtrl.text.trim().isEmpty ||
                  emailCtrl.text.trim().isEmpty ||
                  passCtrl.text.isEmpty) {
                return;
              }
              Navigator.pop(ctx);
              final res = await OutletService.createStaff(
                name: nameCtrl.text.trim(),
                email: emailCtrl.text.trim(),
                password: passCtrl.text,
                phone: phoneCtrl.text.trim(),
              );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    res['success'] == true
                        ? 'Akun staf berhasil dibuat!'
                        : (res['message'] ?? 'Gagal menambah staf'),
                  ),
                ),
              );
              _loadData();
            },
            child: const Text('Buat Akun'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isServiceTab = _tabController.index == 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Outlet'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.local_laundry_service_outlined), text: 'Layanan & Harga'),
            Tab(icon: Icon(Icons.badge_outlined), text: 'Daftar Staf'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isServiceTab ? () => _showServiceDialog() : _showCreateStaffDialog,
        icon: const Icon(Icons.add),
        label: Text(isServiceTab ? 'Tambah Layanan' : 'Tambah Staf'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Services
                _services.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada layanan. Tekan tombol "+ Tambah Layanan".',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: _services.length,
                        itemBuilder: (context, index) {
                          final srv = _services[index] as Map;
                          final isActive = srv['isActive'] == true;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? AppTheme.primaryLight
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.dry_cleaning_outlined,
                                      color: isActive
                                          ? AppTheme.primaryDark
                                          : AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          srv['name'] ?? '',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: isActive
                                                ? AppTheme.textPrimary
                                                : AppTheme.textSecondary,
                                            decoration: isActive
                                                ? null
                                                : TextDecoration.lineThrough,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Rp ${srv['price']} / ${srv['unit']} • Est. ${srv['estimatedHours']} jam',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.primaryDark,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: isActive,
                                    onChanged: (val) async {
                                      await OutletService.updateService(
                                        srv['id'] as String,
                                        isActive: val,
                                      );
                                      _loadData();
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Ubah Layanan',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _showServiceDialog(srv),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                // Tab 2: Staff
                _staffList.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada akun staf di outlet ini.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: _staffList.length,
                        itemBuilder: (context, index) {
                          final stf = _staffList[index] as Map;
                          final name = (stf['name'] as String?) ?? 'S';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.primaryLight,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'S',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                              title: Text(
                                name,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${stf['email']}${stf['phone'] != null && (stf['phone'] as String).isNotEmpty ? ' • ${stf['phone']}' : ''}',
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'STAF',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
    );
  }
}
