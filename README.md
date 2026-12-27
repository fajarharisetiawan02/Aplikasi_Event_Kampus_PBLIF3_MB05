# EventIn

Aplikasi informasi dan pendaftaran event kampus berbasis mobile. Proyek PBL tim PBLIF3-MB05, Politeknik Negeri Batam.

## Fitur

- **Mahasiswa:** cari dan daftar event, bayar lewat QRIS atau tunai, tiket QR, refund, notifikasi.
- **Penyelenggara:** kelola event, peserta, dan panitia, serta saldo dan penarikan dana.
- **Panitia:** scan tiket QR pada hari event.
- **Admin (web):** verifikasi pengajuan dan event, kategori, pengguna, laporan, penarikan, dan refund.

## Teknologi

- Flutter (aplikasi mobile dan web admin)
- Laravel 12 dan Sanctum (REST API)
- MySQL atau MariaDB
- PayKita (pembayaran QRIS)

## Struktur

| Folder | Isi |
|---|---|
| `lib/` | Kode Flutter |
| `backend/` | API Laravel |
| `web/`, `android/` | Konfigurasi platform |

## Menjalankan backend

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate
php artisan serve
```

Isi pengaturan database, email, dan pembayaran di `backend/.env`. File `.env` tidak boleh di-commit.

Untuk menjadikan sebuah akun sebagai admin:

```bash
php artisan admin:atur email@contoh.com
```

## Menjalankan aplikasi

Jalankan dari folder utama proyek. Ganti alamat API sesuai server yang dipakai.

```bash
flutter pub get

# Aplikasi mobile
flutter run --dart-define=API_URL=https://api.eventinapp.my.id/api

# Web admin
flutter run -d chrome -t lib/main_admin.dart --web-port=61370 --dart-define=API_URL=https://api.eventinapp.my.id/api
```

## Membuat rilis

```bash
flutter build apk --release --dart-define=API_URL=https://api.eventinapp.my.id/api
flutter build web -t lib/main_admin.dart --release --dart-define=API_URL=https://api.eventinapp.my.id/api
```

## Pengujian

```bash
flutter test
cd backend && php artisan test
```
