import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Alamat halaman web admin, mis. /keuangan/refund?status=menunggu.
class AlamatAdmin {
  const AlamatAdmin(this.jalur, [this.parameter = const {}]);

  final String jalur;
  final Map<String, String> parameter;

  Uri get uri => Uri(path: jalur, queryParameters: parameter.isEmpty ? null : parameter);

  factory AlamatAdmin.dariUri(Uri uri) {
    var jalur = uri.path;
    if (jalur.length > 1 && jalur.endsWith('/')) jalur = jalur.substring(0, jalur.length - 1);
    if (jalur.isEmpty) jalur = '/';
    return AlamatAdmin(jalur, Map<String, String>.of(uri.queryParameters));
  }

  @override
  bool operator ==(Object other) =>
      other is AlamatAdmin && other.jalur == jalur && mapEquals(other.parameter, parameter);

  @override
  int get hashCode => Object.hash(
        jalur,
        Object.hashAllUnordered(parameter.entries.map((e) => Object.hash(e.key, e.value))),
      );

  @override
  String toString() => uri.toString();
}

// Urutannya harus sama dengan menu di AdminShell.
class JalurAdmin {
  JalurAdmin._();

  static const masuk = '/login';
  static const pengajuan = '/penyelenggara/pengajuan';
  static const event = '/event/daftar-event';
  static const kategori = '/event/kategori';
  static const pengguna = '/pengguna/daftar-pengguna';
  static const penarikan = '/keuangan/penarikan-dana';
  static const refund = '/keuangan/refund';

  static const halaman = <String>[
    '/beranda',
    pengajuan,
    event,
    kategori,
    pengguna,
    '/laporan/rekap-event',
    penarikan,
    refund,
    '/akun/profil',
  ];

  // Nomor halaman untuk sebuah jalur; null bila jalur bukan halaman admin.
  static int? indeksDari(String jalur) {
    final i = halaman.indexOf(jalur);
    return i < 0 ? null : i;
  }
}

// Alamat yang sedang aktif. Diubah oleh menu (klik) dan oleh browser (tombol back, refresh, tautan).
class AdminAlamat {
  AdminAlamat._();

  static final ValueNotifier<AlamatAdmin> sekarang = ValueNotifier(const AlamatAdmin(JalurAdmin.masuk));

  // Alamat yang dibuka sebelum admin masuk; dibuka setelah berhasil masuk.
  static AlamatAdmin? tujuan;

  // Penyaring terakhir tiap halaman, supaya pindah menu tidak mengubah penyaring yang dipilih.
  static final Map<String, Map<String, String>> ingatan = {};

  static void pergi(AlamatAdmin alamat) {
    sekarang.value = alamat;
  }

  static AlamatAdmin untukHalaman(int i) {
    final jalur = JalurAdmin.halaman[i];
    return AlamatAdmin(jalur, ingatan[jalur] ?? const {});
  }

  // Nomor tab dari alamat, -1 kalau beda halaman.
  static int tabDari(String jalur, List<String> nama, {String kunci = 'status'}) {
    final a = sekarang.value;
    if (a.jalur != jalur) return -1;
    final i = nama.indexOf(a.parameter[kunci] ?? nama.first);
    return i < 0 ? 0 : i;
  }

  // Mencatat tab yang dipilih ke alamat. Tab pertama ("semua") tidak ditulis supaya alamat tetap pendek.
  static void setStatus(String jalur, List<String> nama, int tab, {String kunci = 'status'}) {
    final p = tab <= 0 ? <String, String>{} : <String, String>{kunci: nama[tab]};
    ingatan[jalur] = p;
    pergi(AlamatAdmin(jalur, p));
  }
}

// Membaca alamat dari browser menjadi AlamatAdmin dan sebaliknya.
class PenguraiAlamatAdmin extends RouteInformationParser<AlamatAdmin> {
  @override
  Future<AlamatAdmin> parseRouteInformation(RouteInformation routeInformation) {
    // SynchronousFuture: alamat sudah diketahui sebelum frame pertama digambar.
    return SynchronousFuture<AlamatAdmin>(AlamatAdmin.dariUri(routeInformation.uri));
  }

  @override
  RouteInformation? restoreRouteInformation(AlamatAdmin configuration) {
    return RouteInformation(uri: configuration.uri);
  }
}

// Menampilkan [awal] dan menjaga alamat di browser tetap sama dengan AdminAlamat.sekarang.
class PengelolaAlamatAdmin extends RouterDelegate<AlamatAdmin>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<AlamatAdmin> {
  PengelolaAlamatAdmin({required this.awal}) {
    AdminAlamat.sekarang.addListener(notifyListeners);
  }

  final Widget awal;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  AlamatAdmin get currentConfiguration => AdminAlamat.sekarang.value;

  @override
  Future<void> setNewRoutePath(AlamatAdmin configuration) async {
    AdminAlamat.sekarang.value = configuration;
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/'),
        builder: (_) => awal,
      ),
    );
  }
}
