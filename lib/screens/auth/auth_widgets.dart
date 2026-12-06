import 'dart:async';

import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_input.dart';

// Komponen bersama halaman Masuk dan Daftar supaya keduanya serasi.

InputDecoration authInput({
  required String label,
  required IconData icon,
  String? hint,
  Widget? suffix,
  Color? isi,
}) {
  return appInput(label: label, hint: hint, icon: icon, suffix: suffix, isi: isi);
}

// Judul halaman dengan garis aksen kuning kecil di bawahnya.
class AuthJudul extends StatelessWidget {
  final String judul;
  final String sub;

  const AuthJudul({super.key, required this.judul, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.accentYellow,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          sub,
          style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

// Tombol utama penuh lebar dengan keadaan memuat.
class AuthTombol extends StatelessWidget {
  final String label;
  final bool memuat;
  final VoidCallback onTap;

  const AuthTombol({super.key, required this.label, required this.memuat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: memuat ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: memuat
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// Memunculkan isi halaman dengan memudar dan bergeser naik tipis, bergiliran
// menurut urutannya. Hanya berjalan sekali saat halaman pertama kali dibuka.
class AuthMuncul extends StatefulWidget {
  final int urutan;
  final Widget child;

  const AuthMuncul({super.key, required this.urutan, required this.child});

  @override
  State<AuthMuncul> createState() => _AuthMunculState();
}

class _AuthMunculState extends State<AuthMuncul> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  Timer? _tunggu;

  @override
  void initState() {
    super.initState();
    _tunggu = Timer(Duration(milliseconds: widget.urutan * 70), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _tunggu?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(_a),
        child: widget.child,
      ),
    );
  }
}
