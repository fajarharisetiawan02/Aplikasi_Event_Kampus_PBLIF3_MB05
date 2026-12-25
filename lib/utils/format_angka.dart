import 'package:flutter/services.dart';

// Menulis angka dengan titik ribuan: 1500000 menjadi 1.500.000.
String ribuan(int nilai) {
  final angka = nilai.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return nilai < 0 ? '-$angka' : angka;
}

// Membaca isian yang memakai titik ribuan ("1.500.000") menjadi angka. Kosong atau bukan angka: null.
int? angkaDari(String? teks) => int.tryParse((teks ?? '').replaceAll('.', '').trim());

// Pemformat isian: hanya angka, titik ribuan muncul sendiri saat mengetik, dan kursor tetap di tempatnya.
class FormatRibuan extends TextInputFormatter {
  const FormatRibuan();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    final semua = baru.text;
    var angka = semua.replaceAll(RegExp(r'\D'), '');
    if (angka.isEmpty) return const TextEditingValue();

    // Buang nol di depan ("007" menjadi "7"), tetapi "0" tetap boleh.
    final nolDepan = angka.length - angka.replaceFirst(RegExp(r'^0+(?=\d)'), '').length;
    angka = angka.substring(nolDepan);

    final posisi = baru.selection.baseOffset.clamp(0, semua.length);
    var digitSebelumKursor = RegExp(r'\d').allMatches(semua.substring(0, posisi)).length - nolDepan;
    if (digitSebelumKursor < 0) digitSebelumKursor = 0;

    final teks = angka.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

    var kursor = 0;
    var terhitung = 0;
    while (kursor < teks.length && terhitung < digitSebelumKursor) {
      if (teks[kursor] != '.') terhitung++;
      kursor++;
    }
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: kursor));
  }
}
