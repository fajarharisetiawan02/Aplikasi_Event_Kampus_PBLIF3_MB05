<?php

namespace App\Services;

use App\Models\Event;
use App\Models\Panitia;
use App\Models\PengajuanPenyelenggara;
use App\Models\User;
use App\Support\Waktu;
use Illuminate\Support\Facades\DB;

// Aturan mencabut peran penyelenggara (kembali menjadi mahasiswa biasa).
// Pencabutan ditolak selama masih ada event yang belum selesai atau saldo yang belum ditarik.
class PencabutanPenyelenggara
{
    // Hal yang masih menggantung pada seorang penyelenggara.
    public static function hambatan(User $user): array
    {
        $eventBerjalan = Event::where('organizer_id', $user->id)
            ->whereIn('status', ['published', 'pending'])
            ->whereDate('tanggal', '>=', Waktu::hariIni())
            ->count();

        $saldo = SaldoPenyelenggara::untuk($user);
        $belumDitarik = $saldo['saldo_tersedia'] + $saldo['dalam_proses'];

        $bagian = [];
        if ($eventBerjalan > 0) {
            $bagian[] = "{$eventBerjalan} event yang belum selesai";
        }
        if ($belumDitarik > 0) {
            $bagian[] = 'saldo Rp' . number_format($belumDitarik, 0, ',', '.') . ' yang belum ditarik';
        }

        return [
            'event_berjalan' => $eventBerjalan,
            'saldo' => $belumDitarik,
            'ada' => $bagian !== [],
            'bagian' => $bagian,
        ];
    }

    // Kalimat penolakan untuk admin.
    public static function pesanAdmin(User $user, array $hambatan): string
    {
        return "{$user->nama} masih punya " . implode(' dan ', $hambatan['bagian'])
            . '. Selesaikan dulu sebelum perannya dicabut.';
    }

    // Kalimat penolakan untuk penyelenggara sendiri.
    public static function pesanPenyelenggara(array $hambatan): string
    {
        return 'Anda masih punya ' . implode(' dan ', $hambatan['bagian'])
            . '. Selesaikan dulu sebelum kembali menjadi mahasiswa.';
    }

    // Menjalankan pencabutan: role dilepas, akun panitia dari event miliknya dinonaktifkan,
    // dan sesi login penyelenggara dihapus supaya aplikasinya memuat ulang perannya.
    public static function cabut(User $pemohon): void
    {
        DB::transaction(function () use ($pemohon) {
            $roles = array_values(array_filter($pemohon->roles ?? ['user'], fn ($r) => $r !== 'event_organizer'));
            $pemohon->forceFill(['roles' => $roles ?: ['user']])->save();

            $panitia = Panitia::whereHas('event', fn ($q) => $q->where('organizer_id', $pemohon->id))->get();
            foreach ($panitia as $p) {
                $p->forceFill(['nonaktif_at' => now()])->save();
                $p->user->tokens()->delete();
            }

            $pemohon->tokens()->delete();
        });
    }

    // Pengajuan penyelenggara yang masih berlaku milik pengguna ini (disetujui), bila ada.
    public static function pengajuanAktif(User $user): ?PengajuanPenyelenggara
    {
        return PengajuanPenyelenggara::where('user_id', $user->id)->where('status', 'disetujui')->latest('id')->first();
    }
}
