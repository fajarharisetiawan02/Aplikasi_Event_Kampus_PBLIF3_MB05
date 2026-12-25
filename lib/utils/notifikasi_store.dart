import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/notifikasi_service.dart';

// Jumlah notifikasi yang belum dibaca untuk badge lonceng. Dimuat berkala selama
// layar utama (mahasiswa, penyelenggara, atau admin) terbuka.
class NotifikasiStore {
  static final ValueNotifier<int> belumDibaca = ValueNotifier<int>(0);

  static const Duration _jeda = Duration(seconds: 15);
  static Timer? _timer;
  static bool _sedangMuat = false;

  static void mulai() {
    _timer?.cancel();
    muat();
    _timer = Timer.periodic(_jeda, (_) => muat());
  }

  // Kosongkan angka supaya tidak terbawa ke akun berikutnya.
  static void berhenti() {
    _timer?.cancel();
    _timer = null;
    belumDibaca.value = 0;
  }

  static Future<void> muat() async {
    if (_sedangMuat) return;
    _sedangMuat = true;
    try {
      setel(await NotifikasiService.jumlah());
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangMuat = false;
    }
  }

  static void setel(int jumlah) {
    belumDibaca.value = jumlah < 0 ? 0 : jumlah;
  }

  static void kurangi() => setel(belumDibaca.value - 1);
}
