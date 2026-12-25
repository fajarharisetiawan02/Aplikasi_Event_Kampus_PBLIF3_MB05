import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../utils/tema_controller.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_text.dart';

Color get adminGaris => AppColors.divider;
Color get adminAbu => AppColors.textMuted;

// Warna penanda yang aktif (tombol halaman, chip terpilih, tombol Simpan): sama dengan aplikasi mobile.
Color get adminAksen => AppColors.primaryBlue;

// Garis tepi kotak bahaya: merah muda di mode terang, merah tua di mode gelap.
Color get adminGarisMerah =>
    AppPalette.aktif == AppPalette.gelap ? const Color(0xFF7F1D1D) : const Color(0xFFFCA5A5);

BoxDecoration adminKartuDekor() {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: adminGaris),
  );
}

// Event dianggap selesai mulai hari setelah tanggalnya. Menerima teks yyyy-MM-dd atau DateTime.
bool adminEventSudahLewat(Object? tanggal) {
  final t = tanggal is DateTime ? tanggal : DateTime.tryParse('$tanggal');
  if (t == null) return false;
  final n = DateTime.now();
  return t.isBefore(DateTime(n.year, n.month, n.day));
}

// Lebar konten di bawah ini dianggap sempit: tabel berubah menjadi kartu.
const double adminBatasSempit = 640;

class AdminHeader extends StatelessWidget {
  final String judul;
  final String sub;

  const AdminHeader({super.key, required this.judul, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: AppText.pageTitle,
        ),
        const SizedBox(height: 2),
        Text(sub, style: AppText.small),
      ],
    );
  }
}

class AdminAvatar extends StatelessWidget {
  final String nama;
  final double radius;

  const AdminAvatar({super.key, required this.nama, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    final inisial = nama.trim().isEmpty
        ? '?'
        : nama.trim().split(' ').take(2).map((x) => x[0].toUpperCase()).join();

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.infoSoft,
      child: Text(
        inisial,
        style: TextStyle(fontSize: radius * 0.75, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
      ),
    );
  }
}

class AdminBadge extends StatelessWidget {
  final String teks;
  final Color latar;
  final Color warna;

  const AdminBadge({super.key, required this.teks, required this.latar, required this.warna});

  AdminBadge.kuning(this.teks, {super.key})
      : latar = AppColors.warningSoft,
        warna = AppColors.warningDark;

  AdminBadge.hijau(this.teks, {super.key})
      : latar = AppColors.successSoft,
        warna = AppColors.successDark;

  AdminBadge.merah(this.teks, {super.key})
      : latar = AppColors.dangerSoft,
        warna = AppColors.dangerDark;

  AdminBadge.biru(this.teks, {super.key})
      : latar = AppColors.infoSoft,
        warna = AppPalette.aktif == AppPalette.gelap ? AppColors.lightBlue : const Color(0xFF0C447C);

  AdminBadge.abu(this.teks, {super.key})
      : latar = AppColors.surfaceMuted,
        warna = AppColors.textBody;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(99)),
      child: Text(
        teks,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna),
      ),
    );
  }
}

class AdminStatCard extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final String label;
  final String nilai;
  final String? ket;

  const AdminStatCard({
    super.key,
    required this.ikon,
    required this.warna,
    required this.label,
    required this.nilai,
    this.ket,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: adminKartuDekor(),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(ikon, size: 20, color: warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nilai,
                  style: AppText.heading,
                ),
                Text(label, style: AppText.caption),
                if (ket != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(ket!, style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Kartu angka di HP, susunannya sama dengan Beranda.
class AdminKartuAngkaHp extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final String label;
  final String nilai;
  final String? keterangan;

  const AdminKartuAngkaHp({
    super.key,
    required this.ikon,
    required this.warna,
    required this.label,
    required this.nilai,
    this.keterangan,
  });

  @override
  Widget build(BuildContext context) {
    return AdminPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 3, color: warna),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: warna.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(ikon, size: 17, color: warna),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    nilai,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
                  ),
                ),
                if (keterangan != null) ...[
                  const SizedBox(height: 2),
                  Text(keterangan!, style: AppText.tiny),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdminSearch extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  const AdminSearch({super.key, required this.controller, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder garis(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: c),
        );

    return Container(
      decoration: adminKartuDekor().copyWith(borderRadius: BorderRadius.circular(24)),
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13, color: AppColors.textHint),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textHint),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: garis(Colors.transparent),
          enabledBorder: garis(Colors.transparent),
          focusedBorder: garis(AppColors.primaryBlue),
        ),
      ),
    );
  }
}

class AdminChips extends StatelessWidget {
  final List<String> label;
  final int terpilih;
  final ValueChanged<int> onPilih;

  const AdminChips({super.key, required this.label, required this.terpilih, required this.onPilih});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < label.length; i++)
          GestureDetector(
            onTap: () => onPilih(i),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: i == terpilih ? AppColors.primaryBlue : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: i == terpilih ? AppColors.primaryBlue : AppColors.infoSoft),
                ),
                child: Text(
                  label[i],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: i == terpilih ? Colors.white : AppColors.textDark,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AdminKolom {
  final String label;
  final int flex;
  final bool kanan;

  const AdminKolom(this.label, this.flex, {this.kanan = false});
}

// Di layar sempit jadi daftar kartu.
class AdminTable extends StatelessWidget {
  final List<AdminKolom> kolom;
  final List<List<Widget>> baris;
  final List<Widget> kartu;
  final String kosong;

  const AdminTable({
    super.key,
    required this.kolom,
    required this.baris,
    required this.kartu,
    this.kosong = 'Tidak ada data.',
  });

  @override
  Widget build(BuildContext context) {
    if (baris.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 44),
        decoration: adminKartuDekor(),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 44, color: AppColors.iconSoft),
            const SizedBox(height: 8),
            Text(kosong, style: AppText.small),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < adminBatasSempit) {
          return Column(children: kartu);
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Row(
                children: [
                  for (final k in kolom)
                    Expanded(
                      flex: k.flex,
                      child: Text(
                        k.label,
                        textAlign: k.kanan ? TextAlign.right : TextAlign.left,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: adminAbu),
                      ),
                    ),
                ],
              ),
            ),
            for (final r in baris)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: adminKartuDekor(),
                child: Row(
                  children: [
                    for (var i = 0; i < kolom.length; i++)
                      Expanded(
                        flex: kolom[i].flex,
                        child: Align(
                          alignment: kolom[i].kanan ? Alignment.centerRight : Alignment.centerLeft,
                          child: r[i],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class AdminKartu extends StatelessWidget {
  final List<Widget> children;

  const AdminKartu({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: adminKartuDekor(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class AdminTombol extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool utama;
  final bool bahaya;

  const AdminTombol({
    super.key,
    required this.label,
    required this.onTap,
    this.utama = false,
    this.bahaya = false,
  });

  @override
  Widget build(BuildContext context) {
    final bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const gaya = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

    return SizedBox(
      height: 34,
      child: utama
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: bentuk,
              ),
              child: Text(label, style: gaya),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: bahaya ? AppColors.danger : AppColors.textDark,
                backgroundColor: bahaya ? AppColors.dangerSoft : null,
                side: BorderSide(color: bahaya ? adminGarisMerah : AppColors.border),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: bentuk,
              ),
              child: Text(label, style: gaya),
            ),
    );
  }
}

// Halaman yang belum dikerjakan: menunjukkan file mana yang perlu dibuat.
class AdminSegeraHadir extends StatelessWidget {
  final String judul;
  final String sub;
  final IconData ikon;
  final String berkas;

  const AdminSegeraHadir({
    super.key,
    required this.judul,
    required this.sub,
    required this.ikon,
    required this.berkas,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 32),
      children: [
        AdminHeader(judul: judul, sub: sub),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
          decoration: adminKartuDekor(),
          child: Column(
            children: [
              Icon(ikon, size: 56, color: AppColors.iconSoft),
              const SizedBox(height: 14),
              AdminBadge.kuning('Belum dikerjakan'),
              const SizedBox(height: 12),
              Text(
                'Halaman $judul segera hadir',
                style: AppText.cardTitle,
              ),
              const SizedBox(height: 6),
              Text(
                'Dikerjakan di $berkas',
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Komponen tabel dan daftar status.

const Color adminNavy = Color(0xFF0F3865);
Color get adminLatar => AppColors.surfaceMuted;
const Color adminHijau = Color(0xFF15803D);
Color get adminMerah => AppColors.dangerDark;

// Kartu putih berbingkai tipis.
class AdminPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const AdminPanel({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: adminGaris),
      ),
      child: child,
    );
  }
}

class AdminStatusItem {
  final String label;
  final int jumlah;
  final bool sorot;

  const AdminStatusItem(this.label, this.jumlah, {this.sorot = false});
}

// Daftar status di kiri tabel. Di layar sempit tampil sebagai deretan chip.
class AdminDaftarStatus extends StatelessWidget {
  final List<AdminStatusItem> item;
  final int terpilih;
  final ValueChanged<int> onPilih;
  final bool horizontal;

  const AdminDaftarStatus({
    super.key,
    required this.item,
    required this.terpilih,
    required this.onPilih,
    this.horizontal = false,
  });

  Widget _angka(AdminStatusItem it) {
    if (it.sorot && it.jumlah > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(color: AppColors.accentOrange, borderRadius: BorderRadius.circular(99)),
        child: Text(
          '${it.jumlah}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      );
    }
    return Text(
      '${it.jumlah}',
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (horizontal) {
      final chip = <Widget>[
          for (var i = 0; i < item.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onPilih(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: i == terpilih ? adminAksen : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: i == terpilih ? adminAksen : adminGaris),
                ),
                child: Text(
                  '${item[i].label} (${item[i].jumlah})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: i == terpilih ? Colors.white : AppColors.textDark,
                  ),
                ),
              ),
            ),
      ];

      // Di HP chip dibuat satu baris yang bisa digeser, supaya tidak pecah jadi beberapa baris tak rata.
      return LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 560) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < chip.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    chip[i],
                  ],
                ],
              ),
            );
          }
          return Wrap(spacing: 8, runSpacing: 8, children: chip);
        },
      );
    }

    return AdminPanel(
      padding: const EdgeInsets.all(10),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < item.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onPilih(i),
                  child: Container(
                    decoration: BoxDecoration(
                      color: i == terpilih ? AppColors.primaryBlue : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      margin: EdgeInsets.only(left: i == terpilih ? 3 : 0),
                      decoration: BoxDecoration(
                        color: i == terpilih ? AppColors.infoSoft : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                          child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: item[i].sorot
                                ? AppColors.accentOrange
                                : (i == terpilih ? AppColors.primaryBlue : AppColors.iconSoft),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item[i].label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: i == terpilih ? FontWeight.bold : FontWeight.w500,
                              color: i == terpilih ? AppColors.primaryBlue : AppColors.textDark,
                            ),
                          ),
                        ),
                        _angka(item[i]),
                      ],
                    ),
                  ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Daftar status di kiri dan isi di kanan; di layar sempit daftar status ada di atas.
class AdminDuaKolom extends StatelessWidget {
  final Widget Function(bool horizontal) rail;
  final Widget isi;

  const AdminDuaKolom({super.key, required this.rail, required this.isi});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 1000) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 236, child: rail(false)),
              const SizedBox(width: 16),
              Expanded(child: isi),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [rail(true), const SizedBox(height: 12), isi],
        );
      },
    );
  }
}

// Di layar lebar hanya baris tabel yang scroll.
class AdminHalamanDuaKolom extends StatelessWidget {
  final List<Widget> atas;
  final Widget Function(bool horizontal) rail;
  final Widget isi;

  const AdminHalamanDuaKolom({super.key, this.atas = const [], required this.rail, required this.isi});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth - 48 >= 1000) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 236, child: SingleChildScrollView(child: rail(false))),
                const SizedBox(width: 16),
                // Hanya baris tabel yang scroll.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [...atas, Flexible(child: isi)],
                  ),
                ),
              ],
            ),
          );
        }
        return AdminHalaman(
          children: [...atas, rail(true), const SizedBox(height: 12), isi],
        );
      },
    );
  }
}

// Pencarian dan filter di atas tabel.
class AdminBarisCari extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged; // dipanggil setiap huruf diketik (hanya menyegarkan tampilan)
  final VoidCallback onCari; // tombol Filter atau Enter: terapkan kata pencarian
  final VoidCallback onReset; // tombol Reset: hapus semua penyaringan
  final List<Widget> filter;
  final Widget? kanan;

  const AdminBarisCari({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onCari,
    required this.onReset,
    this.filter = const [],
    this.kanan,
  });

  Widget _tombolFilter() {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onCari,
        icon: const Icon(Icons.filter_alt_rounded, size: 16),
        label: const Text('Filter', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _tombolReset() {
    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: onReset,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textDark,
          side: BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Text('Reset', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Lebar bisa nol saat pindah halaman.
      if (c.maxWidth.isFinite && c.maxWidth < 120) return const SizedBox.shrink();

      // Kolom cari maksimal 300.
      final lebarCari = c.maxWidth.isFinite ? (c.maxWidth - 40).clamp(160.0, 300.0).toDouble() : 300.0;
      final hp = c.maxWidth.isFinite && c.maxWidth < 560;
      return _isi(hp ? c.maxWidth - 40 : lebarCari, hp: hp);
    });
  }

  Widget _isi(double lebarCari, {bool hp = false}) {
    // Gaya isian sama dengan form di aplikasi mobile (appInput).
    final cari = SizedBox(
      width: lebarCari,
      height: 40,
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        onSubmitted: (_) => onCari(),
        decoration: appInput(
          hint: hint,
          icon: Icons.search_rounded,
          padat: true,
          suffix: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: Icon(Icons.close_rounded, size: 16, color: AppColors.textHint),
                  onPressed: () {
                    controller.clear();
                    onCari();
                  },
                ),
        ),
      ),
    );

    // Susunan di HP.
    if (hp) {
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: adminGaris))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cari,
            if (filter.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 10, children: filter),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _tombolFilter()),
                const SizedBox(width: 10),
                Expanded(child: _tombolReset()),
              ],
            ),
            if (kanan != null) ...[
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerRight, child: kanan!),
            ],
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: adminGaris))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [cari, ...filter, _tombolFilter(), _tombolReset()],
            ),
          ),
          if (kanan != null) ...[const SizedBox(width: 12), kanan!],
        ],
      ),
    );
  }
}

class AdminKol {
  final String label;
  final int flex;
  final bool kanan;
  final bool tengah;
  final bool urut; // true: judul kolom bisa diklik untuk mengurutkan

  const AdminKol(this.label, this.flex, {this.kanan = false, this.tengah = false, this.urut = false});
}

class AdminBaris {
  final List<Widget> sel;
  final bool sorot; // baris yang menunggu ditinjau: garis dan latar oranye
  final VoidCallback? onTap;

  const AdminBaris({required this.sel, this.sorot = false, this.onTap});
}

class AdminInfoJumlah extends StatelessWidget {
  final int mulai;
  final int sampai;
  final int total;
  final String label;

  const AdminInfoJumlah({
    super.key,
    required this.mulai,
    required this.sampai,
    required this.total,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final dasar = AppText.small;
    final tebal = TextStyle(fontWeight: FontWeight.w700, color: AppColors.textDark);

    if (total == 0) return Text('Tidak ada data $label', style: dasar);

    return Text.rich(
      TextSpan(
        style: dasar,
        children: [
          const TextSpan(text: 'Menampilkan '),
          TextSpan(text: '$mulai', style: tebal),
          const TextSpan(text: ' - '),
          TextSpan(text: '$sampai', style: tebal),
          const TextSpan(text: ' dari '),
          TextSpan(
            text: '$total',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryBlue),
          ),
          TextSpan(text: ' data $label'),
        ],
      ),
    );
  }
}

// Jumlah halaman untuk total data dan banyak data per halaman (minimal 1).
int adminJumlahHalaman(int total, int perHalaman) =>
    total <= 0 ? 1 : (total + perHalaman - 1) ~/ perHalaman;

// Tombol halaman: Sebelumnya, nomor halaman, Berikutnya. Halaman dihitung dari 0.
class AdminPaging extends StatelessWidget {
  final int halaman;
  final int jumlah;
  final ValueChanged<int> onPilih;

  const AdminPaging({super.key, required this.halaman, required this.jumlah, required this.onPilih});

  Widget _kotak(String teks, {bool aktif = false, VoidCallback? onTap}) {
    final mati = onTap == null && !aktif;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 28),
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: aktif ? adminAksen : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: aktif ? adminAksen : adminGaris),
        ),
        child: Text(
          teks,
          style: TextStyle(
            fontSize: 12,
            fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
            color: aktif ? Colors.white : (mati ? AppColors.textHint : AppColors.textDark),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var awal = halaman - 2;
    if (awal < 0) awal = 0;
    var akhir = awal + 4;
    if (akhir > jumlah - 1) {
      akhir = jumlah - 1;
      awal = akhir - 4 < 0 ? 0 : akhir - 4;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _kotak('Sebelumnya', onTap: halaman > 0 ? () => onPilih(halaman - 1) : null),
        for (var i = awal; i <= akhir; i++) ...[
          const SizedBox(width: 4),
          _kotak('${i + 1}', aktif: i == halaman, onTap: i == halaman ? null : () => onPilih(i)),
        ],
        const SizedBox(width: 4),
        _kotak('Berikutnya', onTap: halaman < jumlah - 1 ? () => onPilih(halaman + 1) : null),
      ],
    );
  }
}

const _bulanPendek = ['jan', 'feb', 'mar', 'apr', 'mei', 'jun', 'jul', 'agu', 'sep', 'okt', 'nov', 'des'];
const _bulanNama = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

// "20 Okt 2026" atau "20 Oktober 2026" menjadi DateTime (untuk mengurutkan).
DateTime adminParseTanggal(String s) {
  final p = s.trim().split(RegExp(r'\s+'));
  if (p.length < 3) return DateTime(1970);
  final hari = int.tryParse(p[0]) ?? 1;
  final bln = p[1].length < 3 ? -1 : _bulanPendek.indexOf(p[1].toLowerCase().substring(0, 3));
  final tahun = int.tryParse(p[2]) ?? 1970;
  return DateTime(tahun, bln < 0 ? 1 : bln + 1, hari);
}

// Format tanggal pendek yang sama di semua halaman: "20 Okt 2026".
String adminTanggalPendek(DateTime d) => '${d.day} ${_bulanNama[d.month - 1]} ${d.year}';

// Toast kanan atas, hilang setelah 4 detik.
OverlayEntry? _toastAktif;

void adminPesan(BuildContext context, String teks, {bool galat = false, bool peringatan = false, String? judul}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  if (_toastAktif?.mounted ?? false) _toastAktif!.remove();

  late final OverlayEntry entri;
  entri = OverlayEntry(
    builder: (_) => _AdminToast(
      judul: judul ?? (galat ? 'Gagal' : (peringatan ? 'Perhatian' : 'Berhasil')),
      teks: teks,
      warna: galat ? AppColors.danger : (peringatan ? AppColors.warningDark : AppColors.success),
      ikon: galat
          ? Icons.close_rounded
          : (peringatan ? Icons.priority_high_rounded : Icons.check_rounded),
      onSelesai: () {
        if (entri.mounted) entri.remove();
        if (identical(_toastAktif, entri)) _toastAktif = null;
      },
    ),
  );
  _toastAktif = entri;
  overlay.insert(entri);
}

class _AdminToast extends StatefulWidget {
  final String judul;
  final String teks;
  final Color warna;
  final IconData ikon;
  final VoidCallback onSelesai;

  const _AdminToast({
    required this.judul,
    required this.teks,
    required this.warna,
    required this.ikon,
    required this.onSelesai,
  });

  @override
  State<_AdminToast> createState() => _AdminToastState();
}

class _AdminToastState extends State<_AdminToast> with TickerProviderStateMixin {
  static const _lama = Duration(seconds: 4);

  late final AnimationController _masuk = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final AnimationController _waktu = AnimationController(vsync: this, duration: _lama);
  bool _menutup = false;

  @override
  void initState() {
    super.initState();
    _masuk.forward();
    _waktu.forward().whenComplete(_tutup);
  }

  Future<void> _tutup() async {
    if (_menutup || !mounted) return;
    _menutup = true;
    _waktu.stop();
    await _masuk.reverse();
    widget.onSelesai();
  }

  @override
  void dispose() {
    _masuk.dispose();
    _waktu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layar = MediaQuery.sizeOf(context);
    final atas = MediaQuery.paddingOf(context).top + 16;
    final lebar = layar.width < 480 ? layar.width - 32 : 380.0;
    final lengkung = CurvedAnimation(parent: _masuk, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);

    return Positioned(
      top: atas,
      right: 16,
      width: lebar,
      child: FadeTransition(
        opacity: lengkung,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.18, 0), end: Offset.zero).animate(lengkung),
          child: MouseRegion(
            onEnter: (_) => _waktu.stop(),
            onExit: (_) {
              if (!_menutup) _waktu.forward().whenComplete(_tutup);
            },
            child: Material(
              color: AppColors.surface,
              elevation: 10,
              shadowColor: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.divider),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: widget.warna.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(widget.ikon, size: 20, color: widget.warna),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.judul,
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textDark),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.teks,
                                    style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _tutup,
                            tooltip: 'Tutup',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _waktu,
                      builder: (context, _) => LinearProgressIndicator(
                        value: 1 - _waktu.value,
                        minHeight: 3,
                        color: widget.warna,
                        backgroundColor: AppColors.divider,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Popup untuk aksi yang final, mis. dana dicairkan.
Future<void> adminPopupBerhasil(BuildContext context, {required String judul, required String pesan}) {
  return tampilDialogAdmin<void>(
    context,
    builder: (ctx) => Center(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        elevation: 12,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.elasticOut,
                  builder: (context, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.success.withValues(alpha: 0.12),
                      border: Border.all(color: AppColors.success.withValues(alpha: 0.35), width: 2),
                    ),
                    child: Icon(Icons.check_rounded, size: 42, color: AppColors.success),
                  ),
                ),
                const SizedBox(height: 18),
                Text(judul, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark)),
                const SizedBox(height: 8),
                Text(
                  pesan,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.textMuted),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    autofocus: true,
                    style: FilledButton.styleFrom(
                      backgroundColor: adminAksen,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Oke', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// Dialog konfirmasi admin.
class AdminDialog extends StatelessWidget {
  final IconData ikon;
  final Color? warna;
  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final double lebar;

  const AdminDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.ikon = Icons.help_outline_rounded,
    this.warna,
    this.lebar = 460,
  });

  @override
  Widget build(BuildContext context) {
    final w = warna ?? adminAksen;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          elevation: 12,
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: lebar),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: w.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(12)),
                        child: Icon(ikon, size: 22, color: w),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: DefaultTextStyle.merge(
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
                          child: title,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DefaultTextStyle.merge(
                    style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.textMuted),
                    child: content,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        actions[i],
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget adminTombolBatal(VoidCallback? onPressed, {String label = 'Batal'}) {
  return OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.textDark,
      side: BorderSide(color: AppColors.divider),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

Widget adminTombolUtama(VoidCallback? onPressed, String label, {Color? warna}) {
  return FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: warna ?? adminAksen,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

// Kotak pilihan putih berbingkai dengan lebar tetap; daftarnya terbuka tepat di bawah
// kotak dan selebar kotak itu.
Widget _kotakPilihan({
  required String teks,
  required double tinggi,
  required double lebar,
  required TextStyle? gaya,
}) {
  return Container(
    height: tinggi,
    width: lebar,
    padding: const EdgeInsets.only(left: 12, right: 6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Expanded(child: Text(teks, style: gaya, maxLines: 1, overflow: TextOverflow.ellipsis)),
        Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: adminAbu),
      ],
    ),
  );
}

PopupMenuButton<T> _menuPilihan<T>({
  required T nilai,
  required List<T> opsi,
  required String Function(T) teks,
  required ValueChanged<T> onUbah,
  required TextStyle? gaya,
  required double lebar,
  required Widget kotak,
}) {
  return PopupMenuButton<T>(
    tooltip: '',
    position: PopupMenuPosition.under,
    offset: const Offset(0, 4),
    color: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 6,
    padding: EdgeInsets.zero,
    menuPadding: const EdgeInsets.symmetric(vertical: 4),
    constraints: BoxConstraints(minWidth: lebar, maxWidth: lebar),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: adminGaris),
    ),
    onSelected: onUbah,
    itemBuilder: (_) => [
      for (final o in opsi)
        PopupMenuItem<T>(
          value: o,
          height: 32,
          padding: EdgeInsets.zero,
          child: Container(
            width: double.infinity,
            height: 32,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            color: o == nilai ? AppColors.infoSoft : null,
            child: Text(
              teks(o),
              style: o == nilai
                  ? gaya?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primaryBlue)
                  : gaya,
            ),
          ),
        ),
    ],
    child: kotak,
  );
}

// Pilihan dropdown berbingkai, selaras dengan kotak pencarian (mis. filter kategori).
class AdminPilihan extends StatelessWidget {
  final String nilai;
  final List<String> opsi;
  final ValueChanged<String> onUbah;

  const AdminPilihan({super.key, required this.nilai, required this.opsi, required this.onUbah});

  @override
  Widget build(BuildContext context) {
    final gaya = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, color: AppColors.textDark);
    final terpilih = opsi.contains(nilai) ? nilai : opsi.first;

    return _menuPilihan<String>(
      nilai: terpilih,
      opsi: opsi,
      teks: (o) => o,
      onUbah: onUbah,
      gaya: gaya,
      lebar: 170,
      kotak: _kotakPilihan(teks: terpilih, tinggi: 40, lebar: 170, gaya: gaya),
    );
  }
}

// "Tampilkan [10] data": memilih banyak baris per halaman.
class AdminPilihPerHal extends StatelessWidget {
  final int nilai;
  final ValueChanged<int> onUbah;

  const AdminPilihPerHal({super.key, required this.nilai, required this.onUbah});

  static const opsi = [5, 10, 25, 50];

  @override
  Widget build(BuildContext context) {
    final gaya = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, color: AppColors.textDark);
    final teks = AppText.small;
    final terpilih = opsi.contains(nilai) ? nilai : 10;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Tampilkan', style: teks),
        const SizedBox(width: 8),
        _menuPilihan<int>(
          nilai: terpilih,
          opsi: opsi,
          teks: (o) => '$o',
          onUbah: onUbah,
          gaya: gaya,
          lebar: 68,
          kotak: _kotakPilihan(teks: '$terpilih', tinggi: 32, lebar: 68, gaya: gaya),
        ),
        const SizedBox(width: 8),
        Text('data', style: teks),
      ],
    );
  }
}

// Sel dalam satu baris tabel mengikuti perataan kolomnya.
Widget _selTabel(AdminKol k, Widget w) {
  return Expanded(
    flex: k.flex,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Align(
        alignment: k.kanan ? Alignment.centerRight : (k.tengah ? Alignment.center : Alignment.centerLeft),
        child: w,
      ),
    ),
  );
}

// Satu baris data. Warnanya berubah saat kursor lewat.
class _BarisTabel extends StatefulWidget {
  final AdminBaris baris;
  final List<AdminKol> kolom;

  const _BarisTabel({required this.baris, required this.kolom});

  @override
  State<_BarisTabel> createState() => _BarisTabelState();
}

class _BarisTabelState extends State<_BarisTabel> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.baris;
    // Sorot baris saat kursor lewat.
    final gelap = AppPalette.aktif == AppPalette.gelap;
    final warna = b.sorot
        ? AppColors.warningSoft
        : (_hover
            ? Color.alphaBlend(AppColors.primaryBlue.withValues(alpha: gelap ? 0.12 : 0.06), AppColors.surface)
            : AppColors.surface);
    final garis = b.sorot ? AppColors.accentOrange : (_hover ? AppColors.primaryBlue : Colors.transparent);

    // Key ikut tema supaya warna langsung berganti.
    final isi = AnimatedContainer(
      key: ValueKey(gelap),
      duration: const Duration(milliseconds: 120),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: warna,
        border: Border(
          left: BorderSide(color: garis, width: 3),
          bottom: BorderSide(color: AppColors.surfaceMuted),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < widget.kolom.length; i++) _selTabel(widget.kolom[i], b.sel[i]),
        ],
      ),
    );

    return MouseRegion(
      cursor: b.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: b.onTap == null
          ? isi
          : GestureDetector(behavior: HitTestBehavior.opaque, onTap: b.onTap, child: isi),
    );
  }
}

// Kartu baris untuk layar HP.
class _KartuBaris extends StatelessWidget {
  final AdminBaris baris;
  final List<AdminKol> kolom;

  const _KartuBaris({required this.baris, required this.kolom});

  static bool _hanyaStrip(Widget w) => w is Text && w.data == '-';

  @override
  Widget build(BuildContext context) {
    final b = baris;
    int? iJudul;
    int? iStatus;
    int? iAksi;
    for (var i = 0; i < kolom.length; i++) {
      final l = kolom[i].label;
      if (l == 'No') continue;
      if (l == 'Aksi') {
        iAksi = i;
      } else if (l == 'Status') {
        iStatus = i;
      } else {
        iJudul ??= i;
      }
    }

    final lainnya = [
      for (var i = 0; i < kolom.length; i++)
        if (i != iJudul && i != iStatus && i != iAksi && kolom[i].label != 'No') i,
    ];

    final isi = Container(
      padding: const EdgeInsets.fromLTRB(13, 14, 14, 14),
      decoration: BoxDecoration(
        color: b.sorot ? AppColors.warningSoft : AppColors.surface,
        border: Border(
          left: BorderSide(color: b.sorot ? AppColors.accentOrange : Colors.transparent, width: 3),
          bottom: BorderSide(color: AppColors.surfaceMuted),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (iJudul != null) Expanded(child: Align(alignment: Alignment.centerLeft, child: b.sel[iJudul])),
              if (iStatus != null) ...[
                const SizedBox(width: 10),
                b.sel[iStatus],
              ],
            ],
          ),
          if (lainnya.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: AppColors.surfaceMuted),
          ],
          for (final i in lainnya) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 92,
                  child: Text(kolom[i].label, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ),
                Expanded(child: Align(alignment: Alignment.centerLeft, child: b.sel[i])),
              ],
            ),
          ],
          // Aksi berisi "-" tidak ditampilkan.
          if (iAksi != null && !_hanyaStrip(b.sel[iAksi])) ...[
            const SizedBox(height: 14),
            Align(alignment: Alignment.centerLeft, child: b.sel[iAksi]),
          ],
        ],
      ),
    );

    return b.onTap == null
        ? isi
        : GestureDetector(behavior: HitTestBehavior.opaque, onTap: b.onTap, child: isi);
  }
}

// Tabel dengan pencarian dan info jumlah.
class AdminTabelBaru extends StatelessWidget {
  final Widget? atas;
  final List<AdminKol> kolom;
  final List<AdminBaris> baris;
  final String kosong;
  final Widget info;
  final Widget? paging;
  final int? urutKolom;
  final bool urutNaik;
  final ValueChanged<int>? onUrut;

  const AdminTabelBaru({
    super.key,
    this.atas,
    this.paging,
    required this.kolom,
    required this.baris,
    required this.info,
    this.kosong = 'Tidak ada data.',
    this.urutKolom,
    this.urutNaik = true,
    this.onUrut,
  });

  Widget _judulSel(AdminKol k, int i) {
    final teks = Text(
      k.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
    );
    if (!k.urut || onUrut == null) return teks;

    final aktif = urutKolom == i;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onUrut!(i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: teks),
            const SizedBox(width: 3),
            Icon(
              aktif
                  ? (urutNaik ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                  : Icons.unfold_more_rounded,
              size: 14,
              color: aktif ? AppColors.primaryBlue : AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _judul() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        border: Border(bottom: BorderSide(color: adminGaris)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < kolom.length; i++) _selTabel(kolom[i], _judulSel(kolom[i], i)),
        ],
      ),
    );
  }

  // Di HP urutan dipilih lewat menu.
  Widget _urutHp() {
    final bisa = [for (var i = 0; i < kolom.length; i++) if (kolom[i].urut) i];
    if (onUrut == null || bisa.isEmpty) return const SizedBox.shrink();

    final aktif = urutKolom;
    final label = aktif == null ? 'Urutkan' : kolom[aktif].label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: adminGaris))),
      child: Align(
        alignment: Alignment.centerLeft,
        child: PopupMenuButton<int>(
          tooltip: 'Urutkan data',
          onSelected: onUrut,
          itemBuilder: (_) => [
            for (final i in bisa)
              PopupMenuItem<int>(
                value: i,
                child: Text(
                  urutKolom == i ? '${kolom[i].label} ${urutNaik ? '(naik)' : '(turun)'}' : kolom[i].label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: urutKolom == i ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: adminGaris),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swap_vert_rounded, size: 16, color: AppColors.textDark),
                const SizedBox(width: 6),
                Text(
                  aktif == null ? label : '$label ${urutNaik ? '↑' : '↓'}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Badan tabel: judul kolom + baris. Kalau tinggi tersedia terbatas (halaman dua kolom di layar lebar),
  // judul kolom tetap diam di atas dan hanya baris datanya yang tergulir.
  Widget _badan(bool tetap) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth.isFinite && c.maxWidth < 120) return const SizedBox.shrink();

        final daftar = baris.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 44),
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined, size: 44, color: AppColors.iconSoft),
                    const SizedBox(height: 8),
                    Text(kosong, style: AppText.small),
                  ],
                ),
              )
            : Column(children: [for (final b in baris) _BarisTabel(baris: b, kolom: kolom)]);

        // HP: tiap baris tampil sebagai kartu, tanpa perlu menggeser tabel ke samping.
        if (c.maxWidth < 600 && baris.isEmpty) return daftar;

        if (c.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _urutHp(),
              for (final b in baris) _KartuBaris(baris: b, kolom: kolom),
            ],
          );
        }

        final isi = tetap
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_judul(), Flexible(child: SingleChildScrollView(child: daftar))],
              )
            : Column(children: [_judul(), daftar]);

        if (c.maxWidth >= 760) return isi;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: 760, child: isi),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final tetap = c.hasBoundedHeight;

        return AdminPanel(
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?atas,
                if (tetap) Flexible(child: _badan(true)) else _badan(false),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    color: AppColors.infoSoft,
                    border: Border(top: BorderSide(color: adminGaris)),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 10,
                    spacing: 16,
                    children: [info, ?paging],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum AdminAksi { setujui, tolak, detail, netral, redam }

// Tombol aksi tabel, warnanya sesuai jenis.
class AdminTombolAksi extends StatelessWidget {
  final String label;
  final AdminAksi jenis;
  final VoidCallback onTap;
  final double? lebar;
  final IconData? ikon; // kalau kosong, ikon mengikuti jenis tombol
  final Widget? ikonKustom; // ikon berupa widget (misalnya FaIcon dari Font Awesome), didahulukan dari [ikon]

  const AdminTombolAksi({
    super.key,
    required this.label,
    required this.jenis,
    required this.onTap,
    this.lebar,
    this.ikon,
    this.ikonKustom,
  });

  // Lebar tetap per jenis supaya tombol di semua baris sejajar.
  double get _lebarBawaan => switch (jenis) {
        AdminAksi.setujui => 92,
        AdminAksi.tolak => 80,
        AdminAksi.detail => 84,
        AdminAksi.netral => 92,
        AdminAksi.redam => 92,
      };

  Color get _warna => switch (jenis) {
        AdminAksi.setujui => AppColors.success,
        AdminAksi.tolak => AppColors.danger,
        AdminAksi.detail => AppColors.primaryBlue,
        AdminAksi.netral => const Color(0xFFF59E0B),
        AdminAksi.redam => Colors.white,
      };

  bool get _lembut => jenis == AdminAksi.tolak;
  bool get _redam => jenis == AdminAksi.redam;

  IconData get _ikon =>
      ikon ??
      switch (jenis) {
        AdminAksi.setujui => Icons.check_rounded,
        AdminAksi.tolak => Icons.close_rounded,
        AdminAksi.detail => Icons.visibility_rounded,
        AdminAksi.netral => Icons.edit_rounded,
        AdminAksi.redam => Icons.close_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    const gaya = TextStyle(fontSize: 13, fontWeight: FontWeight.w500);

    if (_redam) {
      // Aksi merusak yang sering berulang di tabel: putih berbingkai abu, merah baru terlihat saat disorot.
      return SizedBox(
        height: 32,
        width: lebar ?? _lebarBawaan,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: ikonKustom ?? Icon(_ikon, size: 16),
          iconAlignment: IconAlignment.start,
          label: Text(label, style: gaya),
          style: ButtonStyle(
            elevation: const WidgetStatePropertyAll(0),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
            foregroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.hovered) ? AppColors.dangerDark : AppColors.textMuted,
            ),
            backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.hovered) ? AppColors.dangerSoft : AppColors.surface,
            ),
            side: WidgetStateProperty.resolveWith(
              (s) => BorderSide(color: s.contains(WidgetState.hovered) ? adminGarisMerah : AppColors.border),
            ),
            shape: WidgetStatePropertyAll(bentuk),
          ),
        ),
      );
    }

    return SizedBox(
      height: 32,
      width: lebar ?? _lebarBawaan,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: ikonKustom ?? Icon(_ikon, size: 16),
        iconAlignment: IconAlignment.start,
        label: Text(label, style: gaya),
        style: ElevatedButton.styleFrom(
          // Aksi merusak pakai merah lembut.
          backgroundColor: _lembut ? AppColors.dangerSoft : _warna,
          foregroundColor: _lembut ? AppColors.dangerDark : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: _lembut
              ? RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: adminGarisMerah),
                )
              : bentuk,
        ),
      ),
    );
  }
}

// Bilah footer: sama dengan footer halaman login admin.
class AdminFooter extends StatelessWidget {
  const AdminFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: adminGaris)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '© 2026 EventIn',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption,
            ),
          ),
          SizedBox(width: 16),
          Text('Panel Admin  ·  Versi 3.0', style: AppText.caption),
        ],
      ),
    );
  }
}

// Kerangka halaman admin yang bisa digulir. Footer ada di admin_shell, tetap di dasar layar.
class AdminHalaman extends StatelessWidget {
  final List<Widget> children;

  const AdminHalaman({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(24),
          sliver: SliverList(delegate: SliverChildListDelegate(children)),
        ),
      ],
    );
  }
}

// Tidak tertutup kalau klik di luar, supaya isian tidak hilang.
Future<T?> tampilDialogAdmin<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Dialog',
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      final lengkung = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6 * lengkung.value, sigmaY: 6 * lengkung.value),
        child: FadeTransition(
          opacity: lengkung,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(lengkung),
            child: child,
          ),
        ),
      );
    },
  );
}

// Kotak info kecil dengan ikon, dipakai di dialog detail.
class AdminInfoTile extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  final Widget? bawah;

  const AdminInfoTile({super.key, required this.ikon, required this.label, required this.nilai, this.bawah});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: AppColors.infoSoft, borderRadius: BorderRadius.circular(12)),
            child: Icon(ikon, size: 18, color: AppColors.primaryBlue),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.caption),
                const SizedBox(height: 2),
                SelectableText(
                  nilai.isEmpty ? '-' : nilai,
                  // Teks panjang tanpa spasi (email) sedikit diperkecil.
                  style: !nilai.contains(' ') && nilai.length > 20 ? AppText.subtitle.copyWith(fontSize: 13) : AppText.subtitle,
                ),
                if (bawah != null) ...[const SizedBox(height: 8), bawah!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Susunan kotak info: dua kolom kalau cukup lebar, satu kolom kalau sempit.
class AdminInfoGrid extends StatelessWidget {
  final List<Widget> anak;

  const AdminInfoGrid({super.key, required this.anak});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final dua = box.maxWidth >= 380;
        final lebar = dua ? (box.maxWidth - 12) / 2 : box.maxWidth;
        // Kotak terakhir yang sendirian di baris dibuat selebar penuh supaya rapi.
        final ganjil = dua && anak.length.isOdd;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < anak.length; i++)
              SizedBox(
                width: ganjil && i == anak.length - 1 ? box.maxWidth : lebar,
                child: anak[i],
              ),
          ],
        );
      },
    );
  }
}

// Kotak alasan penolakan atau pencabutan.
class AdminKotakAlasan extends StatelessWidget {
  final String judul;
  final String isi;

  const AdminKotakAlasan({super.key, required this.judul, required this.isi});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: adminGarisMerah),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppColors.dangerDark),
              const SizedBox(width: 6),
              Text(judul, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.dangerDark)),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(isi, style: TextStyle(fontSize: 13, color: AppColors.dangerDark)),
        ],
      ),
    );
  }
}

// Kerangka dialog detail.
class AdminDialogDetail extends StatelessWidget {
  final String judul;
  final String? subjudul;
  final Widget? lencana;
  final Widget? depan;
  final Widget? banner;
  final List<Widget> isi;
  final List<Widget> aksi; // tombol keputusan di footer, di kiri tombol Tutup
  final double lebar;

  const AdminDialogDetail({
    super.key,
    required this.judul,
    required this.isi,
    this.aksi = const [],
    this.subjudul,
    this.lencana,
    this.depan,
    this.banner,
    this.lebar = 520,
  });

  Widget _tombolX(BuildContext context, {required bool diAtasGambar}) {
    return IconButton(
      tooltip: 'Tutup',
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.close_rounded, size: 20),
      style: IconButton.styleFrom(
        foregroundColor: diAtasGambar ? const Color(0xFF1A1A2E) : AppColors.textDark,
        backgroundColor: diAtasGambar ? Colors.white : null,
        minimumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adaBanner = banner != null;

    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 420 ? 16 : 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: lebar),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (adaBanner)
                Stack(
                  children: [
                    banner!,
                    Positioned(top: 10, right: 10, child: _tombolX(context, diAtasGambar: true)),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (depan != null) ...[depan!, const SizedBox(width: 14)],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(judul, style: AppText.title),
                          if (subjudul != null) ...[
                            const SizedBox(height: 2),
                            // Email tetap satu baris.
                            if (subjudul!.contains('@') && !subjudul!.contains(' '))
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(subjudul!, maxLines: 1, style: AppText.small),
                              )
                            else
                              Text(subjudul!, style: AppText.small),
                          ],
                          if (lencana != null) ...[const SizedBox(height: 8), lencana!],
                        ],
                      ),
                    ),
                    if (!adaBanner) _tombolX(context, diAtasGambar: false),
                  ],
                ),
              ),
              Divider(height: 1, color: adminGaris),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...aksi,
                    AdminTombol(label: 'Tutup', onTap: () => Navigator.pop(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Pilihan tema: terang, gelap, atau ikuti perangkat.
class AdminTombolTema extends StatelessWidget {
  const AdminTombolTema({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaController.mode,
      builder: (context, mode, _) {
        final gelap = Theme.of(context).brightness == Brightness.dark;

        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _segmen(Icons.light_mode_rounded, 'Terang', !gelap, () => TemaController.atur(ThemeMode.light),
                  otomatis: mode == ThemeMode.system),
              const SizedBox(width: 2),
              _segmen(Icons.dark_mode_rounded, 'Gelap', gelap, () => TemaController.atur(ThemeMode.dark),
                  otomatis: mode == ThemeMode.system),
              const SizedBox(width: 2),
              _panel(gelap),
            ],
          ),
        );
      },
    );
  }

  Widget _segmen(IconData ikon, String label, bool aktif, VoidCallback onTap, {bool otomatis = false}) {
    return Tooltip(
      message: label,
      child: Material(
        animationDuration: Duration.zero,
        // Segmen aktif lebih terang daripada kapsulnya, di mode terang maupun gelap.
        color: aktif
            ? (AppPalette.aktif == AppPalette.gelap ? AppColors.border : AppColors.surface)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        elevation: aktif ? 1 : 0,
        shadowColor: AppColors.shadow,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 32,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(ikon, size: 18, color: aktif ? AppColors.primaryBlue : adminAbu),
                // Huruf "A" kecil menandakan tema sedang mengikuti perangkat (otomatis).
                if (aktif && otomatis)
                  Positioned(
                    right: 1,
                    bottom: 0,
                    child: Container(
                      width: 13,
                      height: 13,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surfaceMuted, width: 1.5),
                      ),
                      child: const Text(
                        'A',
                        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, height: 1, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(bool gelap) {
    return PopupMenuButton<void>(
      tooltip: 'Pengaturan tampilan',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 10),
      // Digambar di item supaya ikut ganti warna saat panel masih terbuka.
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 260, maxWidth: 260),
      itemBuilder: (_) => [
        PopupMenuItem<void>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: TemaController.mode,
            builder: (context, mode, _) {
              final ikutiPerangkat = mode == ThemeMode.system;

              return Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: adminGaris),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Tampilan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: adminAbu)),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ikuti perangkat',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Ganti sendiri saat laptop atau ponsel berpindah ke mode gelap.',
                                style: TextStyle(fontSize: 12, height: 1.4, color: adminAbu),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 42,
                          height: 24,
                          child: FittedBox(
                            child: Switch(
                              value: ikutiPerangkat,
                              activeTrackColor: AppColors.primaryBlue,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              onChanged: (nyala) => TemaController.atur(
                                  nyala ? ThemeMode.system : (gelap ? ThemeMode.dark : ThemeMode.light)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Disimpan di perangkat ini.', style: TextStyle(fontSize: 12, color: adminAbu)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
      child: SizedBox(
        width: 28,
        height: 32,
        child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: adminAbu),
      ),
    );
  }
}
