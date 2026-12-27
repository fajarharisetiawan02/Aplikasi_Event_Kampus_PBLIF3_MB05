import 'dart:async';

import 'package:flutter/material.dart';
import '../../utils/admin_store.dart';
import '../../utils/admin_alamat.dart';
import '../../utils/app_colors.dart';
import 'admin_widgets.dart';
import '../../utils/app_text.dart';

class AdminPenggunaScreen extends StatefulWidget {
  const AdminPenggunaScreen({super.key});

  @override
  State<AdminPenggunaScreen> createState() => _AdminPenggunaScreenState();
}

class _AdminPenggunaScreenState extends State<AdminPenggunaScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedRole = 'Semua';
  String _cariAktif = ''; // kata pencarian yang sudah diterapkan (tombol Filter atau Enter)
  int _hal = 0;
  int _perHal = 10;
  int? _urut; // nomor kolom yang dipakai untuk mengurutkan
  bool _naik = true;

  bool _memuat = true;
  String? _galat;
  Timer? _segarOtomatis;
  final Set<int> _sedangDiubah = {};

  static const _warnaAvatar = [0xFF2563EB, 0xFF0D9488, 0xFF9333EA, 0xFFEA580C, 0xFFDB2777, 0xFF64748B];

  // Data dari API (lewat daftarPengguna), diubah ke bentuk yang dipakai tabel.
  List<Map<String, dynamic>> get _users => [
        for (final u in daftarPengguna.value)
          {
            'id': u.id,
            'nama': u.nama,
            'email': u.email,
            'nim': u.nim.isEmpty ? '-' : u.nim,
            'hp': (u.peran == 'Admin' || u.noHp.isEmpty) ? '-' : u.noHp,
            'role': u.peran,
            'aktif': u.aktif,
            'warna': _warnaAvatar[u.id % _warnaAvatar.length],
          },
      ];

  @override
  void initState() {
    super.initState();
    _memuat = daftarPengguna.value.isEmpty;
    daftarPengguna.addListener(_dataBerubah);
    final t = AdminAlamat.tabDari(JalurAdmin.pengguna, _namaTab, kunci: 'peran');
    if (t > 0) _selectedRole = _daftarRole[t];
    AdminAlamat.sekarang.addListener(_alamatBerubah);
    _muat();
    _segarOtomatis = Timer.periodic(const Duration(seconds: 20), (_) => _muat(diam: true));
  }

  void _dataBerubah() {
    if (mounted) setState(() {});
  }

  Future<void> _muat({bool diam = false}) async {
    try {
      await muatPengguna();
      if (!mounted) return;
      setState(() {
        _galat = null;
        _memuat = false;
      });
    } catch (e) {
      if (diam || !mounted) return;
      setState(() {
        _galat = '$e';
        _memuat = false;
      });
    }
  }

  // Menonaktifkan perlu konfirmasi karena akunnya langsung keluar dari semua perangkat.
  Future<void> _ubahAktif(Map<String, dynamic> user) async {
    final id = user['id'] as int;
    final nama = user['nama'] as String;
    final aktifSekarang = user['aktif'] == true;

    if (aktifSekarang) {
      final yakin = await tampilDialogAdmin<bool>(
        context,
        builder: (ctx) => AdminDialog(
          ikon: Icons.person_off_outlined,
          warna: AppColors.danger,
          title: const Text('Nonaktifkan akun?'),
          content: Text('$nama langsung keluar dari semua perangkat dan tidak bisa masuk sampai akunnya diaktifkan lagi.'),
          actions: [
            adminTombolBatal(() => Navigator.pop(ctx, false)),
            adminTombolUtama(() => Navigator.pop(ctx, true), 'Nonaktifkan', warna: AppColors.danger),
          ],
        ),
      );
      if (yakin != true) return;
    }

    setState(() => _sedangDiubah.add(id));
    try {
      await ubahAktifPengguna(id, !aktifSekarang);
      if (mounted) adminPesan(context, aktifSekarang ? 'Akun $nama dinonaktifkan' : 'Akun $nama diaktifkan', peringatan: aktifSekarang);
    } catch (e) {
      if (mounted) adminPesan(context, '$e', galat: true);
    } finally {
      if (mounted) setState(() => _sedangDiubah.remove(id));
    }
  }

  // Alamat berubah dari browser (back, forward, tautan): tab mengikuti ?peran=...
  void _alamatBerubah() {
    final t = AdminAlamat.tabDari(JalurAdmin.pengguna, _namaTab, kunci: 'peran');
    if (t >= 0 && t != _daftarRole.indexOf(_selectedRole) && mounted) {
      setState(() {
        _selectedRole = _daftarRole[t];
        _hal = 0;
      });
    }
  }

  @override
  void dispose() {
    AdminAlamat.sekarang.removeListener(_alamatBerubah);
    daftarPengguna.removeListener(_dataBerubah);
    _segarOtomatis?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredUsers {
    final keyword = _cariAktif;

    return _users.where((user) {
      final cocokRole =
          _selectedRole == 'Semua' || user['role'] == _selectedRole;

      final cocokCari =
          user['nama'].toString().toLowerCase().contains(keyword) ||
          user['email'].toString().toLowerCase().contains(keyword) ||
          user['hp'].toString().contains(keyword);

      return cocokRole && cocokCari;
    }).toList();
  }

  void _klikUrut(int i) {
    setState(() {
      if (_urut == i) {
        if (_naik) {
          _naik = false;
        } else {
          _urut = null;
          _naik = true;
        }
      } else {
        _urut = i;
        _naik = true;
      }
      _hal = 0;
    });
  }

  List<Map<String, dynamic>> _urutkan(List<Map<String, dynamic>> d) {
    if (_urut == null) return d;
    int banding(Map<String, dynamic> a, Map<String, dynamic> b) {
      switch (_urut) {
        case 1:
          return a['nama'].toString().toLowerCase().compareTo(b['nama'].toString().toLowerCase());
        case 2:
          return a['hp'].toString().compareTo(b['hp'].toString());
        case 3:
          return a['role'].toString().compareTo(b['role'].toString());
        case 4:
          return (b['aktif'] == true ? 1 : 0).compareTo(a['aktif'] == true ? 1 : 0);
        default:
          return 0;
      }
    }

    final hasil = [...d]..sort(banding);
    return _naik ? hasil : hasil.reversed.toList();
  }

  static const _daftarRole = ['Semua', 'Mahasiswa', 'Penyelenggara', 'Panitia', 'Admin'];
  // Nama tab di alamat (urutan sama dengan _daftarRole): /pengguna/daftar-pengguna?peran=panitia
  static const _namaTab = ['semua', 'mahasiswa', 'penyelenggara', 'panitia', 'admin'];

  int _hitungRole(String role) =>
      role == 'Semua' ? _users.length : _users.where((u) => u['role'] == role).length;

  Widget _badgeRole(String role) {
    switch (role) {
      case 'Admin':
        return AdminBadge(teks: 'Admin', latar: AppColors.divider, warna: adminAksen);
      case 'Penyelenggara':
        return AdminBadge.biru('Penyelenggara');
      case 'Panitia':
        return AdminBadge.kuning('Panitia');
      default:
        return AdminBadge.abu('Mahasiswa');
    }
  }

  AdminBaris _baris(Map<String, dynamic> user, int no) {
    final aktif = user['aktif'] == true;
    final nama = user['nama'] as String;
    final warna = Color(user['warna'] as int);
    final inisial = nama.trim().split(' ').take(2).map((x) => x[0].toUpperCase()).join();

    return AdminBaris(
      sel: [
        Text('$no', style: AppText.small),
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: warna.withValues(alpha: 0.14),
              child: Text(inisial, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: warna)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.itemTitle,
                  ),
                  Text(
                    user['email'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
        Text(user['hp'] as String, style: TextStyle(fontSize: 13, color: AppColors.textDark)),
        _badgeRole(user['role'] as String),
        aktif ? AdminBadge.hijau('Aktif') : AdminBadge.abu('Nonaktif'),
        // Data lengkap sudah ada di tabel, jadi aksinya hanya mengaktifkan atau menonaktifkan akun.
        // Akun admin tidak bisa dinonaktifkan dari sini.
        if (user['role'] == 'Admin')
          Text('-', style: AppText.small)
        else
          AdminTombolAksi(
            label: aktif ? 'Nonaktifkan' : 'Aktifkan',
            jenis: aktif ? AdminAksi.redam : AdminAksi.setujui,
            ikon: Icons.power_settings_new_rounded,
            lebar: 116,
            onTap: _sedangDiubah.contains(user['id']) ? () {} : () => _ubahAktif(user),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) return const Center(child: CircularProgressIndicator());

    final semua = _urutkan(_filteredUsers);
    final jumlahHal = adminJumlahHalaman(semua.length, _perHal);
    final hal = _hal >= jumlahHal ? jumlahHal - 1 : _hal;
    final users = semua.skip(hal * _perHal).take(_perHal).toList();

    return AdminHalamanDuaKolom(
      atas: [
        if (_galat != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(child: Text(_galat!, style: TextStyle(color: AppColors.danger, fontSize: 13))),
                TextButton(onPressed: _muat, child: const Text('Coba lagi')),
              ],
            ),
          ),
      ],
          rail: (horizontal) => AdminDaftarStatus(
            horizontal: horizontal,
            item: [for (final r in _daftarRole) AdminStatusItem(r, _hitungRole(r))],
            terpilih: _daftarRole.indexOf(_selectedRole),
            onPilih: (i) {
              setState(() {
                _selectedRole = _daftarRole[i];
                _hal = 0;
              });
              AdminAlamat.setStatus(JalurAdmin.pengguna, _namaTab, i, kunci: 'peran');
            },
          ),
          isi: AdminTabelBaru(
            atas: AdminBarisCari(
              controller: _searchController,
              hint: 'Cari nama, email, atau no. HP',
              onChanged: () => setState(() {}),
              onCari: () => setState(() {
                _cariAktif = _searchController.text.trim().toLowerCase();
                _hal = 0;
              }),
              onReset: () {
                setState(() {
                  _searchController.clear();
                  _cariAktif = '';
                  _selectedRole = 'Semua';
                  _urut = null;
                  _naik = true;
                  _hal = 0;
                });
                AdminAlamat.setStatus(JalurAdmin.pengguna, _namaTab, 0, kunci: 'peran');
              },
              kanan: AdminPilihPerHal(
                nilai: _perHal,
                onUbah: (v) => setState(() {
                  _perHal = v;
                  _hal = 0;
                }),
              ),
            ),
            urutKolom: _urut,
            urutNaik: _naik,
            onUrut: _klikUrut,
            kolom: const [
              AdminKol('No', 1, tengah: true),
              AdminKol('Pengguna', 6, urut: true),
              AdminKol('No. HP', 3, urut: true),
              AdminKol('Peran', 3, tengah: true, urut: true),
              AdminKol('Status', 3, tengah: true, urut: true),
              AdminKol('Aksi', 5, tengah: true),
            ],
            baris: [for (var i = 0; i < users.length; i++) _baris(users[i], hal * _perHal + i + 1)],
            kosong: 'Pengguna tidak ditemukan',
            info: AdminInfoJumlah(
              mulai: semua.isEmpty ? 0 : hal * _perHal + 1,
              sampai: hal * _perHal + users.length,
              total: semua.length,
              label: 'pengguna',
            ),
            paging: AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i)),
          ),
    );
  }
}
