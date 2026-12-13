import 'package:flutter/material.dart';
import '../models/kategori_model.dart';
import '../services/kategori_service.dart';

// Ikon yang boleh dipilih admin untuk sebuah kategori. Kuncinya sama dengan daftar di backend.
const Map<String, IconData> ikonKategori = {
  'music_note': Icons.music_note,
  'sports_soccer': Icons.sports_soccer,
  'school': Icons.school,
  'palette': Icons.palette,
  'computer': Icons.computer,
  'theater_comedy': Icons.theater_comedy,
  'restaurant': Icons.restaurant,
  'volunteer_activism': Icons.volunteer_activism,
  'business_center': Icons.business_center,
  'science': Icons.science,
  'camera_alt': Icons.camera_alt,
  'mic': Icons.mic,
  'menu_book': Icons.menu_book,
  'groups': Icons.groups,
  'emoji_events': Icons.emoji_events,
  'favorite': Icons.favorite,
  'category': Icons.category,
};

IconData ikonKategoriDari(String? kunci) => ikonKategori[kunci] ?? Icons.category;

// Dipakai sebelum daftar dari server sampai (atau kalau server tidak terjangkau),
// supaya beranda dan jelajah tidak kosong.
const List<KategoriEvent> _kategoriAwal = [
  KategoriEvent(id: 0, nama: 'Musik', ikon: 'music_note'),
  KategoriEvent(id: 0, nama: 'Olahraga', ikon: 'sports_soccer'),
  KategoriEvent(id: 0, nama: 'Seminar', ikon: 'school'),
  KategoriEvent(id: 0, nama: 'Seni', ikon: 'palette'),
  KategoriEvent(id: 0, nama: 'Teknologi', ikon: 'computer'),
];

// Daftar kategori yang sedang berlaku. Layar yang menampilkannya mendengarkan notifier ini
// supaya ikut berubah saat admin menambah, mengganti, atau menghapus kategori.
final ValueNotifier<List<KategoriEvent>> daftarKategori = ValueNotifier(_kategoriAwal);

// Mengambil daftar terbaru dari server. Kalau gagal, daftar yang ada dibiarkan.
Future<void> muatKategori() async {
  try {
    final hasil = await KategoriService.getAll();
    if (hasil.isNotEmpty) daftarKategori.value = hasil;
  } catch (_) {}
}

// Dipakai halaman admin setelah mengubah kategori.
void terapkanKategori(List<KategoriEvent> hasil) {
  if (hasil.isNotEmpty) daftarKategori.value = hasil;
}

List<Map<String, dynamic>> get eventCategoryItems => [
      for (final k in daftarKategori.value) {'name': k.nama, 'icon': ikonKategoriDari(k.ikon)},
    ];

List<String> get eventCategoryNames => [for (final k in daftarKategori.value) k.nama];
