import 'dart:async';

import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';

// Komponen bersama halaman Masuk dan Daftar supaya keduanya serasi.

const Color _garisField = Color(0xFFC9D3E6);
const Color _isiField = Colors.white;

InputDecoration authInput({
  required String label,
  required IconData icon,
  String? hint,
  Widget? suffix,
  Color? isi,
}) {
  OutlineInputBorder garis(Color warna, [double tebal = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: warna, width: tebal),
      );

  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, size: 20),
    prefixIconColor: WidgetStateColor.resolveWith(
      (s) => s.contains(WidgetState.focused) ? AppColors.primaryBlue : const Color(0xFF8A94A6),
    ),
    suffixIcon: suffix,
    filled: true,
    fillColor: isi ?? _isiField,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    border: garis(_garisField),
    enabledBorder: garis(_garisField),
    focusedBorder: garis(AppColors.primaryBlue, 1.6),
    errorBorder: garis(const Color(0xFFDC2626)),
    focusedErrorBorder: garis(const Color(0xFFDC2626), 1.6),
  );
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
          style: const TextStyle(fontSize: 14, height: 1.45, color: Color(0xFF6B7385)),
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
