<?php

namespace App\Services;

use App\Models\Penarikan;
use App\Models\Registration;
use App\Models\User;
use App\Support\Waktu;

// Menghitung saldo hasil penjualan tiket milik satu penyelenggara.
// Hanya tiket QRIS yang sudah dibayar (lunas atau hadir) dari event yang terbit yang dihitung.
// Hasil penjualan baru bisa ditarik setelah eventnya selesai (tanggal event sudah lewat);
// sebelum itu dana tertahan.
class SaldoPenyelenggara
{
    private const TERJUAL = ['lunas', 'hadir'];

    public static function untuk(User $user): array
    {
        $penjualan = fn () => Registration::query()
            ->whereIn('status', self::TERJUAL)
            ->where('metode', 'qris')
            ->whereHas('event', fn ($q) => $q->where('organizer_id', $user->id)->where('status', 'published'));

        // Event dianggap selesai mulai hari setelah tanggalnya.
        $selesai = (int) $penjualan()
            ->whereHas('event', fn ($q) => $q->whereDate('tanggal', '<', Waktu::hariIni()))
            ->sum('total_harga');

        $belumSelesai = (int) $penjualan()
            ->whereHas('event', fn ($q) => $q->whereDate('tanggal', '>=', Waktu::hariIni()))
            ->sum('total_harga');

        $persen = min(50.0, max(0.0, (float) config('penarikan.biaya_persen')));
        $potong = fn (int $nilai) => (int) round($nilai * $persen / 100);

        $biaya = $potong($selesai);
        $bersih = $selesai - $biaya;
        $tertahan = $belumSelesai - $potong($belumSelesai);

        $ditarik = fn (array $status) => (int) Penarikan::where('user_id', $user->id)
            ->whereIn('status', $status)
            ->sum('nominal');

        $dalamProses = $ditarik([Penarikan::MENUNGGU, Penarikan::DISETUJUI]);
        $dicairkan = $ditarik([Penarikan::DICAIRKAN]);

        return [
            // Penjualan dari event yang sudah selesai (dasar saldo yang bisa ditarik).
            'pendapatan_kotor' => $selesai,
            'biaya_persen' => $persen,
            'biaya_layanan' => $biaya,
            'pendapatan_bersih' => $bersih,
            // Penjualan event yang belum selesai, belum bisa ditarik.
            'tertahan' => $tertahan,
            'dalam_proses' => $dalamProses,
            'sudah_dicairkan' => $dicairkan,
            'saldo_tersedia' => max(0, $bersih - $dalamProses - $dicairkan),
            'minimum_penarikan' => (int) config('penarikan.minimum'),
            'hari_kerja_cair' => (int) config('penarikan.hari_kerja_cair'),
        ];
    }
}
