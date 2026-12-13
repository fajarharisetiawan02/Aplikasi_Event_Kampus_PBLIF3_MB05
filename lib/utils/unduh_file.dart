// Unduh berkas lewat peramban. Hanya berfungsi di web; di platform lain mengembalikan false.
export 'unduh_file_stub.dart' if (dart.library.html) 'unduh_file_web.dart';
