import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/laporan_admin_model.dart';

// File .xlsx dibuat langsung dari zip XML, tanpa paket Excel.

const _namaSheet = 'Laporan Event';
const _barisJudul = 10; // baris judul tabel
const _lebarKolom = [6, 36, 14, 14, 22, 10, 9, 9, 17, 13];
const _kolom = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'];

// Nomor gaya (urutan cellXfs di _gaya()).
const _gTitle = 2;
const _gMeta = 3;
const _gLabel = [4, 5, 6, 7];
const _gNilai = [8, 9, 10, 11];
const _gTeks = 12;
const _gTeksZ = 13;
const _gTengah = 14;
const _gTengahZ = 15;
const _gTanggal = 16;
const _gTanggalZ = 17;
const _gAngka = 18;
const _gAngkaZ = 19;
const _gRupiah = 20;
const _gRupiahZ = 21;
const _gTerbit = 22;
const _gBatal = 23;
const _gTotalLabel = 24;
const _gTotalAngka = 25;
const _gTotalRupiah = 26;
const _gFooter = 27;
const _gGaris = 28;
const _gNilaiRupiah = 30;
const _gJudulKiri = 31;
const _gJudulKanan = 32;
const _gJudulTengah = 1;

String _esc(Object? nilai) => '$nilai'
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

// Nomor seri tanggal Excel (hari sejak 30 Desember 1899).
int _serial(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(1899, 12, 30)).inDays;

String _gaya() {
  const font = 'Calibri';
  String f(String warna, int ukuran, {bool tebal = false, bool miring = false}) =>
      '<font>${tebal ? '<b/>' : ''}${miring ? '<i/>' : ''}<sz val="$ukuran"/><color rgb="FF$warna"/><name val="$font"/></font>';

  final fonts = [
    f('1F2937', 10), // 0
    f('FFFFFF', 10, tebal: true), // 1 judul tabel
    f('134B94', 17, tebal: true), // 2 judul laporan
    f('6B7280', 10), // 3 meta
    f('1F2937', 10, tebal: true), // 4
    for (final w in ['134B94', '7C3AED', '16A34A', 'EA580C']) f(w, 20, tebal: true), // 5-8 nilai kartu
    f('6B7280', 9, tebal: true), // 9 label kartu
    f('6B7280', 9, miring: true), // 10 footer
    f('15803D', 10, tebal: true), // 11 terbit
    f('4B5563', 10, tebal: true), // 12 dibatalkan
  ];

  String isi(String warna) =>
      '<fill><patternFill patternType="solid"><fgColor rgb="FF$warna"/><bgColor indexed="64"/></patternFill></fill>';
  final fills = [
    '<fill><patternFill patternType="none"/></fill>',
    '<fill><patternFill patternType="gray125"/></fill>',
    for (final w in ['134B94', 'F3F6FB', 'E6EEF9', 'EAF1FB', 'F3EEFD', 'E8F7EE', 'FEF1E6', 'DCFCE7', 'E5E7EB']) isi(w),
  ]; // 2 navy, 3 zebra, 4 total, 5-8 kartu, 9 terbit, 10 dibatalkan

  String sisi(String tag, String gaya, String warna) => '<$tag style="$gaya"><color rgb="FF$warna"/></$tag>';
  final borders = [
    '<border><left/><right/><top/><bottom/><diagonal/></border>',
    '<border><left/><right/><top/>${sisi('bottom', 'thin', 'D9E0EC')}<diagonal/></border>', // 1 baris data
    '<border><left/><right/><top/>${sisi('bottom', 'medium', '134B94')}<diagonal/></border>', // 2 garis kop
    '<border>${sisi('left', 'thin', 'D0D7E2')}${sisi('right', 'thin', 'D0D7E2')}${sisi('top', 'thin', 'D0D7E2')}${sisi('bottom', 'thin', 'D0D7E2')}<diagonal/></border>', // 3 kartu
    '<border><left/><right/>${sisi('top', 'medium', '134B94')}${sisi('bottom', 'thin', '134B94')}<diagonal/></border>', // 4 total
  ];

  const angka = '<numFmts count="3">'
      '<numFmt numFmtId="164" formatCode="dd/mm/yyyy"/>'
      '<numFmt numFmtId="165" formatCode="&quot;Rp&quot;#,##0"/>'
      '<numFmt numFmtId="166" formatCode="#,##0"/>'
      '</numFmts>';

  String xf({int font = 0, int fill = 0, int border = 0, int num = 0, String? h, bool bungkus = false, int indent = 0}) {
    final rata = '<alignment vertical="center"${h != null ? ' horizontal="$h"' : ''}${bungkus ? ' wrapText="1"' : ''}${indent > 0 ? ' indent="$indent"' : ''}/>';
    return '<xf numFmtId="$num" fontId="$font" fillId="$fill" borderId="$border" xfId="0"${num > 0 ? ' applyNumberFormat="1"' : ''} applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">$rata</xf>';
  }

  final xfs = [
    xf(), // 0
    xf(font: 1, fill: 2, h: 'center', bungkus: true), // 1 judul tabel tengah
    xf(font: 2, h: 'right'), // 2 judul laporan
    xf(font: 3, h: 'right'), // 3 meta
    for (var k = 0; k < 4; k++) xf(font: 9, fill: 5 + k, border: 3, h: 'left', indent: 1), // 4-7 label kartu
    for (var k = 0; k < 4; k++) xf(font: 5 + k, fill: 5 + k, border: 3, h: 'left', indent: 1), // 8-11 nilai kartu
    xf(border: 1, h: 'left', indent: 1, bungkus: true), // 12 teks, turun baris kalau panjang
    xf(fill: 3, border: 1, h: 'left', indent: 1, bungkus: true), // 13
    xf(border: 1, h: 'center'), // 14
    xf(fill: 3, border: 1, h: 'center'), // 15
    xf(border: 1, num: 164, h: 'center'), // 16
    xf(fill: 3, border: 1, num: 164, h: 'center'), // 17
    xf(border: 1, num: 166, h: 'center'), // 18
    xf(fill: 3, border: 1, num: 166, h: 'center'), // 19
    xf(border: 1, num: 165, h: 'right', indent: 1), // 20
    xf(fill: 3, border: 1, num: 165, h: 'right', indent: 1), // 21
    xf(font: 11, fill: 9, border: 1, h: 'center'), // 22 terbit
    xf(font: 12, fill: 10, border: 1, h: 'center'), // 23 dibatalkan
    xf(font: 4, fill: 4, border: 4, h: 'left', indent: 1), // 24 total label
    xf(font: 4, fill: 4, border: 4, num: 166, h: 'center'), // 25 total angka
    xf(font: 4, fill: 4, border: 4, num: 165, h: 'right', indent: 1), // 26 total rupiah
    xf(font: 10, h: 'left'), // 27 footer
    xf(border: 2), // 28 garis kop
    xf(), // 29
    xf(font: 8, fill: 8, border: 3, num: 165, h: 'left', indent: 1), // 30 nilai kartu rupiah
    xf(font: 1, fill: 2, h: 'left', bungkus: true, indent: 1), // 31 judul tabel kiri
    xf(font: 1, fill: 2, h: 'right', bungkus: true, indent: 1), // 32 judul tabel kanan
  ];

  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '$angka'
      '<fonts count="${fonts.length}">${fonts.join()}</fonts>'
      '<fills count="${fills.length}">${fills.join()}</fills>'
      '<borders count="${borders.length}">${borders.join()}</borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="${xfs.length}">${xfs.join()}</cellXfs>'
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
      '</styleSheet>';
}

String _sheet({
  required List<LaporanBaris> baris,
  required LaporanTotal total,
  required String periode,
  required String kategori,
  required String dicetak,
  required String Function(LaporanBaris) statusTeks,
}) {
  final sel = <int, Map<int, String>>{};
  final tinggi = <int, int>{};
  final gabung = <String>[];

  void taruh(int r, int c, int gaya, [Object? nilai, bool angka = false]) {
    final ref = '${_kolom[c]}$r';
    final String xml;
    if (nilai == null) {
      xml = '<c r="$ref" s="$gaya"/>';
    } else if (angka) {
      xml = '<c r="$ref" s="$gaya"><v>$nilai</v></c>';
    } else {
      xml = '<c r="$ref" s="$gaya" t="inlineStr"><is><t xml:space="preserve">${_esc(nilai)}</t></is></c>';
    }
    sel.putIfAbsent(r, () => {})[c] = xml;
  }

  void gabungkan(int r1, int c1, int r2, int c2, int gaya, [Object? nilai, bool angka = false]) {
    for (var r = r1; r <= r2; r++) {
      for (var c = c1; c <= c2; c++) {
        taruh(r, c, gaya, (r == r1 && c == c1) ? nilai : null, angka);
      }
    }
    gabung.add('${_kolom[c1]}$r1:${_kolom[c2]}$r2');
  }

  // Kop: logo di kiri (gambar), judul dan keterangan di kanan.
  gabungkan(1, 2, 1, 9, _gTitle, 'Laporan Event');
  gabungkan(2, 2, 2, 9, _gMeta, 'Periode : $periode');
  gabungkan(3, 2, 3, 9, _gMeta, 'Kategori : $kategori');
  gabungkan(4, 2, 4, 9, _gMeta, 'Dicetak : $dicetak');
  tinggi[1] = 30;
  tinggi[2] = 16;
  tinggi[3] = 16;
  tinggi[4] = 16;
  for (var c = 0; c < 10; c++) {
    taruh(5, c, _gGaris);
  }
  tinggi[5] = 8;
  tinggi[6] = 10;

  // Kartu ringkasan.
  final kartu = [
    (0, 1, 'TOTAL EVENT', total.event),
    (2, 3, 'TIKET TERJUAL', total.tiketTerjual),
    (4, 6, 'PESERTA HADIR', total.hadir),
    (7, 9, 'PENDAPATAN', total.pendapatan),
  ];
  for (var k = 0; k < kartu.length; k++) {
    final (a, b, label, nilai) = kartu[k];
    gabungkan(7, a, 7, b, _gLabel[k], label);
    gabungkan(8, a, 8, b, k == 3 ? _gNilaiRupiah : _gNilai[k], nilai, true);
  }
  tinggi[7] = 20;
  tinggi[8] = 38;
  tinggi[9] = 10;

  // Judul tabel.
  const judul = ['No', 'Event', 'Kategori', 'Tanggal', 'Penyelenggara', 'Terjual', 'Kuota', 'Hadir', 'Pendapatan', 'Status'];
  for (var c = 0; c < judul.length; c++) {
    final gaya = (c == 1 || c == 2 || c == 4) ? _gJudulKiri : (c == 8 ? _gJudulKanan : _gJudulTengah);
    taruh(_barisJudul, c, gaya, judul[c]);
  }
  tinggi[_barisJudul] = 26;

  // Isi tabel, selang-seling warna.
  var r = _barisJudul + 1;
  for (var i = 0; i < baris.length; i++) {
    final x = baris[i];
    final z = i.isOdd;
    taruh(r, 0, z ? _gTengahZ : _gTengah, i + 1, true);
    taruh(r, 1, z ? _gTeksZ : _gTeks, x.judul);
    taruh(r, 2, z ? _gTeksZ : _gTeks, x.kategori);
    if (x.tanggal != null) {
      taruh(r, 3, z ? _gTanggalZ : _gTanggal, _serial(x.tanggal!), true);
    } else {
      taruh(r, 3, z ? _gTengahZ : _gTengah, '-');
    }
    taruh(r, 4, z ? _gTeksZ : _gTeks, x.penyelenggara);
    taruh(r, 5, z ? _gAngkaZ : _gAngka, x.tiketTerjual, true);
    taruh(r, 6, z ? _gAngkaZ : _gAngka, x.kuota, true);
    taruh(r, 7, z ? _gAngkaZ : _gAngka, x.hadir, true);
    taruh(r, 8, z ? _gRupiahZ : _gRupiah, x.pendapatan, true);
    final status = statusTeks(x);
    taruh(r, 9, status == 'Terbit' ? _gTerbit : _gBatal, status);
    // Teks panjang turun ke baris berikutnya; tinggi baris menyesuaikan perkiraan jumlah barisnya.
    int barisTeks(String s, int lebar) => (s.length / lebar).ceil().clamp(1, 20).toInt();
    final jumlahBaris = [barisTeks(x.judul, 33), barisTeks(x.kategori, 12), barisTeks(x.penyelenggara, 20)]
        .reduce((a, b) => a > b ? a : b);
    tinggi[r] = jumlahBaris == 1 ? 22 : 15 * jumlahBaris + 8;
    r++;
  }
  final akhirData = r - 1;

  // Baris total.
  taruh(r, 0, _gTotalLabel);
  taruh(r, 1, _gTotalLabel, 'Total');
  for (var c = 2; c <= 4; c++) {
    taruh(r, c, _gTotalLabel);
  }
  taruh(r, 5, _gTotalAngka, total.tiketTerjual, true);
  taruh(r, 6, _gTotalLabel);
  taruh(r, 7, _gTotalAngka, total.hadir, true);
  taruh(r, 8, _gTotalRupiah, total.pendapatan, true);
  taruh(r, 9, _gTotalLabel);
  tinggi[r] = 24;
  r += 2;

  gabungkan(r, 0, r, 9, _gFooter,
      'EventIn - Informasi dan Pendaftaran Event Kampus   |   Total ${total.event} event');
  final terakhir = r;

  final b = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">')
    ..write('<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>')
    ..write('<dimension ref="A1:J$terakhir"/>')
    ..write('<sheetViews><sheetView showGridLines="0" workbookViewId="0">'
        '<pane ySplit="$_barisJudul" topLeftCell="A${_barisJudul + 1}" activePane="bottomLeft" state="frozen"/>'
        '<selection pane="bottomLeft" activeCell="A${_barisJudul + 1}" sqref="A${_barisJudul + 1}"/>'
        '</sheetView></sheetViews>')
    ..write('<sheetFormatPr defaultRowHeight="15"/>')
    ..write('<cols>');
  for (var i = 0; i < _lebarKolom.length; i++) {
    b.write('<col min="${i + 1}" max="${i + 1}" width="${_lebarKolom[i]}" customWidth="1"/>');
  }
  b.write('</cols><sheetData>');
  final urut = sel.keys.toList()..sort();
  for (final nomor in urut) {
    final h = tinggi[nomor];
    final kolomUrut = sel[nomor]!.keys.toList()..sort();
    b.write('<row r="$nomor"${h != null ? ' ht="$h" customHeight="1"' : ''}>');
    for (final c in kolomUrut) {
      b.write(sel[nomor]![c]);
    }
    b.write('</row>');
  }
  b
    ..write('</sheetData>')
    ..write('<autoFilter ref="A$_barisJudul:J${akhirData < _barisJudul ? _barisJudul : akhirData}"/>')
    ..write('<mergeCells count="${gabung.length}">${gabung.map((m) => '<mergeCell ref="$m"/>').join()}</mergeCells>')
    ..write('<pageMargins left="0.4" right="0.4" top="0.5" bottom="0.5" header="0.3" footer="0.3"/>')
    ..write('<pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>')
    ..write('<drawing r:id="rId1"/></worksheet>');
  return b.toString();
}

// Lebar dan tinggi PNG dibaca dari kepala berkasnya (byte 16-23).
(int, int) _ukuranPng(Uint8List p) {
  if (p.length < 24) return (1, 1);
  int besar(int i) => (p[i] << 24) | (p[i + 1] << 16) | (p[i + 2] << 8) | p[i + 3];
  final w = besar(16), h = besar(20);
  return (w <= 0 ? 1 : w, h <= 0 ? 1 : h);
}

// Logo di pojok kiri atas, lebar mengikuti rasio.
String _gambar(Uint8List logo) {
  final (w, h) = _ukuranPng(logo);
  const tinggi = 56 * 12700;
  final lebar = (tinggi * w / h).round();
  const kiri = 8 * 12700;
  const atas = 4 * 12700;

  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" '
      'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<xdr:absoluteAnchor><xdr:pos x="$kiri" y="$atas"/><xdr:ext cx="$lebar" cy="$tinggi"/>'
      '<xdr:pic><xdr:nvPicPr><xdr:cNvPr id="2" name="Logo EventIn" descr="Logo EventIn"/>'
      '<xdr:cNvPicPr><a:picLocks noChangeAspect="1"/></xdr:cNvPicPr></xdr:nvPicPr>'
      '<xdr:blipFill><a:blip r:embed="rId1"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill>'
      '<xdr:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$lebar" cy="$tinggi"/></a:xfrm>'
      '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr></xdr:pic><xdr:clientData/></xdr:absoluteAnchor></xdr:wsDr>';
}

String _rels(List<(String, String, String)> daftar) {
  const dasar = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/';
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '${daftar.map((e) => '<Relationship Id="${e.$1}" Type="$dasar${e.$2}" Target="${e.$3}"/>').join()}'
      '</Relationships>';
}

// Mengembalikan isi berkas .xlsx. [logo] adalah PNG logo EventIn; kalau kosong, logo dilewati.
Uint8List buatXlsxLaporan({
  required List<LaporanBaris> baris,
  required LaporanTotal total,
  required String periode,
  required String kategori,
  required String dicetak,
  required String Function(LaporanBaris) statusTeks,
  required Uint8List logo, // logo lengkap EventIn (ikon dan tulisan)
}) {
  const tipe = 'application/vnd.openxmlformats-officedocument';
  final contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Default Extension="png" ContentType="image/png"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="$tipe.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="$tipe.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="$tipe.spreadsheetml.styles+xml"/>'
      '<Override PartName="/xl/drawings/drawing1.xml" ContentType="$tipe.drawing+xml"/>'
      '</Types>';

  final akhirData = _barisJudul + baris.length;
  final buku = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<bookViews><workbookView/></bookViews>'
      '<sheets><sheet name="$_namaSheet" sheetId="1" r:id="rId1"/></sheets>'
      '<definedNames>'
      '<definedName name="_xlnm._FilterDatabase" localSheetId="0" hidden="1">\'$_namaSheet\'!\$A\$$_barisJudul:\$J\$$akhirData</definedName>'
      '<definedName name="_xlnm.Print_Titles" localSheetId="0">\'$_namaSheet\'!\$$_barisJudul:\$$_barisJudul</definedName>'
      '</definedNames></workbook>';

  final arsip = Archive();
  void tambah(String nama, String isi) {
    final data = Uint8List.fromList(utf8.encode(isi));
    arsip.addFile(ArchiveFile(nama, data.length, data));
  }

  tambah('[Content_Types].xml', contentTypes);
  tambah('_rels/.rels', _rels([('rId1', 'officeDocument', 'xl/workbook.xml')]));
  tambah('xl/workbook.xml', buku);
  tambah('xl/_rels/workbook.xml.rels', _rels([('rId1', 'worksheet', 'worksheets/sheet1.xml'), ('rId2', 'styles', 'styles.xml')]));
  tambah('xl/styles.xml', _gaya());
  tambah('xl/worksheets/sheet1.xml', _sheet(baris: baris, total: total, periode: periode, kategori: kategori, dicetak: dicetak, statusTeks: statusTeks));
  tambah('xl/worksheets/_rels/sheet1.xml.rels', _rels([('rId1', 'drawing', '../drawings/drawing1.xml')]));
  tambah('xl/drawings/drawing1.xml', _gambar(logo));
  tambah('xl/drawings/_rels/drawing1.xml.rels', _rels([('rId1', 'image', '../media/image1.png')]));
  arsip.addFile(ArchiveFile('xl/media/image1.png', logo.length, logo));

  final dynamic hasil = ZipEncoder().encode(arsip);
  return Uint8List.fromList(List<int>.from(hasil as List));
}
