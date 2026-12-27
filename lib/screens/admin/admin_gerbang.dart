import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../utils/admin_alamat.dart';
import 'admin_login_screen.dart';
import 'admin_memuat.dart';
import 'admin_shell.dart';

// Kalau sesi masih berlaku langsung ke panel, kalau tidak ke halaman masuk.
class AdminGerbang extends StatefulWidget {
  const AdminGerbang({super.key});

  @override
  State<AdminGerbang> createState() => _AdminGerbangState();
}

class _AdminGerbangState extends State<AdminGerbang> {
  late final Future<UserModel?> _sesi = _pulihkan();

  Future<UserModel?> _pulihkan() async {
    final user = await AuthService.pulihkanSesi();
    if (user != null && !user.isAdmin) {
      // sesi milik akun non-admin tidak boleh dipakai di panel admin
      await AuthService.logout();
      _keHalamanMasuk();
      return null;
    }
    if (user == null) _keHalamanMasuk();
    return user;
  }

  // Simpan halaman tujuan, lalu ke /masuk.
  void _keHalamanMasuk() {
    final a = AdminAlamat.sekarang.value;
    if (JalurAdmin.indeksDari(a.jalur) != null) AdminAlamat.tujuan = a;
    AdminAlamat.pergi(const AlamatAdmin(JalurAdmin.masuk));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _sesi,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const AdminMemuat();
        }
        return snap.data != null ? const AdminShell() : const AdminLoginScreen();
      },
    );
  }
}
