import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'dashboard_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Controller umum
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  // Controller khusus Owner
  final _outletNameCtrl = TextEditingController();
  final _outletAddressCtrl = TextEditingController();
  final _outletPhoneCtrl = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _submitRegister({required bool isOwner}) async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final phone = _phoneCtrl.text.trim();
    final outletName = _outletNameCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Nama, email, dan password wajib diisi.');
      return;
    }

    if (isOwner && outletName.isEmpty) {
      setState(() => _errorMessage = 'Nama outlet laundry wajib diisi.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = isOwner
          ? await AuthService.registerOwner(
              name: name,
              email: email,
              password: password,
              phone: phone,
              outletName: outletName,
              outletAddress: _outletAddressCtrl.text.trim(),
              outletPhone: _outletPhoneCtrl.text.trim(),
            )
          : await AuthService.registerCustomer(
              name: name,
              email: email,
              password: password,
              phone: phone,
            );

      if (!mounted) return;

      if (result['success'] == true) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      } else {
        setState(() => _errorMessage = result['message'] as String?);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal terhubung ke server backend ($e)';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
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

  Widget _buildForm({required bool isOwner}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isOwner ? 'Informasi Pemilik (Owner)' : 'Informasi Pelanggan',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap *',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP / WhatsApp',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password *',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              if (isOwner) ...[
                const SizedBox(height: 24),
                const Text(
                  'Informasi Outlet Laundry',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _outletNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Outlet Laundry *',
                    hintText: 'Contoh: Bersih Kilat Laundry',
                    prefixIcon: Icon(Icons.storefront_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _outletAddressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Outlet',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _outletPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'No. Telepon Outlet (opsional)',
                    prefixIcon: Icon(Icons.call_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isLoading ? null : () => _submitRegister(isOwner: isOwner),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(isOwner ? 'Daftar & Buat Outlet' : 'Daftar sebagai Pelanggan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Daftar Akun Baru'),
          bottom: TabBar(
            onTap: (_) => setState(() => _errorMessage = null),
            tabs: const [
              Tab(icon: Icon(Icons.person), text: 'Pelanggan (Customer)'),
              Tab(icon: Icon(Icons.store), text: 'Buka Outlet (Owner)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildForm(isOwner: false),
            _buildForm(isOwner: true),
          ],
        ),
      ),
    );
  }
}
