import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_colors.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController(text: AuthService.currentUser?.nama);
  final _nimController = TextEditingController(text: AuthService.currentUser?.nim);
  final _noHpController = TextEditingController(text: AuthService.currentUser?.noHp);

  bool _isLoading = false;

  // NIM berasal dari kampus, jadi kalau sudah terisi tidak boleh diubah lagi.
  final bool _nimTerkunci = (AuthService.currentUser?.nim ?? '').trim().isNotEmpty;

  @override
  void dispose() {
    _namaController.dispose();
    _nimController.dispose();
    _noHpController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await AuthService.updateProfile(
        nama: _namaController.text.trim(),
        nim: _nimController.text.trim(),
        noHp: _noHpController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui')),
      );
      Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                const SizedBox(height: 24),
                TextFormField(
                  controller: _namaController,
                  decoration: appInput(label: 'Nama Lengkap', icon: Icons.person_outline),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Nama wajib diisi';
                    if (value.trim().length < 3) return 'Nama minimal 3 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nimController,
                  enabled: !_nimTerkunci,
                  keyboardType: TextInputType.number,
                  decoration: appInput(
                    label: _nimTerkunci ? 'NIM / NIP' : 'NIM / NIP (opsional)',
                    icon: Icons.badge_outlined,
                  ).copyWith(
                    helperText: _nimTerkunci
                        ? 'NIM berasal dari kampus dan tidak dapat diubah.'
                        : 'Setelah diisi, NIM tidak dapat diubah lagi.',
                  ),
                  validator: (value) {
                    if (_nimTerkunci) return null;
                    if (value == null || value.trim().isEmpty) return null;
                    if (!RegExp(r'^[0-9]{6,15}$').hasMatch(value.trim())) return 'Hanya boleh angka (6-15 digit)';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _noHpController,
                  keyboardType: TextInputType.phone,
                  decoration: appInput(label: 'Nomor HP', icon: Icons.phone_outlined),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Nomor HP wajib diisi';
                    if (!RegExp(r'^[0-9]{9,13}$').hasMatch(value.trim())) return 'Nomor HP tidak valid';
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