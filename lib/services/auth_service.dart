import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

class AuthService {
  // Diisi saat run di HP asli: --dart-define=API_HOST=IP-LAPTOP
  static const String _host = String.fromEnvironment('API_HOST');

  // Diisi saat build untuk server hosting: --dart-define=API_URL=https://api.eventinapp.my.id/api
  static const String _url = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_url.isNotEmpty) return _url; // server hosting
    if (_host.isNotEmpty) return 'http://$_host:8000/api'; // HP asli
    if (kIsWeb) return 'http://localhost:8000/api'; // Chrome
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api'; // emulator
    }
    return 'http://localhost:8000/api';
  }

  static const Duration _timeout = Duration(seconds: 15);

  static UserModel? currentUser;
  static String? _token;
  static String? get token => _token;

  static Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  static Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      final res = await request().timeout(_timeout);
      final body = res.body.isNotEmpty
          ? jsonDecode(res.body) as Map<String, dynamic>
          : <String, dynamic>{};

      if (res.statusCode >= 200 && res.statusCode < 300) return body;
      throw AuthException(
        _errorMessage(body),
        perluVerifikasi: body['perlu_verifikasi'] == true,
        kode: res.statusCode,
      );
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw AuthException('Server tidak merespons. Coba lagi.');
    } on FormatException {
      throw AuthException('Respons server tidak valid.');
    } catch (_) {
      throw AuthException('Tidak dapat terhubung ke server.');
    }
  }

  static String _errorMessage(Map<String, dynamic> body) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return body['message']?.toString() ?? 'Terjadi kesalahan.';
  }

  static UserModel _parseUser(Map<String, dynamic> body) =>
      UserModel.fromJson(Map<String, dynamic>.from(body['data']));

  static Future<UserModel> register({
    required String nama,
    required String email,
    required String password,
    required String noHp,
    required String nim,
  }) async {
    final body = await _send(
      () => http.post(
        Uri.parse('$baseUrl/register'),
        headers: _headers,
        body: jsonEncode({
          'nama': nama,
          'email': email,
          'password': password,
          'no_hp': noHp,
          if (nim.isNotEmpty) 'nim': nim, // NIM/NIP opsional
        }),
      ),
    );
    return _parseUser(body);
  }

  // Verifikasi email dengan kode OTP 6 angka
  static Future<void> verifyOtp({
    required String email,
    required String kode,
  }) async {
    await _send(
      () => http.post(
        Uri.parse('$baseUrl/verifikasi-otp'),
        headers: _headers,
        body: jsonEncode({'email': email, 'kode': kode}),
      ),
    );
  }

  static Future<void> resendOtp({required String email}) async {
    await _send(
      () => http.post(
        Uri.parse('$baseUrl/kirim-ulang-otp'),
        headers: _headers,
        body: jsonEncode({'email': email}),
      ),
    );
  }

  // Lupa password: kode 6 angka dikirim ke email bila akunnya ada
  static Future<void> lupaPassword({required String email}) async {
    await _send(
      () => http.post(
        Uri.parse('$baseUrl/lupa-sandi'),
        headers: _headers,
        body: jsonEncode({'email': email}),
      ),
    );
  }

  static Future<void> aturUlangPassword({
    required String email,
    required String kode,
    required String password,
  }) async {
    await _send(
      () => http.post(
        Uri.parse('$baseUrl/atur-ulang-sandi'),
        headers: _headers,
        body: jsonEncode({'email': email, 'kode': kode, 'password': password}),
      ),
    );
  }

  static Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final body = await _send(
      () => http.post(
        Uri.parse('$baseUrl/login'),
        headers: _headers,
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );
    final user = _parseUser(body);
    _token = user.token;
    currentUser = user;
    await _simpanSesi();
    return user;
  }

  // Sesi tersimpan

  static const String _kunciToken = 'sesi_token';
  static const String _kunciMulai = 'sesi_mulai';

  // Web admin 4 jam, aplikasi mobile 30 hari. Sama dengan masa berlaku token di server.
  static Duration get _masaSesi => kIsWeb ? const Duration(hours: 4) : const Duration(days: 30);

  static Future<void> _simpanSesi() async {
    final tokenIni = _token;
    if (tokenIni == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kunciToken, tokenIni);
      await prefs.setInt(_kunciMulai, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // gagal menyimpan: sesi tetap jalan, hanya tidak bertahan setelah ditutup
    }
  }

  static Future<void> _hapusSesiTersimpan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kunciToken);
      await prefs.remove(_kunciMulai);
    } catch (_) {}
  }

  // Dipanggil saat aplikasi dibuka. Mengembalikan pengguna bila sesi lama masih berlaku,
  // atau null bila harus masuk lagi.
  static Future<UserModel?> pulihkanSesi() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tersimpan = prefs.getString(_kunciToken);
      final mulai = prefs.getInt(_kunciMulai);
      if (tersimpan == null || mulai == null) return null;

      final umur = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(mulai));
      if (umur >= _masaSesi) {
        await _hapusSesiTersimpan();
        return null;
      }

      _token = tersimpan;
      return await fetchProfile();
    } on AuthException catch (e) {
      _token = null;
      currentUser = null;
      // Token ditolak: hapus. Gangguan jaringan: biarkan.
      if (e.kode == 401 || e.kode == 403) await _hapusSesiTersimpan();
      return null;
    } catch (_) {
      _token = null;
      currentUser = null;
      return null;
    }
  }

  static Future<UserModel> fetchProfile() async {
    final body = await _send(
      () => http.get(Uri.parse('$baseUrl/profile'), headers: _headers),
    );
    return currentUser = _parseUser(body);
  }

  static Future<UserModel> updateProfile({
    required String nama,
    required String nim,
    required String noHp,
  }) async {
    final body = await _send(
      () => http.put(
        Uri.parse('$baseUrl/profile'),
        headers: _headers,
        body: jsonEncode({'nama': nama, 'nim': nim, 'no_hp': noHp}),
      ),
    );
    return currentUser = _parseUser(body);
  }

  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _send(
      () => http.put(
        Uri.parse('$baseUrl/password'),
        headers: _headers,
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      ),
    );
  }

  static Future<void> deleteAccount({required String password}) async {
    await _send(
      () => http.delete(
        Uri.parse('$baseUrl/profile'),
        headers: _headers,
        body: jsonEncode({'password': password}),
      ),
    );
    await _clearSession();
  }

  static Future<void> logout() async {
    try {
      await _send(
        () => http.post(Uri.parse('$baseUrl/logout'), headers: _headers),
      );
    } on AuthException {
      // token sudah tidak valid di server, tetap keluar di sisi aplikasi
    }
    await _clearSession();
  }

  static Future<void> _clearSession() async {
    _token = null;
    currentUser = null;
    await _hapusSesiTersimpan();
  }
}

class AuthException implements Exception {
  final String message;
  // true bila server menolak login karena email belum diverifikasi
  final bool perluVerifikasi;
  // kode status HTTP dari server, bila ada
  final int? kode;
  AuthException(this.message, {this.perluVerifikasi = false, this.kode});

  @override
  String toString() => message;
}