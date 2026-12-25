<?php

use App\Http\Controllers\AdminDashboardController;
use App\Http\Controllers\AdminLaporanController;
use App\Http\Controllers\AdminPenggunaController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\EventController;
use App\Http\Controllers\KategoriController;
use App\Http\Controllers\NotifikasiController;
use App\Http\Controllers\PanitiaController;
use App\Http\Controllers\PanitiaScanController;
use App\Http\Controllers\PengajuanPenyelenggaraController;
use App\Http\Controllers\PenarikanController;
use App\Http\Controllers\PermintaanKembaliController;
use App\Http\Controllers\RefundController;
use App\Http\Controllers\RegistrationController;
use Illuminate\Support\Facades\Route;

Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/verifikasi-otp', [AuthController::class, 'verifikasiOtp'])->middleware('throttle:10,1');
Route::post('/kirim-ulang-otp', [AuthController::class, 'kirimUlangOtp'])->middleware('throttle:5,1');
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');
Route::post('/lupa-sandi', [AuthController::class, 'lupaSandi'])->middleware('throttle:10,1');
Route::post('/atur-ulang-sandi', [AuthController::class, 'aturUlangSandi'])->middleware('throttle:10,1');

Route::get('/kategori', [KategoriController::class, 'index']);
Route::get('/events', [EventController::class, 'index']);
Route::get('/events/{event}', [EventController::class, 'show'])->whereNumber('event');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/profile', [AuthController::class, 'profile']);
    Route::put('/profile', [AuthController::class, 'updateProfile']);
    Route::delete('/profile', [AuthController::class, 'destroy']);
    Route::put('/password', [AuthController::class, 'changePassword']);
    Route::post('/logout', [AuthController::class, 'logout']);

    // Notifikasi dalam aplikasi (semua peran)
    Route::get('/notifikasi', [NotifikasiController::class, 'index']);
    Route::get('/notifikasi/jumlah', [NotifikasiController::class, 'jumlah']);
    Route::put('/notifikasi/baca-semua', [NotifikasiController::class, 'bacaSemua']);
    Route::delete('/notifikasi/dibaca', [NotifikasiController::class, 'hapusDibaca']);
    Route::put('/notifikasi/{notifikasi}/baca', [NotifikasiController::class, 'baca'])->whereNumber('notifikasi');
    Route::delete('/notifikasi/{notifikasi}', [NotifikasiController::class, 'destroy'])->whereNumber('notifikasi');

    Route::get('/my-events', [EventController::class, 'mine']);
    Route::get('/dashboard/penyelenggara', [DashboardController::class, 'penyelenggara']);
    Route::post('/events/banner', [EventController::class, 'uploadBanner']);
    Route::post('/events', [EventController::class, 'store']);
    Route::put('/events/{event}', [EventController::class, 'update'])->whereNumber('event');
    Route::delete('/events/{event}', [EventController::class, 'destroy'])->whereNumber('event');
    Route::put('/events/{event}/approve', [EventController::class, 'approve'])->whereNumber('event');
    Route::put('/events/{event}/reject', [EventController::class, 'reject'])->whereNumber('event');
    Route::put('/events/{event}/cancel', [EventController::class, 'cancel'])->whereNumber('event');

    Route::post('/events/{event}/register', [RegistrationController::class, 'store'])->whereNumber('event');
    Route::get('/my-tickets', [RegistrationController::class, 'mine']);
    Route::get('/tickets/{registration}/status', [RegistrationController::class, 'status'])->whereNumber('registration');
    Route::post('/tickets/{registration}/cancel', [RegistrationController::class, 'cancel'])->whereNumber('registration');

    Route::get('/events/{event}/participants', [RegistrationController::class, 'participants'])->whereNumber('event');
    Route::put('/tickets/{registration}/status', [RegistrationController::class, 'updateStatus'])->whereNumber('registration');

    // Pengajuan menjadi penyelenggara: mahasiswa mengajukan, admin memutuskan
    Route::post('/pengajuan-penyelenggara', [PengajuanPenyelenggaraController::class, 'store']);
    Route::post('/pengajuan-penyelenggara/bukti', [PengajuanPenyelenggaraController::class, 'uploadBukti']);
    Route::get('/pengajuan-penyelenggara', [PengajuanPenyelenggaraController::class, 'index']);
    Route::put('/pengajuan-penyelenggara/{pengajuan}/setujui', [PengajuanPenyelenggaraController::class, 'setujui'])->whereNumber('pengajuan');
    Route::put('/pengajuan-penyelenggara/{pengajuan}/tolak', [PengajuanPenyelenggaraController::class, 'tolak'])->whereNumber('pengajuan');
    Route::put('/pengajuan-penyelenggara/{pengajuan}/cabut', [PengajuanPenyelenggaraController::class, 'cabut'])->whereNumber('pengajuan');

    // Penyelenggara meminta kembali menjadi mahasiswa, admin yang memutuskan
    Route::get('/kembali-mahasiswa', [PermintaanKembaliController::class, 'saya']);
    Route::post('/kembali-mahasiswa', [PermintaanKembaliController::class, 'store'])->middleware('throttle:10,1');
    Route::put('/admin/kembali-mahasiswa/{permintaan}/setujui', [PermintaanKembaliController::class, 'setujui'])->whereNumber('permintaan');
    Route::put('/admin/kembali-mahasiswa/{permintaan}/tolak', [PermintaanKembaliController::class, 'tolak'])->whereNumber('permintaan');

    // Refund tiket QRIS dari event yang dibatalkan: peserta mengajukan, admin memproses
    Route::post('/tickets/{registration}/refund', [RefundController::class, 'store'])->whereNumber('registration')->middleware('throttle:20,1');
    Route::get('/admin/refund', [RefundController::class, 'index']);
    Route::put('/admin/refund/{refund}/selesai', [RefundController::class, 'selesai'])->whereNumber('refund');
    Route::put('/admin/refund/{refund}/tolak', [RefundController::class, 'tolak'])->whereNumber('refund');

    // Admin mengelola akun pengguna
    Route::get('/admin/pengguna', [AdminPenggunaController::class, 'index']);
    Route::put('/admin/pengguna/{pengguna}/aktif', [AdminPenggunaController::class, 'ubahAktif'])->whereNumber('pengguna');
    Route::get('/admin/dashboard', [AdminDashboardController::class, 'index']);
    Route::get('/admin/laporan', [AdminLaporanController::class, 'index']);

    // Admin mengelola kategori event
    Route::get('/admin/kategori', [KategoriController::class, 'indexAdmin']);
    Route::post('/admin/kategori', [KategoriController::class, 'store']);
    Route::put('/admin/kategori/{kategori}', [KategoriController::class, 'update'])->whereNumber('kategori');
    Route::delete('/admin/kategori/{kategori}', [KategoriController::class, 'destroy'])->whereNumber('kategori');

    // Penarikan hasil penjualan tiket: penyelenggara mengajukan, admin memproses
    Route::get('/penarikan', [PenarikanController::class, 'index']);
    Route::post('/penarikan', [PenarikanController::class, 'store'])->middleware('throttle:20,1');
    Route::put('/penarikan/{penarikan}/batal', [PenarikanController::class, 'batal'])->whereNumber('penarikan');
    Route::get('/admin/penarikan', [PenarikanController::class, 'indexAdmin']);
    Route::put('/admin/penarikan/{penarikan}/setujui', [PenarikanController::class, 'setujui'])->whereNumber('penarikan');
    Route::put('/admin/penarikan/{penarikan}/tolak', [PenarikanController::class, 'tolak'])->whereNumber('penarikan');
    Route::put('/admin/penarikan/{penarikan}/cairkan', [PenarikanController::class, 'cairkan'])->whereNumber('penarikan');

    // Penyelenggara mengelola panitia per event
    Route::get('/events/{event}/panitia', [PanitiaController::class, 'index'])->whereNumber('event');
    Route::post('/events/{event}/panitia', [PanitiaController::class, 'store'])->whereNumber('event');
    Route::post('/events/{event}/panitia/{panitia}/kirim-ulang', [PanitiaController::class, 'kirimUlang'])->whereNumber(['event', 'panitia']);
    Route::delete('/events/{event}/panitia/{panitia}', [PanitiaController::class, 'destroy'])->whereNumber(['event', 'panitia']);

    // Akun panitia: scan tiket untuk event yang dijaga
    Route::get('/panitia/event', [PanitiaScanController::class, 'event']);
    Route::get('/panitia/hadir', [PanitiaScanController::class, 'hadir']);
    Route::post('/panitia/scan', [PanitiaScanController::class, 'scan'])->middleware('throttle:60,1');
});

Route::get('/banners/{file}', function (string $file) {
    $path = storage_path('app/public/banners/' . basename($file));
    abort_unless(is_file($path), 404);

    // Banner jarang berubah (nama file acak), jadi boleh disimpan di peramban selama seminggu.
    return response()->file($path, ['Cache-Control' => 'public, max-age=604800']);
});