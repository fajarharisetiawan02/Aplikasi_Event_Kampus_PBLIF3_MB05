<?php

namespace App\Services;

use App\Models\Penarikan;
use App\Models\Refund;
use App\Models\Registration;
use App\Models\User;
use App\Support\Waktu;

// Menghapus akun ikut menghapus event, tiket, refund, dan penarikannya lewat relasi database.
// Akun yang masih menyangkut data orang lain atau uang tidak boleh dihapus.
class CekHapusAkun
{
    // Alasan akun belum bisa dihapus, atau null bila boleh.
    public static function alasan(User $user): ?string
    {
        $eventBerpeserta = Registration::whereHas('event', fn ($q) => $q->where('organizer_id', $user->id))
            ->where(fn ($q) => $q->whereIn('status', Registration::AKTIF)->orWhereHas('refund'))
            ->exists();

        if ($eventBerpeserta) {
            return 'Akun tidak dapat dihapus karena event Anda sudah memiliki peserta.';
        }

        if (Penarikan::where('user_id', $user->id)->whereIn('status', [Penarikan::MENUNGGU, Penarikan::DISETUJUI])->exists()) {
            return 'Akun tidak dapat dihapus karena penarikan dana masih diproses.';
        }

        if (Refund::where('user_id', $user->id)->where('status', Refund::MENUNGGU)->exists()) {
            return 'Akun tidak dapat dihapus karena refund masih diproses.';
        }

        $tiketBerjalan = Registration::where('user_id', $user->id)
            ->whereIn('status', Registration::AKTIF)
            ->whereHas('event', fn ($q) => $q->where('status', '!=', 'cancelled')
                ->whereDate('tanggal', '>=', Waktu::hariIni()->toDateString()))
            ->exists();

        if ($tiketBerjalan) {
            return 'Akun tidak dapat dihapus karena Anda masih memiliki tiket aktif.';
        }

        // Tiket QRIS menjadi bagian saldo penyelenggara, atau masih bisa direfund bila event batal.
        $tiketQris = Registration::where('user_id', $user->id)
            ->where('metode', 'qris')
            ->where('total_harga', '>', 0)
            ->whereIn('status', ['lunas', 'hadir'])
            ->whereDoesntHave('refund', fn ($q) => $q->where('status', Refund::SELESAI))
            ->exists();

        return $tiketQris
            ? 'Akun tidak dapat dihapus karena memiliki riwayat pembayaran QRIS.'
            : null;
    }
}
