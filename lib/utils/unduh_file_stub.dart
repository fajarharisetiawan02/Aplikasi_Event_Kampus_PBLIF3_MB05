import 'dart:typed_data';

// Platform selain web tidak punya unduhan langsung; pemanggil memakai cadangan.
Future<bool> unduhTeks(String namaFile, String isi) async => false;

Future<bool> unduhBytes(String namaFile, Uint8List isi, String jenis) async => false;
