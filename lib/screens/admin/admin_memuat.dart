import 'dart:async';

import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import 'admin_shell.dart';

// Layar muat web admin: logo, garis berjalan, dan tulisan "Memuat...".
// Ukurannya disamakan dengan layar muat di web/index.html.
class AdminMemuat extends StatelessWidget {
  const AdminMemuat({super.key});

  @override
  Widget build(BuildContext context) {
    final gelap = AppColors.modeGelap;

    return Scaffold(
      backgroundColor: gelap ? const Color(0xFF0E1628) : Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(gelap ? 'assets/images/logo_mode_gelap.png' : 'assets/images/logo.png', height: 84),
            const SizedBox(height: 24),
            SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 3,
                color: AppColors.primaryBlue,
                backgroundColor: gelap ? const Color(0xFF22304F) : const Color(0xFFDCE7FA),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Memuat...',
              style: TextStyle(fontSize: 13, color: gelap ? const Color(0xFF8FA0BF) : const Color(0xFF66758C)),
            ),
          ],
        ),
      ),
    );
  }
}

// Dipakai setelah berhasil masuk: tampil sebentar, lalu panel admin dibuka.
class AdminMasuk extends StatefulWidget {
  const AdminMasuk({super.key});

  @override
  State<AdminMasuk> createState() => _AdminMasukState();
}

class _AdminMasukState extends State<AdminMasuk> {
  Timer? _jeda;
  bool _siap = false;

  @override
  void initState() {
    super.initState();
    _jeda = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _siap = true);
    });
  }

  @override
  void dispose() {
    _jeda?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _siap ? const AdminShell() : const AdminMemuat();
}
