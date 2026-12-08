import 'package:flutter/material.dart';
import '../core/session_manager.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  final _outletNameCtrl = TextEditingController();
  final _outletAddressCtrl = TextEditingController();
  final _outletPhoneCtrl = TextEditingController();

  String _role = '';
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = await SessionManager.getUser();
    final tenant = await SessionManager.getTenant();
    if (!mounted) return;
    setState(() {
      _role = (user?['role'] as String?) ?? '';
      _nameCtrl.text = (user?['name'] as String?) ?? '';
      _emailCtrl.text = (user?['email'] as String?) ?? '';
      _phoneCtrl.text = (user?['phone'] as String?) ?? '';
      if (tenant != null) {
        _outletNameCtrl.text = (tenant['name'] as String?) ?? '';
        _outletAddressCtrl.text = (tenant['address'] as String?) ?? '';
        _outletPhoneCtrl.text = (tenant['phone'] as String?) ?? '';
      }
      _isLoading = false;
    });
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama lengkap wajib diisi.')),
      );
      return;
    }
    if (_role == 'OWNER' && _outletNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama outlet wajib diisi.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final res = await AuthService.updateProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      password: _passwordCtrl.text.trim(),
      outletName: _role == 'OWNER' ? _outletNameCtrl.text.trim() : null,
      outletAddress: _role == 'OWNER' ? _outletAddressCtrl.text.trim() : null,
      outletPhone: _role == 'OWNER' ? _outletPhoneCtrl.text.trim() : null,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res['message'] ?? '')),
    );

    if (res['success'] == true) {
      _passwordCtrl.clear();
      Navigator.pop(context, true);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _outletNameCtrl.dispose();
    _outletAddressCtrl.dispose();
    _outletPhoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = _role == 'OWNER';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                              const Text(
                                'Informasi Akun',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Chip(label: Text(_role)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailCtrl,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Email (Tidak dapat diubah)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Nama Lengkap *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Nomor HP / WhatsApp',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password Baru (Kosongkan jika tidak ganti)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isOwner) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Informasi Outlet Laundry',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _outletNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Nama Outlet *',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _outletPhoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Telepon Outlet',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _outletAddressCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Alamat Lengkap Outlet',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _saveProfile,
                    icon: const Icon(Icons.save),
                    label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
                  ),
                ],
              ),
            ),
    );
  }
}
