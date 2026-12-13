import 'package:flutter/material.dart';
import '../../models/notifikasi_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/notifikasi_widgets.dart';

// Layar notifikasi untuk mahasiswa dan penyelenggara. Tiap peran memberi onNavigasi sendiri:
// mengembalikan true kalau notifikasi membawa ke tab lain, dan layar ini ditutup.
class NotifikasiScreen extends StatelessWidget {
  final bool Function(Notifikasi notifikasi)? onNavigasi;

  const NotifikasiScreen({super.key, this.onNavigasi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Notifikasi')),
      body: SafeArea(
        child: NotifikasiDaftar(
          onBuka: (n) {
            final pindah = onNavigasi?.call(n) ?? false;
            if (pindah) Navigator.pop(context);
          },
        ),
      ),
    );
  }
}
