int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

// Status satu pengajuan penarikan. Nilainya sama dengan kolom status di backend.
enum StatusPenarikan { menunggu, disetujui, dicairkan, ditolak, dibatalkan }

StatusPenarikan _status(String? s) {
  return StatusPenarikan.values.firstWhere((e) => e.name == s, orElse: () => StatusPenarikan.menunggu);
}

// Satu pengajuan penarikan hasil penjualan tiket.
class Penarikan {
  final int id;
  final int nominal;
  final String bank;
  final String nomorRekening;
  final String atasNama;
  final StatusPenarikan status;
  final String? catatanAdmin;

  // Nomor referensi bukti transfer yang diisi admin saat mencairkan.
  final String? referensi;
  final DateTime? dibuat;
  final DateTime? diproses;
  final DateTime? dicairkan;

  // Batas pencairan (7 hari kerja sejak diajukan) dan apakah sudah terlewat.
  final DateTime? tenggat;
  final bool terlambat;

  // Hanya ada di daftar admin.
  final String penyelenggaraNama;
  final String penyelenggaraEmail;
  final String penyelenggaraHp;

  const Penarikan({
    required this.id,
    required this.nominal,
    required this.bank,
    required this.nomorRekening,
    required this.atasNama,
    required this.status,
    required this.catatanAdmin,
    this.referensi,
    required this.dibuat,
    required this.diproses,
    required this.dicairkan,
    this.tenggat,
    this.terlambat = false,
    this.penyelenggaraNama = '',
    this.penyelenggaraEmail = '',
    this.penyelenggaraHp = '',
  });

  // Pengajuan yang masih bisa dibatalkan penyelenggara.
  bool get bisaDibatalkan => status == StatusPenarikan.menunggu;

  // Tenggat hanya relevan selama uangnya belum dicairkan.
  bool get punyaTenggat => status == StatusPenarikan.menunggu || status == StatusPenarikan.disetujui;

  factory Penarikan.fromJson(Map<String, dynamic> json) {
    final p = json['penyelenggara'] is Map ? Map<String, dynamic>.from(json['penyelenggara']) : const <String, dynamic>{};
    final catatan = '${json['catatan_admin'] ?? ''}'.trim();

    return Penarikan(
      id: _int(json['id']),
      nominal: _int(json['nominal']),
      bank: '${json['bank'] ?? ''}',
      nomorRekening: '${json['nomor_rekening'] ?? ''}',
      atasNama: '${json['atas_nama'] ?? ''}',
      status: _status(json['status'] as String?),
      catatanAdmin: catatan.isEmpty ? null : catatan,
      referensi: '${json['referensi'] ?? ''}'.isEmpty ? null : '${json['referensi']}',
      dibuat: DateTime.tryParse('${json['dibuat'] ?? ''}')?.toLocal(),
      diproses: DateTime.tryParse('${json['diproses'] ?? ''}')?.toLocal(),
      dicairkan: DateTime.tryParse('${json['dicairkan'] ?? ''}')?.toLocal(),
      tenggat: DateTime.tryParse('${json['tenggat'] ?? ''}'),
      terlambat: json['terlambat'] == true,
      penyelenggaraNama: '${p['nama'] ?? ''}',
      penyelenggaraEmail: '${p['email'] ?? ''}',
      penyelenggaraHp: '${p['no_hp'] ?? ''}',
    );
  }
}

// Ringkasan saldo hasil penjualan milik satu penyelenggara.
class SaldoPenjualan {
  final int pendapatanKotor;
  final double biayaPersen;
  final int biayaLayanan;
  final int pendapatanBersih;
  final int dalamProses;
  final int sudahDicairkan;
  final int saldoTersedia;
  final int minimumPenarikan;

  // Hasil penjualan event yang belum selesai: baru bisa ditarik setelah eventnya selesai.
  final int tertahan;
  final int hariKerjaCair;

  const SaldoPenjualan({
    required this.pendapatanKotor,
    required this.biayaPersen,
    required this.biayaLayanan,
    required this.pendapatanBersih,
    required this.dalamProses,
    required this.sudahDicairkan,
    required this.saldoTersedia,
    required this.minimumPenarikan,
    required this.tertahan,
    required this.hariKerjaCair,
  });

  bool get adaBiaya => biayaPersen > 0;

  factory SaldoPenjualan.fromJson(Map<String, dynamic> json) {
    return SaldoPenjualan(
      pendapatanKotor: _int(json['pendapatan_kotor']),
      biayaPersen: (json['biaya_persen'] as num?)?.toDouble() ?? 0,
      biayaLayanan: _int(json['biaya_layanan']),
      pendapatanBersih: _int(json['pendapatan_bersih']),
      dalamProses: _int(json['dalam_proses']),
      sudahDicairkan: _int(json['sudah_dicairkan']),
      saldoTersedia: _int(json['saldo_tersedia']),
      minimumPenarikan: _int(json['minimum_penarikan']),
      tertahan: _int(json['tertahan']),
      hariKerjaCair: _int(json['hari_kerja_cair']) == 0 ? 7 : _int(json['hari_kerja_cair']),
    );
  }
}

// Isi halaman Saldo di sisi penyelenggara: saldo dan riwayat penarikannya.
class RingkasanSaldo {
  final SaldoPenjualan saldo;
  final List<Penarikan> riwayat;

  const RingkasanSaldo({required this.saldo, required this.riwayat});

  factory RingkasanSaldo.fromJson(Map<String, dynamic> json) {
    return RingkasanSaldo(
      saldo: SaldoPenjualan.fromJson(Map<String, dynamic>.from(json['saldo'] ?? const {})),
      riwayat: [
        for (final e in (json['riwayat'] as List? ?? const [])) Penarikan.fromJson(Map<String, dynamic>.from(e)),
      ],
    );
  }
}

// Isi halaman Penarikan di admin web: hitungan per status dan daftar pengajuan.
class DaftarPenarikanAdmin {
  final int menunggu;
  final int disetujui;
  final int dicairkan;
  final int ditolak;
  final int terlambat;
  final int nominalMenunggu;
  final int nominalDisetujui;
  final int nominalDicairkan;
  final List<Penarikan> baris;

  const DaftarPenarikanAdmin({
    required this.menunggu,
    required this.disetujui,
    required this.dicairkan,
    required this.ditolak,
    required this.terlambat,
    required this.nominalMenunggu,
    required this.nominalDisetujui,
    required this.nominalDicairkan,
    required this.baris,
  });

  factory DaftarPenarikanAdmin.fromJson(Map<String, dynamic> json) {
    final r = Map<String, dynamic>.from(json['ringkasan'] ?? const {});
    return DaftarPenarikanAdmin(
      menunggu: _int(r['menunggu']),
      disetujui: _int(r['disetujui']),
      dicairkan: _int(r['dicairkan']),
      ditolak: _int(r['ditolak']),
      terlambat: _int(r['terlambat']),
      nominalMenunggu: _int(r['nominal_menunggu']),
      nominalDisetujui: _int(r['nominal_disetujui']),
      nominalDicairkan: _int(r['nominal_dicairkan']),
      baris: [
        for (final e in (json['baris'] as List? ?? const [])) Penarikan.fromJson(Map<String, dynamic>.from(e)),
      ],
    );
  }
}

// Nol tetap Rp0 (bukan "Gratis") karena ini uang.
String rupiahPenuh(int nilai) {
  final angka = nilai.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '${nilai < 0 ? '-' : ''}Rp$angka';
}

const _bulanSingkat = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

// "13 Des 2026, 21.05"
String waktuPenarikan(DateTime? d) {
  if (d == null) return '-';
  String dua(int x) => x.toString().padLeft(2, '0');
  return '${d.day} ${_bulanSingkat[d.month - 1]} ${d.year}, ${dua(d.hour)}.${dua(d.minute)}';
}

// Nomor rekening dengan spasi tiap empat digit supaya mudah dibaca dan disalin.
String rekeningTerbaca(String nomor) {
  final bersih = nomor.replaceAll(RegExp(r'\s'), '');
  return bersih.replaceAllMapped(RegExp(r'.{1,4}'), (m) => '${m[0]} ').trim();
}

// "22 Des 2026"
String tanggalSingkat(DateTime? d) => d == null ? '-' : '${d.day} ${_bulanSingkat[d.month - 1]} ${d.year}';
