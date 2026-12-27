<?php

namespace App\Support;

use Illuminate\Contracts\Mail\Mailable;
use Illuminate\Support\Facades\Mail;
use Throwable;

// Kirim email setelah balasan dikirim ke aplikasi, supaya pengguna tidak menunggu server email.
// Kegagalan kirim hanya dicatat dan tidak membatalkan aksi yang sudah berhasil.
class KirimEmail
{
    public static function nanti(?string $email, Mailable $surat): void
    {
        if (! $email) {
            return;
        }

        // Daftar callback terminate bisa dijalankan lagi pada permintaan berikutnya di proses yang sama
        // (misalnya saat pengujian), jadi tiap email dijaga supaya hanya terkirim sekali.
        $terkirim = false;

        app()->terminating(function () use ($email, $surat, &$terkirim) {
            if ($terkirim) {
                return;
            }

            $terkirim = true;

            try {
                Mail::to($email)->send($surat);
            } catch (Throwable $e) {
                report($e);
            }
        });
    }
}
