import 'package:flutter/widgets.dart' show RouteInformation;
import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasi_event_kampus_pblfi3_mb05/utils/admin_alamat.dart';

void main() {
  tearDown(() {
    AdminAlamat.sekarang.value = const AlamatAdmin(JalurAdmin.masuk);
    AdminAlamat.tujuan = null;
    AdminAlamat.ingatan.clear();
  });

  test('alamat dibaca dari uri dengan parameter', () {
    final a = AlamatAdmin.dariUri(Uri.parse('/keuangan/refund?status=menunggu'));
    expect(a.jalur, '/keuangan/refund');
    expect(a.parameter, {'status': 'menunggu'});
  });

  test('garis miring di akhir alamat diabaikan dan alamat kosong menjadi /', () {
    expect(AlamatAdmin.dariUri(Uri.parse('/keuangan/refund/')).jalur, '/keuangan/refund');
    expect(AlamatAdmin.dariUri(Uri.parse('')).jalur, '/');
  });

  test('alamat ditulis kembali tanpa tanda ? bila tidak ada parameter', () {
    expect(const AlamatAdmin('/beranda').uri.toString(), '/beranda');
    expect(const AlamatAdmin(JalurAdmin.refund, {'status': 'menunggu'}).uri.toString(),
        '/keuangan/refund?status=menunggu');
  });

  test('dua alamat dengan jalur dan parameter sama dianggap sama', () {
    expect(const AlamatAdmin(JalurAdmin.refund, {'status': 'ditolak'}),
        const AlamatAdmin(JalurAdmin.refund, {'status': 'ditolak'}));
    expect(const AlamatAdmin(JalurAdmin.refund) == const AlamatAdmin(JalurAdmin.penarikan), isFalse);
  });

  test('tiap menu admin punya satu alamat unik', () {
    expect(JalurAdmin.halaman.length, 9);
    expect(JalurAdmin.halaman.toSet().length, JalurAdmin.halaman.length);
    for (var i = 0; i < JalurAdmin.halaman.length; i++) {
      expect(JalurAdmin.indeksDari(JalurAdmin.halaman[i]), i);
    }
    expect(JalurAdmin.indeksDari('/tidak-ada'), isNull);
    expect(JalurAdmin.indeksDari(JalurAdmin.masuk), isNull);
  });

  test('tab dibaca dari ?status= hanya di halaman yang sesuai', () {
    const nama = ['semua', 'menunggu', 'selesai', 'ditolak'];

    AdminAlamat.pergi(const AlamatAdmin(JalurAdmin.refund, {'status': 'selesai'}));
    expect(AdminAlamat.tabDari(JalurAdmin.refund, nama), 2);
    expect(AdminAlamat.tabDari(JalurAdmin.penarikan, nama), -1);

    AdminAlamat.pergi(const AlamatAdmin(JalurAdmin.refund));
    expect(AdminAlamat.tabDari(JalurAdmin.refund, nama), 0);

    AdminAlamat.pergi(const AlamatAdmin(JalurAdmin.refund, {'status': 'ngawur'}));
    expect(AdminAlamat.tabDari(JalurAdmin.refund, nama), 0);
  });

  test('memilih tab menulis alamat dan diingat saat pindah menu', () {
    const nama = ['semua', 'menunggu', 'selesai', 'ditolak'];

    AdminAlamat.setStatus(JalurAdmin.refund, nama, 1);
    expect(AdminAlamat.sekarang.value.toString(), '/keuangan/refund?status=menunggu');

    AdminAlamat.pergi(AdminAlamat.untukHalaman(0));
    expect(AdminAlamat.sekarang.value.toString(), '/beranda');

    final refund = AdminAlamat.untukHalaman(JalurAdmin.indeksDari(JalurAdmin.refund)!);
    expect(refund.toString(), '/keuangan/refund?status=menunggu');

    AdminAlamat.setStatus(JalurAdmin.refund, nama, 0);
    expect(AdminAlamat.sekarang.value.toString(), '/keuangan/refund');
  });

  test('parser mengubah alamat browser menjadi AlamatAdmin dan sebaliknya', () async {
    final pengurai = PenguraiAlamatAdmin();
    final a = await pengurai.parseRouteInformation(
      RouteInformation(uri: Uri.parse('/event/daftar-event')),
    );
    expect(a.jalur, '/event/daftar-event');
    expect(pengurai.restoreRouteInformation(a)!.uri.toString(), '/event/daftar-event');
  });

  test('halaman pengguna memakai parameter peran', () {
    const nama = ['semua', 'mahasiswa', 'penyelenggara', 'panitia', 'admin'];

    AdminAlamat.setStatus(JalurAdmin.pengguna, nama, 3, kunci: 'peran');
    expect(AdminAlamat.sekarang.value.toString(), '/pengguna/daftar-pengguna?peran=panitia');
    expect(AdminAlamat.tabDari(JalurAdmin.pengguna, nama, kunci: 'peran'), 3);
    expect(AdminAlamat.tabDari(JalurAdmin.pengguna, nama), 0);
  });

  test('alamat halaman bernama sesuai urutan menu', () {
    expect(JalurAdmin.halaman[1], JalurAdmin.pengajuan);
    expect(JalurAdmin.halaman[2], JalurAdmin.event);
    expect(JalurAdmin.halaman[3], JalurAdmin.kategori);
    expect(JalurAdmin.halaman[4], JalurAdmin.pengguna);
    expect(JalurAdmin.halaman[6], JalurAdmin.penarikan);
    expect(JalurAdmin.halaman[7], JalurAdmin.refund);
  });
}
