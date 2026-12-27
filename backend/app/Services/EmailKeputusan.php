<?php

namespace App\Services;

use App\Mail\KeputusanAdmin;
use App\Models\Event;
use App\Models\PengajuanPenyelenggara;
use App\Models\Penarikan;
use App\Models\PermintaanKembali;
use App\Models\Refund;
use App\Models\Registration;
use App\Models\User;
use App\Support\KirimEmail;
use App\Support\Waktu;

// Email hasil keputusan admin ke pemohon, dikirim setelah balasan ke aplikasi. Kegagalan kirim email
// tidak boleh membatalkan keputusan admin, jadi galatnya hanya dicatat. Notifikasi di aplikasi tetap dikirim.
class EmailKeputusan
{
    public static function eventDisetujui(Event $event): void
    {
        $event->loadMissing('organizer');

        static::kirim($event->organizer?->email, new KeputusanAdmin(
            'Event disetujui: ' . $event->judul,
            $event->organizer?->nama ?? 'Penyelenggara',
            $event->judul,
            true,
            'Event Anda sudah tayang dan bisa didaftar mahasiswa.',
            rincian: static::rincianEvent($event),
        ));
    }

    public static function eventDitolak(Event $event, string $alasan): void
    {
        $event->loadMissing('organizer');

        static::kirim($event->organizer?->email, new KeputusanAdmin(
            'Event ditolak: ' . $event->judul,
            $event->organizer?->nama ?? 'Penyelenggara',
            $event->judul,
            false,
            'Event Anda belum bisa tayang. Anda dapat memperbaikinya lalu mengajukan ulang.',
            $alasan,
            rincian: static::rincianEvent($event),
        ));
    }

    public static function pengajuanDisetujui(PengajuanPenyelenggara $pengajuan): void
    {
        $pengajuan->loadMissing('user');

        static::kirim($pengajuan->user?->email, new KeputusanAdmin(
            'Pengajuan penyelenggara disetujui',
            $pengajuan->user?->nama ?? 'Pengguna',
            $pengajuan->organisasi,
            true,
            'Akun Anda kini bisa membuat event. Masuk ulang ke aplikasi untuk membuka mode penyelenggara.',
            rincian: [['Tanggal keputusan', Waktu::tanggalWib(now())]],
        ));
    }

    public static function pengajuanDitolak(PengajuanPenyelenggara $pengajuan, string $alasan): void
    {
        $pengajuan->loadMissing('user');

        static::kirim($pengajuan->user?->email, new KeputusanAdmin(
            'Pengajuan penyelenggara ditolak',
            $pengajuan->user?->nama ?? 'Pengguna',
            $pengajuan->organisasi,
            false,
            'Pengajuan Anda belum dapat disetujui. Anda dapat mengajukan lagi setelah memperbaikinya.',
            $alasan,
            rincian: [['Tanggal keputusan', Waktu::tanggalWib(now())]],
        ));
    }

    // Event dibatalkan (oleh admin atau penyelenggara): setiap peserta aktif mendapat satu email.
    public static function eventDibatalkan(Event $event, iterable $userIds, ?string $alasan): void
    {
        $isi = 'Event ini dibatalkan. Jika Anda sudah membayar, ajukan refund dari halaman tiket di aplikasi.';

        $ids = collect($userIds)->unique()->values();

        foreach (User::whereIn('id', $ids)->get() as $user) {
            static::kirim($user->email, new KeputusanAdmin(
                'Event dibatalkan: ' . $event->judul,
                $user->nama,
                $event->judul,
                false,
                $isi,
                $alasan,
                'Dibatalkan',
                static::rincianEvent($event),
            ));
        }
    }

    // Tanggal, jam, atau lokasi event diubah: peserta mendapat jadwal yang baru.
    public static function jadwalBerubah(Event $event, iterable $userIds): void
    {
        $rincian = static::rincianEvent($event);

        if ($event->alamat) {
            $rincian[] = ['Alamat', $event->alamat];
        }

        foreach (User::whereIn('id', collect($userIds)->unique()->values())->get() as $user) {
            static::kirim($user->email, new KeputusanAdmin(
                'Jadwal event berubah: ' . $event->judul,
                $user->nama,
                $event->judul,
                true,
                'Jadwal atau lokasi event ini diubah. Tiket Anda tetap berlaku. Berikut data yang terbaru.',
                null,
                'Diperbarui',
                $rincian,
            ));
        }
    }

    // Tiket satu peserta dibatalkan penyelenggara, sementara event tetap berjalan.
    public static function tiketDibatalkan(Registration $registration): void
    {
        $registration->loadMissing('user', 'event');

        static::kirim($registration->user?->email, new KeputusanAdmin(
            'Tiket dibatalkan: ' . $registration->event->judul,
            $registration->user?->nama ?? 'Pengguna',
            $registration->event->judul,
            false,
            'Tiket Anda dibatalkan oleh penyelenggara, sehingga QR tiket tidak berlaku lagi.',
            null,
            'Dibatalkan',
            [['Kode tiket', $registration->kode, true], ...static::rincianEvent($registration->event)],
        ));
    }

    public static function refundSelesai(Refund $refund): void
    {
        $refund->loadMissing('user', 'event');

        static::kirim($refund->user?->email, new KeputusanAdmin(
            'Refund selesai: ' . $refund->event?->judul,
            $refund->user?->nama ?? 'Pengguna',
            $refund->event?->judul ?? 'Refund tiket',
            true,
            'Refund Rp' . number_format((int) $refund->nominal, 0, ',', '.') . ' sudah ditransfer ke rekening Anda.',
            null,
            'Refund selesai',
            static::rincianRefund($refund),
        ));
    }

    public static function refundDitolak(Refund $refund, string $alasan): void
    {
        $refund->loadMissing('user', 'event');

        static::kirim($refund->user?->email, new KeputusanAdmin(
            'Refund ditolak: ' . $refund->event?->judul,
            $refund->user?->nama ?? 'Pengguna',
            $refund->event?->judul ?? 'Refund tiket',
            false,
            'Pengajuan refund Anda belum dapat diproses.',
            $alasan,
            rincian: static::rincianRefund($refund),
        ));
    }

    public static function penarikanDisetujui(Penarikan $penarikan): void
    {
        $penarikan->loadMissing('user');

        static::kirim($penarikan->user?->email, new KeputusanAdmin(
            'Penarikan disetujui: Rp' . static::rupiah($penarikan->nominal),
            $penarikan->user?->nama ?? 'Penyelenggara',
            'Penarikan Rp' . static::rupiah($penarikan->nominal),
            true,
            "Pengajuan penarikan Anda disetujui dan akan segera ditransfer admin ke {$penarikan->bank} atas nama {$penarikan->atas_nama}.",
            null,
            'Disetujui',
            static::rincianPenarikan($penarikan),
        ));
    }

    public static function penarikanDitolak(Penarikan $penarikan): void
    {
        $penarikan->loadMissing('user');

        static::kirim($penarikan->user?->email, new KeputusanAdmin(
            'Penarikan ditolak: Rp' . static::rupiah($penarikan->nominal),
            $penarikan->user?->nama ?? 'Penyelenggara',
            'Penarikan Rp' . static::rupiah($penarikan->nominal),
            false,
            'Pengajuan penarikan Anda belum dapat diproses. Saldo Anda tidak berkurang, jadi bisa diajukan lagi.',
            $penarikan->catatan_admin,
            rincian: static::rincianPenarikan($penarikan),
        ));
    }

    // Nomor rekening hanya ditampilkan 4 angka terakhir, supaya aman bila email dibaca orang lain.
    public static function penarikanDicairkan(Penarikan $penarikan): void
    {
        $penarikan->loadMissing('user');

        $akhir = substr((string) $penarikan->nomor_rekening, -4);
        $referensi = $penarikan->referensi_transfer ? " Nomor referensi transfer: {$penarikan->referensi_transfer}." : '';

        static::kirim($penarikan->user?->email, new KeputusanAdmin(
            'Penarikan dicairkan: Rp' . static::rupiah($penarikan->nominal),
            $penarikan->user?->nama ?? 'Penyelenggara',
            'Penarikan Rp' . static::rupiah($penarikan->nominal),
            true,
            "Dana sudah ditransfer ke {$penarikan->bank} atas nama {$penarikan->atas_nama}, rekening berakhiran {$akhir}.{$referensi}",
            null,
            'Dicairkan',
            static::rincianPenarikan($penarikan),
        ));
    }

    public static function aksesDicabut(PengajuanPenyelenggara $pengajuan, string $alasan): void
    {
        $pengajuan->loadMissing('user');

        static::kirim($pengajuan->user?->email, new KeputusanAdmin(
            'Akses penyelenggara dicabut',
            $pengajuan->user?->nama ?? 'Pengguna',
            $pengajuan->organisasi,
            false,
            'Akses penyelenggara Anda dicabut dan akun Anda kembali menjadi mahasiswa biasa. Anda dapat mengajukan lagi dari halaman Profil.',
            $alasan,
            'Dicabut',
            [['Tanggal keputusan', Waktu::tanggalWib(now())]],
        ));
    }

    public static function kembaliDisetujui(PermintaanKembali $permintaan): void
    {
        $permintaan->loadMissing('user');

        static::kirim($permintaan->user?->email, new KeputusanAdmin(
            'Kembali ke mahasiswa disetujui',
            $permintaan->user?->nama ?? 'Pengguna',
            'Kembali menjadi mahasiswa',
            true,
            'Akun Anda kini menjadi mahasiswa biasa. Masuk kembali ke aplikasi untuk melanjutkan.',
            rincian: static::rincianPermintaan($permintaan),
        ));
    }

    public static function kembaliDitolak(PermintaanKembali $permintaan, string $alasan): void
    {
        $permintaan->loadMissing('user');

        static::kirim($permintaan->user?->email, new KeputusanAdmin(
            'Kembali ke mahasiswa ditolak',
            $permintaan->user?->nama ?? 'Pengguna',
            'Kembali menjadi mahasiswa',
            false,
            'Permintaan Anda belum dapat disetujui. Akun Anda tetap sebagai penyelenggara.',
            $alasan,
            rincian: static::rincianPermintaan($permintaan),
        ));
    }

    private static function rincianEvent(Event $event): array
    {
        return [
            ['Tanggal', Waktu::jadwal($event)],
            ['Lokasi', $event->lokasi],
        ];
    }

    private static function rincianPermintaan(PermintaanKembali $permintaan): array
    {
        return [
            ['Tanggal pengajuan', Waktu::tanggalWib($permintaan->created_at)],
            ['Tanggal keputusan', Waktu::tanggalWib($permintaan->diputuskan_at)],
        ];
    }

    private static function rincianRefund(Refund $refund): array
    {
        $baris = [
            ['Nominal', 'Rp' . static::rupiah((int) $refund->nominal)],
            ['Rekening tujuan', $refund->bank . ', berakhiran ' . substr((string) $refund->nomor_rekening, -4)],
            ['Tanggal pengajuan', Waktu::tanggalWib($refund->created_at)],
            ['Tanggal diproses', Waktu::tanggalWib($refund->diproses_at)],
        ];

        if ($refund->referensi_transfer) {
            $baris[] = ['Referensi transfer', $refund->referensi_transfer, true];
        }

        return $baris;
    }

    private static function rincianPenarikan(Penarikan $penarikan): array
    {
        return [
            ['Nominal', 'Rp' . static::rupiah((int) $penarikan->nominal)],
            ['Rekening tujuan', $penarikan->bank . ', berakhiran ' . substr((string) $penarikan->nomor_rekening, -4)],
            ['Tanggal pengajuan', Waktu::tanggalWib($penarikan->created_at)],
            ['Tanggal diproses', Waktu::tanggalWib($penarikan->diproses_at)],
        ];
    }

    private static function rupiah(int $angka): string
    {
        return number_format($angka, 0, ',', '.');
    }

    private static function kirim(?string $email, KeputusanAdmin $surat): void
    {
        KirimEmail::nanti($email, $surat);
    }
}
