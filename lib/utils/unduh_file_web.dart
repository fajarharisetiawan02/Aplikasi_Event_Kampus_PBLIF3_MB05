// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';

Future<bool> _unduh(String namaFile, Object isi, String jenis) async {
  final blob = html.Blob([isi], jenis);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final tautan = html.AnchorElement(href: url)
    ..download = namaFile
    ..style.display = 'none';
  html.document.body?.children.add(tautan);
  tautan.click();
  tautan.remove();
  html.Url.revokeObjectUrl(url);
  return true;
}

// Mengunduh teks sebagai file CSV lewat peramban (web).
Future<bool> unduhTeks(String namaFile, String isi) => _unduh(namaFile, isi, 'text/csv;charset=utf-8');

// Mengunduh data biner (misalnya PDF) lewat peramban (web).
Future<bool> unduhBytes(String namaFile, Uint8List isi, String jenis) => _unduh(namaFile, isi, jenis);
