import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/laporan_admin_model.dart';

// PDF laporan A4 mendatar.
Future<Uint8List> buatPdfLaporan({
  required List<LaporanBaris> baris,
  required LaporanTotal total,
  required String periode,
  required String kategori,
  required String Function(int) rupiah,
  required String Function(LaporanBaris) statusTeks,
  required Uint8List logo, // logo lengkap EventIn (ikon dan tulisan)
}) async {
  final dokumen = pw.Document(title: 'Laporan Event EventIn', author: 'EventIn');

  final biru = PdfColor.fromInt(0xFF134B94);
  final garis = PdfColor.fromInt(0xFFE5E7EB);
  final abu = PdfColor.fromInt(0xFF6B7280);
  final gelap = PdfColor.fromInt(0xFF1F2937);
  final zebra = PdfColor.fromInt(0xFFF7F9FC);

  String dua(int n) => n.toString().padLeft(2, '0');
  String tgl(DateTime d) => '${dua(d.day)}/${dua(d.month)}/${d.year}';
  final sekarang = DateTime.now();
  final tanggalCetak = '${tgl(sekarang)} ${dua(sekarang.hour)}:${dua(sekarang.minute)}';
  final gambarLogo = pw.MemoryImage(logo);

  pw.Widget kartu(String label, String nilai, PdfColor warna, PdfColor latar, PdfColor tepi) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 10),
        padding: const pw.EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: pw.BoxDecoration(
          color: latar,
          border: pw.Border.all(color: tepi),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: abu)),
            pw.SizedBox(height: 5),
            pw.Text(nilai, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: warna)),
          ],
        ),
      ),
    );
  }

  pw.Widget sel(pw.Widget isi, {pw.Alignment rata = pw.Alignment.centerLeft}) {
    return pw.Container(
      alignment: rata,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: isi,
    );
  }

  pw.Widget teks(String t, {bool tebal = false, PdfColor? warna, double ukuran = 8.5}) {
    return pw.Text(
      t,
      style: pw.TextStyle(
        fontSize: ukuran,
        fontWeight: tebal ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: warna ?? gelap,
      ),
    );
  }

  pw.Widget judulKolom(String t, {pw.Alignment rata = pw.Alignment.centerLeft}) {
    return sel(teks(t, tebal: true, warna: PdfColors.white, ukuran: 8.5), rata: rata);
  }

  // Terbit berwarna hijau; Selesai dan Dibatalkan berwarna abu, sama seperti di halaman Laporan.
  pw.Widget lencana(String status) {
    final batal = status != 'Terbit';
    final latar = batal ? PdfColor.fromInt(0xFFE5E7EB) : PdfColor.fromInt(0xFFDCFCE7);
    final warna = batal ? PdfColor.fromInt(0xFF4B5563) : PdfColor.fromInt(0xFF15803D);
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: pw.BoxDecoration(color: latar, borderRadius: pw.BorderRadius.circular(8)),
      child: pw.Text(
        status,
        style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: warna),
      ),
    );
  }

  const lebar = <int, pw.TableColumnWidth>{
    0: pw.FixedColumnWidth(28),
    1: pw.FlexColumnWidth(5),
    2: pw.FixedColumnWidth(62),
    3: pw.FlexColumnWidth(3),
    4: pw.FixedColumnWidth(52),
    5: pw.FixedColumnWidth(40),
    6: pw.FlexColumnWidth(2.4),
    7: pw.FixedColumnWidth(66),
  };

  dokumen.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.fromLTRB(30, 26, 30, 26),
      footer: (c) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: garis))),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('EventIn - Informasi dan Pendaftaran Event Kampus', style: pw.TextStyle(fontSize: 8, color: abu)),
            pw.Text(
              'Total ${total.event} event | Hal. ${c.pageNumber}/${c.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: abu),
            ),
          ],
        ),
      ),
      build: (c) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.SizedBox(height: 50, child: pw.Image(gambarLogo, fit: pw.BoxFit.contain)),
            pw.Spacer(),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Laporan Event',
                    style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: biru)),
                pw.SizedBox(height: 5),
                pw.Text('Periode : $periode', style: pw.TextStyle(fontSize: 8.5, color: abu)),
                pw.SizedBox(height: 2),
                pw.Text('Kategori : $kategori', style: pw.TextStyle(fontSize: 8.5, color: abu)),
                pw.SizedBox(height: 2),
                pw.Text('Dicetak : $tanggalCetak', style: pw.TextStyle(fontSize: 8.5, color: abu)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Container(height: 1.6, color: biru),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            kartu('TOTAL EVENT', '${total.event}', biru, PdfColor.fromInt(0xFFEAF1FB), PdfColor.fromInt(0xFFBFD3F2)),
            kartu('TIKET TERJUAL', '${total.tiketTerjual}', PdfColor.fromInt(0xFF7C3AED), PdfColor.fromInt(0xFFF3EEFD),
                PdfColor.fromInt(0xFFD9C8F8)),
            kartu('PESERTA HADIR', '${total.hadir}', PdfColor.fromInt(0xFF16A34A), PdfColor.fromInt(0xFFE8F7EE),
                PdfColor.fromInt(0xFFB8E6C8)),
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFFEF1E6),
                  border: pw.Border.all(color: PdfColor.fromInt(0xFFF8D2AE)),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('PENDAPATAN', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: abu)),
                    pw.SizedBox(height: 5),
                    pw.Text(rupiah(total.pendapatan),
                        style: pw.TextStyle(
                            fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFFEA580C))),
                  ],
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Table(
          columnWidths: lebar,
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            pw.TableRow(
              repeat: true,
              decoration: pw.BoxDecoration(color: biru),
              children: [
                judulKolom('No', rata: pw.Alignment.center),
                judulKolom('Event'),
                judulKolom('Tanggal'),
                judulKolom('Penyelenggara'),
                judulKolom('Terjual', rata: pw.Alignment.center),
                judulKolom('Hadir', rata: pw.Alignment.center),
                judulKolom('Pendapatan', rata: pw.Alignment.centerRight),
                judulKolom('Status', rata: pw.Alignment.center),
              ],
            ),
            for (var i = 0; i < baris.length; i++)
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: i.isOdd ? zebra : PdfColors.white,
                  border: pw.Border(bottom: pw.BorderSide(color: garis)),
                ),
                children: [
                  sel(teks('${i + 1}', warna: abu), rata: pw.Alignment.center),
                  sel(
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        teks(baris[i].judul, tebal: true),
                        pw.SizedBox(height: 2),
                        teks(baris[i].kategori, warna: abu, ukuran: 7.5),
                      ],
                    ),
                  ),
                  sel(teks(baris[i].tanggal == null ? '-' : tgl(baris[i].tanggal!))),
                  sel(teks(baris[i].penyelenggara)),
                  sel(teks('${baris[i].tiketTerjual} / ${baris[i].kuota}'), rata: pw.Alignment.center),
                  sel(teks('${baris[i].hadir}'), rata: pw.Alignment.center),
                  sel(teks(rupiah(baris[i].pendapatan), tebal: true), rata: pw.Alignment.centerRight),
                  sel(lencana(statusTeks(baris[i])), rata: pw.Alignment.center),
                ],
              ),
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFE6EEF9),
                border: pw.Border(top: pw.BorderSide(color: biru, width: 1.2)),
              ),
              children: [
                sel(teks('')),
                sel(teks('Total', tebal: true)),
                sel(teks('')),
                sel(teks('')),
                sel(teks('${total.tiketTerjual}', tebal: true), rata: pw.Alignment.center),
                sel(teks('${total.hadir}', tebal: true), rata: pw.Alignment.center),
                sel(teks(rupiah(total.pendapatan), tebal: true), rata: pw.Alignment.centerRight),
                sel(teks('')),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  return dokumen.save();
}
