<?php

namespace App\Services;

use App\Mail\KehadiranTercatat;
use App\Mail\TiketTerdaftar;
use App\Models\Registration;
use App\Support\KirimEmail;
use Throwable;

// Email tiket dan kehadiran, dikirim setelah balasan ke aplikasi. Kegagalan kirim email tidak boleh
// membatalkan pendaftaran atau check-in, jadi galatnya hanya dicatat.
class EmailTiket
{
    // QR tiket, dikirim saat tiket aktif.
    public static function tiket(Registration $registration): void
    {
        static::kirim($registration, new TiketTerdaftar($registration));
    }

    // Konfirmasi setelah check-in berhasil.
    public static function hadir(Registration $registration): void
    {
        static::kirim($registration, new KehadiranTercatat($registration));
    }

    private static function kirim(Registration $registration, $surat): void
    {
        try {
            $registration->loadMissing('event', 'user');

            if (! $registration->user?->email) {
                return;
            }

            KirimEmail::nanti($registration->user->email, $surat);
        } catch (Throwable $e) {
            report($e);
        }
    }
}
