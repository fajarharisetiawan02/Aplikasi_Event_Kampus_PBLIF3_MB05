<?php

namespace App\Services;

use App\Models\Panitia;
use App\Models\User;
use App\Support\Waktu;

// Akun panitia hanya berguna pada hari event. Mulai sehari setelah tanggal event (menurut WIB), akunnya
// dihapus supaya emailnya bebas dipakai lagi. Dijalankan saat akun ini dibutuhkan (login, daftar panitia,
// daftar pengguna), jadi tidak perlu jadwal otomatis di hosting. Riwayat check-in tetap ada di data peserta.
class PanitiaKadaluarsa
{
    // Mengembalikan jumlah akun yang dihapus.
    public static function hapus(): int
    {
        $idAkun = Panitia::whereHas('event', fn ($q) => $q->whereDate('tanggal', '<', Waktu::hariIni()->toDateString()))
            ->pluck('user_id');

        if ($idAkun->isEmpty()) {
            return 0;
        }

        $jumlah = 0;

        foreach (User::whereIn('id', $idAkun)->get() as $akun) {
            $akun->tokens()->delete();
            $akun->delete(); // baris panitia ikut terhapus (cascade)
            $jumlah++;
        }

        return $jumlah;
    }
}
