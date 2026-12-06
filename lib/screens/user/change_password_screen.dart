import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_colors.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _lamaController = TextEditingController();
  final _baruController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  bool _lihatLama = false;
  bool _lihatBaru = false;
  bool _lihatKonfirmasi = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _lamaController.dispose();
    _baruController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await AuthService.changePassword(
        currentPassword: _lamaController.text,
        newPassword: _baruController.text,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diganti')),
      );
      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _dekorasi(String label, bool lihat, VoidCallback onToggle) {
    return appInput(
      label: label,
      icon: Icons.lock_outline,
      suffix: IconButton(
        tooltip: lihat ? 'Sembunyikan password' : 'Tampilkan password',
        icon: Icon(lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined),
        onPressed: onToggle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                const SizedBox(height: 24),
                TextFormField(
                  controller: _lamaController,
                  obscureText: !_lihatLama,
                  decoration: _dekorasi('Password lama', _lihatLama, () => setState(() => _lihatLama = !_lihatLama)),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Password lama wajib diisi';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _baruController,
                  obscureText: !_lihatBaru,
                  decoration: _dekorasi('Password baru', _lihatBaru, () => setState(() => _lihatBaru = !_lihatBaru)),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Password baru wajib diisi';
                    if (value.length < 6) return 'Password minimal 6 karakter';
                    if (value == _lamaController.text) return 'Password baru harus berbeda dari yang lama';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _konfirmasiController,
                  obscureText: !_lihatKonfirmasi,
                  decoration: _dekorasi(
                    'Konfirmasi password baru',
                    _lihatKonfirmasi,
                    () => setState(() => _lihatKonfirmasi = !_lihatKonfirmasi),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Konfirmasi password wajib diisi';
                    if (value != _baruController.text) return 'Konfirmasi tidak cocok dengan password baru';
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleSave,
                    child: _isLoading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('Simpan', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
