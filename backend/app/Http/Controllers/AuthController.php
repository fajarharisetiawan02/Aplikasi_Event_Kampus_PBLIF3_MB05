<?php

namespace App\Http\Controllers;

use App\Mail\OtpResetSandi;
use App\Mail\OtpVerifikasi;
use App\Models\Panitia;
use App\Models\User;
use App\Services\CekHapusAkun;
use App\Services\PanitiaKadaluarsa;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Validation\Rule;

class AuthController extends Controller
{
    // Kode OTP verifikasi email
    private const OTP_MENIT = 10;       // masa berlaku kode
    private const OTP_JEDA_DETIK = 60;  // jarak minimal antar permintaan kode baru
    private const OTP_MAKS_SALAH = 5;   // batas salah memasukkan kode sebelum harus minta kode baru

    // Kode atur ulang kata sandi (disimpan di cache, tanpa kolom baru di tabel users)
    private const RESET_MENIT = 15;
    private const RESET_JEDA_DETIK = 60;
    private const RESET_MAKS_SALAH = 5;

    // CREATE: register
    public function register(Request $request): JsonResponse
    {
        // Email yang masih menunggu verifikasi belum dianggap terdaftar, jadi boleh daftar ulang.
        $menunggu = User::where('email', strtolower((string) $request->input('email')))
            ->whereNotNull('otp_hash')
            ->first();

        $data = $request->validate([
            'nama' => ['required', 'string', 'min:3', 'max:100'],
            'nim' => ['nullable', 'regex:/^[0-9]{6,15}$/', Rule::unique('users', 'nim')->ignore($menunggu?->id)],
            'email' => ['required', 'email', 'max:100', Rule::unique('users', 'email')->ignore($menunggu?->id)],
            'no_hp' => ['required', 'regex:/^[0-9]{9,13}$/'],
            'password' => ['required', 'string', 'min:6'],
        ], [
            'email.unique' => 'Email sudah terdaftar.',
            'nim.unique' => 'NIM/NIP sudah terdaftar.',
        ]);

        $data['email'] = strtolower($data['email']);

        if ($menunggu) {
            // Daftar ulang: data lama diganti, lalu kode baru dikirim. Jeda yang sama dengan kirim ulang.
            $sisa = $this->sisaJeda($menunggu);

            if ($sisa > 0) {
                return response()->json([
                    'message' => "Tunggu {$sisa} detik sebelum mendaftar ulang.",
                    'tunggu_detik' => $sisa,
                ], 429);
            }

            $menunggu->fill($data)->save();
            $user = $menunggu;
        } else {
            $user = User::create($data);
            $user->forceFill(['roles' => ['user']])->save();
        }

        // Akun baru belum bisa login sampai emailnya diverifikasi dengan kode OTP.
        $terkirim = $this->kirimOtp($user);

        return response()->json([
            'message' => 'Akun berhasil dibuat. Masukkan kode verifikasi yang dikirim ke email.',
            'email_terkirim' => $terkirim,
            'perlu_verifikasi' => true,
            'data' => $user->toApiArray(),
        ], 201);
    }

    // READ: login
    public function login(Request $request): JsonResponse
    {
        $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        PanitiaKadaluarsa::hapus();

        $user = User::where('email', strtolower($request->email))->first();

        if (! $user || ! Hash::check($request->password, $user->password)) {
            return response()->json(['message' => 'Email atau password salah.'], 401);
        }

        if ($user->menungguVerifikasi()) {
            return response()->json([
                'message' => 'Email belum diverifikasi. Masukkan kode yang dikirim ke email Anda.',
                'perlu_verifikasi' => true,
            ], 403);
        }

        if ($user->isNonaktif()) {
            return response()->json(['message' => 'Akun ini dinonaktifkan oleh admin.'], 403);
        }

        if ($user->isPanitia() && $user->panitia?->nonaktif_at) {
            return response()->json(['message' => 'Akun panitia ini sudah dinonaktifkan.'], 403);
        }

        // Login pertama panitia menandai akunnya sudah dipakai (status berubah dari menunggu ke aktif).
        if ($user->isPanitia()) {
            Panitia::where('user_id', $user->id)->whereNull('aktif_at')->update(['aktif_at' => now()]);
        }

        // Masa berlaku token: admin (web) 4 jam, pengguna aplikasi 30 hari.
        $berlakuSampai = $user->is_admin ? now()->addHours(4) : now()->addDays(30);
        $token = $user->createToken('mobile', ['*'], $berlakuSampai)->plainTextToken;

        return response()->json([
            'message' => 'Login berhasil.',
            'data' => $user->toApiArray($token),
        ]);
    }

    // UPDATE: verifikasi email dengan kode OTP
    public function verifikasiOtp(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'kode' => ['required', 'digits:6'],
        ]);

        $user = User::where('email', strtolower($data['email']))->first();

        if (! $user || ! $user->menungguVerifikasi()) {
            return response()->json(['message' => 'Kode salah atau sudah kedaluwarsa.'], 422);
        }

        if ($user->otp_attempts >= self::OTP_MAKS_SALAH) {
            return response()->json(['message' => 'Terlalu banyak kode yang salah. Minta kode baru.'], 429);
        }

        if ($user->otp_expires_at === null || $user->otp_expires_at->isPast()) {
            return response()->json(['message' => 'Kode sudah kedaluwarsa. Minta kode baru.'], 422);
        }

        if (! Hash::check($data['kode'], $user->otp_hash)) {
            $user->increment('otp_attempts');

            return response()->json(['message' => 'Kode salah.'], 422);
        }

        $user->forceFill([
            'email_verified_at' => now(),
            'otp_hash' => null,
            'otp_expires_at' => null,
            'otp_sent_at' => null,
            'otp_attempts' => 0,
        ])->save();

        return response()->json(['message' => 'Email berhasil diverifikasi. Silakan masuk.']);
    }

    // CREATE: kirim ulang kode OTP
    public function kirimUlangOtp(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => ['required', 'email']]);

        $user = User::where('email', strtolower($data['email']))->first();

        // Jawaban sama untuk email yang tidak dikenal, supaya daftar email tidak bisa ditebak.
        $umum = response()->json(['message' => 'Jika email terdaftar dan belum diverifikasi, kode baru dikirim.']);

        if (! $user || ! $user->menungguVerifikasi()) {
            return $umum;
        }

        $sisa = $this->sisaJeda($user);

        if ($sisa > 0) {
            return response()->json([
                'message' => "Tunggu {$sisa} detik sebelum meminta kode baru.",
                'tunggu_detik' => $sisa,
            ], 429);
        }

        $terkirim = $this->kirimOtp($user);

        return response()->json([
            'message' => 'Kode baru dikirim ke email.',
            'email_terkirim' => $terkirim,
        ]);
    }

    // Sisa detik sebelum boleh meminta kode baru (0 kalau sudah boleh).
    private function sisaJeda(User $user): int
    {
        if ($user->otp_sent_at === null) {
            return 0;
        }

        return max(0, $user->otp_sent_at->copy()->addSeconds(self::OTP_JEDA_DETIK)->timestamp - now()->timestamp);
    }

    // Membuat kode 6 angka, menyimpannya sebagai hash, lalu mengirimkannya ke email.
    private function kirimOtp(User $user): bool
    {
        $kode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        $user->forceFill([
            'otp_hash' => Hash::make($kode),
            'otp_expires_at' => now()->addMinutes(self::OTP_MENIT),
            'otp_sent_at' => now(),
            'otp_attempts' => 0,
        ])->save();

        try {
            Mail::to($user->email)->send(new OtpVerifikasi($user->nama, $kode, self::OTP_MENIT));

            return true;
        } catch (\Throwable $e) {
            report($e);

            return false;
        }
    }

    private function kunciReset(string $email): string
    {
        return 'reset_sandi:' . sha1(strtolower($email));
    }

    // CREATE: minta kode atur ulang kata sandi (lupa kata sandi)
    public function lupaSandi(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => ['required', 'email']]);
        $email = strtolower($data['email']);

        $kunciJeda = 'reset_jeda:' . sha1($email);

        // Jeda berlaku untuk semua email, terdaftar atau tidak, supaya daftar email tidak bisa ditebak.
        $bolehLagi = Cache::get($kunciJeda);
        if ($bolehLagi !== null && $bolehLagi > now()->timestamp) {
            $sisa = $bolehLagi - now()->timestamp;

            return response()->json([
                'message' => "Tunggu {$sisa} detik sebelum meminta kode baru.",
                'tunggu_detik' => $sisa,
            ], 429);
        }
        Cache::put($kunciJeda, now()->addSeconds(self::RESET_JEDA_DETIK)->timestamp, now()->addSeconds(self::RESET_JEDA_DETIK));

        $umum = response()->json(['message' => 'Jika email terdaftar, kode atur ulang dikirim ke email itu.']);

        $user = User::where('email', $email)->first();

        // Admin diatur lewat server, dan akun yang emailnya belum diverifikasi harus verifikasi dulu.
        if (! $user || $user->is_admin || $user->isNonaktif() || $user->menungguVerifikasi()) {
            return $umum;
        }

        $kode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        Cache::put($this->kunciReset($email), [
            'hash' => Hash::make($kode),
            'salah' => 0,
            'berakhir' => now()->addMinutes(self::RESET_MENIT)->timestamp,
        ], now()->addMinutes(self::RESET_MENIT));

        try {
            Mail::to($user->email)->send(new OtpResetSandi($user->nama, $kode, self::RESET_MENIT));
        } catch (\Throwable $e) {
            report($e);
        }

        return $umum;
    }

    // UPDATE: atur ulang kata sandi dengan kode dari email
    public function aturUlangSandi(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'kode' => ['required', 'digits:6'],
            'password' => ['required', 'string', 'min:6'],
        ]);
        $email = strtolower($data['email']);
        $kunci = $this->kunciReset($email);

        $entri = Cache::get($kunci);
        $user = User::where('email', $email)->first();

        if (! $entri || ! $user || $user->is_admin) {
            return response()->json(['message' => 'Kode salah atau sudah kedaluwarsa.'], 422);
        }

        if ($entri['salah'] >= self::RESET_MAKS_SALAH) {
            return response()->json(['message' => 'Terlalu banyak kode yang salah. Minta kode baru.'], 429);
        }

        if (! Hash::check($data['kode'], $entri['hash'])) {
            $entri['salah']++;
            $sisa = max(1, $entri['berakhir'] - now()->timestamp);
            Cache::put($kunci, $entri, now()->addSeconds($sisa));

            return response()->json(['message' => 'Kode salah.'], 422);
        }

        $user->update(['password' => $data['password']]);

        // semua sesi lama dicabut, jadi harus masuk lagi dengan kata sandi baru
        $user->tokens()->delete();
        Cache::forget($kunci);

        return response()->json(['message' => 'Password berhasil diganti. Silakan masuk.']);
    }

    // READ: lihat profil
    public function profile(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $request->user()->toApiArray(),
        ]);
    }

    // UPDATE: edit profil
    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        $data = $request->validate([
            'nama' => ['required', 'string', 'min:3', 'max:100'],
            'nim' => ['nullable', 'regex:/^[0-9]{6,15}$/', Rule::unique('users', 'nim')->ignore($user->id)],
            // Admin tidak wajib mengisi nomor HP; kalau tidak dikirim, nomor lama dibiarkan.
            'no_hp' => [$user->is_admin ? 'sometimes' : 'required', 'nullable', 'regex:/^[0-9]{9,13}$/'],
        ]);

        $user->update($data);

        return response()->json([
            'message' => 'Profil berhasil diperbarui.',
            'data' => $user->toApiArray(),
        ]);
    }

    // UPDATE: ganti password
    public function changePassword(Request $request): JsonResponse
    {
        $request->validate([
            'current_password' => ['required', 'string'],
            'new_password' => ['required', 'string', 'min:6', 'different:current_password'],
        ]);

        $user = $request->user();

        if (! Hash::check($request->current_password, $user->password)) {
            return response()->json([
                'message' => 'Password lama salah.',
                'errors' => ['current_password' => ['Password lama salah.']],
            ], 422);
        }

        $user->update(['password' => $request->new_password]);

        // token di perangkat lain dicabut, token yang sedang dipakai tetap hidup
        $user->tokens()->where('id', '!=', $user->currentAccessToken()->id)->delete();

        return response()->json(['message' => 'Password berhasil diganti.']);
    }

    // DELETE: hapus akun
    public function destroy(Request $request): JsonResponse
    {
        $request->validate(['password' => ['required', 'string']]);

        $user = $request->user();

        if (! Hash::check($request->password, $user->password)) {
            return response()->json([
                'message' => 'Password salah.',
                'errors' => ['password' => ['Password salah.']],
            ], 422);
        }

        if ($alasan = CekHapusAkun::alasan($user)) {
            return response()->json(['message' => $alasan], 422);
        }

        $user->tokens()->delete();
        $user->delete();

        return response()->json(['message' => 'Akun berhasil dihapus.']);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'Berhasil keluar.']);
    }
}
