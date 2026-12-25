<?php

namespace App\Http\Controllers;

use App\Models\Event;
use App\Models\Notifikasi;
use App\Models\Registration;
use App\Models\TicketType;
use App\Models\User;
use App\Services\EmailKeputusan;
use App\Services\EmailTiket;
use App\Services\PayKitaService;
use App\Support\Waktu;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Throwable;

class RegistrationController extends Controller
{
    public function __construct(private PayKitaService $paykita)
    {
    }

    // CREATE: mahasiswa mendaftar ke sebuah event
    public function store(Request $request, Event $event): JsonResponse
    {
        $request->validate([
            'metode' => ['nullable', 'in:cash,qris'],
            'jenis_tiket_id' => ['nullable', 'integer'],
        ]);
        $metode = $request->input('metode', 'qris');
        $jenisId = $request->input('jenis_tiket_id');

        // Satu akun hanya mendapat satu tiket per event, jumlah dari klien diabaikan.
        $jumlah = 1;
        $user = $request->user();

        // Akun penyelenggara dan panitia hanya mengurus event, tidak jadi peserta.
        if ($user->isPenyelenggara() || $user->isPanitia()) {
            return response()->json(['message' => 'Akun penyelenggara dan panitia tidak bisa mendaftar event.'], 403);
        }

        if ($event->status !== 'published') {
            return response()->json(['message' => 'Event tidak ditemukan.'], 404);
        }

        if ($event->tanggal->isBefore(Waktu::hariIni())) {
            return response()->json(['message' => 'Pendaftaran event ini sudah ditutup.'], 422);
        }

        // Event dengan jenis tiket: peserta wajib memilih salah satunya.
        if ($event->jenisTiket->isNotEmpty()) {
            if (! $jenisId || ! $event->jenisTiket->contains('id', (int) $jenisId)) {
                return response()->json(['message' => 'Pilih jenis tiket terlebih dahulu.'], 422);
            }
        } else {
            $jenisId = null;
        }

        // Event tim: ketua mendaftar dengan nama tim dan daftar anggota.
        $namaTim = null;
        $anggota = null;

        if ($event->tipeEfektif() === 'tim') {
            $min = $event->min_anggota ?? 1;
            $max = $event->max_anggota ?? 50;

            $tim = $request->validate([
                'nama_tim' => ['required', 'string', 'min:2', 'max:60'],
                'anggota' => ['required', 'array', 'min:' . $min, 'max:' . $max],
                'anggota.*.nama' => ['required', 'string', 'min:2', 'max:80'],
                'anggota.*.keterangan' => ['nullable', 'string', 'max:50'],
            ], [
                'anggota.required' => 'Isi daftar anggota tim.',
                'anggota.min' => "Jumlah anggota minimal {$min} orang.",
                'anggota.max' => "Jumlah anggota maksimal {$max} orang.",
                'anggota.*.nama.required' => 'Nama anggota tidak boleh kosong.',
            ]);

            $namaTim = trim($tim['nama_tim']);
            $anggota = collect($tim['anggota'])
                ->map(fn ($a) => [
                    'nama' => trim($a['nama']),
                    'keterangan' => isset($a['keterangan']) && trim($a['keterangan']) !== '' ? trim($a['keterangan']) : null,
                ])
                ->values()
                ->all();
        }

        // Kuota yang tertahan pesanan kedaluwarsa dikembalikan dulu sebelum sisa kuota dihitung.
        $this->bereskanKedaluwarsa($event->id);

        $hasil = DB::transaction(function () use ($event, $user, $jumlah, $metode, $namaTim, $anggota, $jenisId) {
            $event = Event::whereKey($event->id)->lockForUpdate()->first();

            $sudah = Registration::where('user_id', $user->id)
                ->where('event_id', $event->id)
                ->whereIn('status', Registration::AKTIF)
                ->exists();

            if ($sudah) {
                return ['error' => 'Anda sudah terdaftar di event ini.'];
            }

            if ($event->kuota - $event->kuota_terjual < $jumlah) {
                return ['error' => 'Kuota tidak mencukupi.'];
            }

            $harga = $event->harga;
            $jenis = null;

            if ($jenisId) {
                $jenis = TicketType::where('event_id', $event->id)->whereKey($jenisId)->lockForUpdate()->first();

                if (! $jenis) {
                    return ['error' => 'Jenis tiket tidak ditemukan.'];
                }

                if ($jenis->kuota - $jenis->terjual < $jumlah) {
                    return ['error' => "Tiket {$jenis->nama} sudah habis."];
                }

                $harga = $jenis->harga;
            }

            $total = $harga * $jumlah;
            $gratis = $total === 0;

            // Pembayaran hanya lewat QRIS, supaya setiap tiket lunas benar-benar ada uangnya.
            if (! $gratis && $metode !== 'qris') {
                return ['error' => 'Pembayaran event ini hanya lewat QRIS.'];
            }

            $registration = Registration::create([
                'user_id' => $user->id,
                'event_id' => $event->id,
                'ticket_type_id' => $jenis?->id,
                'nama_jenis' => $jenis?->nama,
                'kode' => 'EVT-' . strtoupper(Str::random(8)),
                'jumlah' => $jumlah,
                'total_harga' => $total,
                'metode' => $gratis ? 'gratis' : $metode,
                'status' => $gratis ? 'lunas' : 'menunggu_pembayaran',
                'nama_tim' => $namaTim,
                'anggota' => $anggota,
            ]);

            $event->increment('kuota_terjual', $jumlah);
            $jenis?->increment('terjual', $jumlah);

            return ['registration' => $registration];
        });

        if (isset($hasil['error'])) {
            return response()->json(['message' => $hasil['error']], 422);
        }

        $registration = $hasil['registration'];

        // Pembayaran QRIS: order dibuat di PayKita setelah pendaftaran tersimpan.
        // Kalau gagal, pendaftaran dibatalkan supaya kuota kembali.
        if ($registration->metode === 'qris') {
            try {
                $order = $this->paykita->buatOrder($registration->total_harga, $registration->kode);
                $registration->update([
                    'paykita_order_id' => $order['id'],
                    'pay_amount' => $order['pay_amount'],
                    'qris' => $order['qris'] ?? null,
                    'checkout_url' => $order['checkout_url'] ?? null,
                    'expires_at' => $order['expires_at'] ?? null,
                ]);
            } catch (Throwable $e) {
                report($e);
                $this->batalkan($registration);

                return response()->json([
                    'message' => 'Pembayaran QRIS sedang tidak tersedia. Coba lagi sebentar.',
                ], 503);
            }
        }

        $registration = $registration->fresh()->load('event.organizer');

        $this->kabariPendaftaran($registration, $user);

        if ($registration->status === 'lunas') {
            EmailTiket::tiket($registration);
        }

        return response()->json([
            'message' => match (true) {
                $registration->status === 'lunas' && $registration->nama_tim !== null => 'Tim berhasil didaftarkan.',
                $registration->status === 'lunas' => 'Pendaftaran berhasil. Tiket Anda sudah aktif.',
                default => 'Pendaftaran berhasil. Selesaikan pembayaran QRIS.',
            },
            'data' => $registration->toApiArray(),
        ], 201);
    }

    // READ: tiket / pendaftaran milik user yang login
    public function mine(Request $request): JsonResponse
    {
        $items = Registration::with('event.organizer')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();

        // Pesanan QRIS yang waktunya habis dicocokkan dengan PayKita supaya statusnya mutakhir.
        $items = $items->map(function (Registration $r) {
            $kedaluwarsa = $r->metode === 'qris'
                && $r->status === 'menunggu_pembayaran'
                && $r->expires_at?->isPast();

            return $kedaluwarsa ? $this->sinkron($r)->load('event.organizer') : $r;
        });

        return response()->json([
            'data' => $items->map->toApiArray()->values(),
        ]);
    }

    // READ: status terbaru satu tiket. Untuk QRIS, status dicocokkan dengan PayKita.
    public function status(Request $request, Registration $registration): JsonResponse
    {
        if ($registration->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Tiket tidak ditemukan.'], 404);
        }

        $registration = $this->sinkron($registration);

        return response()->json([
            'data' => $registration->load('event.organizer')->toApiArray(),
        ]);
    }

    // UPDATE: peserta membatalkan pendaftarannya
    public function cancel(Request $request, Registration $registration): JsonResponse
    {
        if ($registration->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Tiket tidak ditemukan.'], 404);
        }

        // Pembayaran QRIS yang sudah masuk atau sudah habis waktunya dicocokkan dulu dengan PayKita.
        $registration = $this->sinkron($registration);

        $bisaBatal = $registration->status === 'menunggu_pembayaran'
            || ($registration->status === 'lunas' && $registration->metode === 'gratis');

        if (! $bisaBatal) {
            return response()->json(['message' => 'Tiket ini tidak bisa dibatalkan.'], 422);
        }

        if ($registration->metode === 'qris' && $registration->paykita_order_id) {
            try {
                $this->paykita->batalkanOrder($registration->paykita_order_id);
            } catch (Throwable $e) {
                report($e);

                return response()->json(['message' => 'Pembatalan belum bisa diproses. Coba lagi sebentar.'], 422);
            }
        }

        $this->batalkan($registration);

        $registration->loadMissing('event');
        Notifikasi::kirim($registration->event->organizer_id, 'pendaftaran_batal', 'Pendaftaran dibatalkan',
            "{$request->user()->nama} membatalkan pendaftaran di \"{$registration->event->judul}\".",
            ['event_id' => $registration->event_id]);

        return response()->json([
            'message' => 'Pendaftaran dibatalkan.',
            'data' => $registration->fresh()->load('event.organizer')->toApiArray(),
        ]);
    }

    // READ: daftar peserta sebuah event (EO pemilik / admin)
    public function participants(Request $request, Event $event): JsonResponse
    {
        if (! $this->canModify($request->user(), $event)) {
            return $this->forbidden();
        }

        $this->bereskanKedaluwarsa($event->id);

        $items = Registration::with('user')
            ->where('event_id', $event->id)
            ->latest()
            ->get();

        return response()->json([
            'data' => $items->map->toApiArray()->values(),
        ]);
    }

    // UPDATE: EO menandai hadir / batal
    public function updateStatus(Request $request, Registration $registration): JsonResponse
    {
        if (! $this->canModify($request->user(), $registration->event)) {
            return $this->forbidden();
        }

        $data = $request->validate([
            'status' => ['required', 'in:lunas,hadir,dibatalkan'],
        ]);
        $baru = $data['status'];

        // Lunas hanya dari pembayaran QRIS yang benar-benar masuk (dicek ke PayKita), tidak bisa ditandai manual.
        if ($baru === 'lunas') {
            return response()->json([
                'message' => 'Pembayaran hanya dikonfirmasi otomatis setelah QRIS dibayar.',
            ], 422);
        }

        if ($baru === 'dibatalkan') {
            // Pembayaran QRIS dicocokkan dulu dengan PayKita, siapa tahu uangnya baru saja masuk.
            $registration = $this->sinkron($registration);

            // Refund hanya ada untuk event yang dibatalkan, jadi tiket yang sudah dibayar lewat QRIS
            // tidak boleh dibatalkan satu per satu supaya uang peserta tidak tertahan.
            if ($registration->metode === 'qris' && $registration->total_harga > 0
                && in_array($registration->status, ['lunas', 'hadir'], true)) {
                return response()->json([
                    'message' => 'Tiket yang sudah dibayar dengan QRIS tidak dapat dibatalkan.',
                ], 422);
            }
        }

        // Sama seperti scan QR: kehadiran hanya boleh dicatat pada hari event (menurut WIB).
        if ($baru === 'hadir' && $registration->status === 'lunas'
            && $registration->event->tanggal?->toDateString() !== Waktu::hariIni()->toDateString()) {
            $tanggal = Waktu::tanggal($registration->event->tanggal);

            return response()->json([
                'message' => "Check-in hanya dapat dilakukan pada hari event ({$tanggal}).",
            ], 422);
        }

        $boleh = match ($baru) {
            'hadir' => $registration->status === 'lunas',
            'dibatalkan' => $registration->isAktif(),
        };

        if (! $boleh) {
            return response()->json(['message' => 'Perubahan status tidak valid.'], 422);
        }

        if ($baru === 'dibatalkan') {
            if ($registration->metode === 'qris' && $registration->paykita_order_id) {
                try {
                    $this->paykita->batalkanOrder($registration->paykita_order_id);
                } catch (Throwable $e) {
                    report($e);

                    return response()->json(['message' => 'Pembatalan belum bisa diproses. Coba lagi sebentar.'], 422);
                }
            }

            $this->batalkan($registration);
        } else {
            $registration->update(['status' => $baru]);
        }

        $judul = $registration->event->judul;
        $dataEvent = ['event_id' => $registration->event_id, 'registration_id' => $registration->id];
        match ($baru) {
            'hadir' => Notifikasi::kirim($registration->user_id, 'hadir', 'Kehadiran tercatat',
                "Kehadiran Anda di \"{$judul}\" sudah dicatat.", $dataEvent),
            'dibatalkan' => Notifikasi::kirim($registration->user_id, 'pendaftaran_dibatalkan', 'Pendaftaran dibatalkan penyelenggara',
                "Pendaftaran Anda di \"{$judul}\" dibatalkan oleh penyelenggara.", $dataEvent),
        };

        if ($baru === 'dibatalkan') {
            EmailKeputusan::tiketDibatalkan($registration->fresh());
        } elseif ($baru === 'hadir') {
            EmailTiket::hadir($registration->fresh());
        }

        return response()->json([
            'message' => 'Status diperbarui.',
            'data' => $registration->fresh()->load('user')->toApiArray(),
        ]);
    }

    // Pesanan QRIS yang lewat batas waktu baru batal kalau dicocokkan dengan PayKita. Supaya kuotanya
    // tidak tertahan saat pemesan tidak membuka aplikasi lagi, pencocokan juga dijalankan ketika event
    // dilihat atau didaftar. Dibatasi per permintaan, dan satu pesanan paling sering dicek semenit sekali.
    public function bereskanKedaluwarsa(?int $eventId = null): void
    {
        Registration::where('status', 'menunggu_pembayaran')
            ->where('metode', 'qris')
            ->whereNotNull('paykita_order_id')
            ->where('expires_at', '<', now())
            ->when($eventId, fn ($q) => $q->where('event_id', $eventId))
            ->oldest('expires_at')
            ->limit(5)
            ->get()
            ->filter(fn (Registration $r) => Cache::add("cek_kedaluwarsa:{$r->id}", true, 60))
            ->each(fn (Registration $r) => $this->sinkron($r));
    }

    // Pembatalan dikunci per baris supaya kuota tidak dikembalikan dua kali
    // kalau dua permintaan datang bersamaan.
    private function batalkan(Registration $registration): void
    {
        DB::transaction(function () use ($registration) {
            $baris = Registration::whereKey($registration->id)->lockForUpdate()->first();

            if (! $baris || ! $baris->isAktif()) {
                return;
            }

            $baris->update(['status' => 'dibatalkan']);
            $this->kembalikanKuota($baris);
        });
    }

    // Kuota event dan kuota jenis tiketnya (kalau ada) dikembalikan saat pendaftaran batal.
    private function kembalikanKuota(Registration $baris): void
    {
        Event::whereKey($baris->event_id)->decrement('kuota_terjual', $baris->jumlah);

        if ($baris->ticket_type_id) {
            TicketType::whereKey($baris->ticket_type_id)->decrement('terjual', $baris->jumlah);
        }
    }

    // Cocokkan status pesanan QRIS dengan PayKita: paid -> lunas, expired/cancelled -> dibatalkan.
    private function sinkron(Registration $registration): Registration
    {
        if ($registration->status !== 'menunggu_pembayaran'
            || $registration->metode !== 'qris'
            || ! $registration->paykita_order_id) {
            return $registration;
        }

        try {
            $order = $this->paykita->ambilOrder($registration->paykita_order_id);
        } catch (Throwable $e) {
            report($e);

            return $registration;
        }

        $statusOrder = $order['status'] ?? null;

        // Notifikasi hanya dikirim oleh permintaan yang benar-benar mengubah status.
        $berubah = null;

        DB::transaction(function () use ($registration, $statusOrder, &$berubah) {
            $baris = Registration::whereKey($registration->id)->lockForUpdate()->first();

            if (! $baris || $baris->status !== 'menunggu_pembayaran') {
                return;
            }

            if ($statusOrder === 'paid') {
                $baris->update(['status' => 'lunas']);
                $berubah = 'lunas';
            } elseif (in_array($statusOrder, ['expired', 'cancelled'], true)) {
                $baris->update(['status' => 'dibatalkan']);
                $this->kembalikanKuota($baris);
                $berubah = 'dibatalkan';
            }
        });

        if ($berubah !== null) {
            $registration->loadMissing('event');
            $judul = $registration->event->judul;
            $dataEvent = ['event_id' => $registration->event_id, 'registration_id' => $registration->id];

            if ($berubah === 'lunas') {
                Notifikasi::kirim($registration->user_id, 'pembayaran_lunas', 'Pembayaran berhasil',
                    "Tiket Anda untuk \"{$judul}\" sudah aktif.", $dataEvent);
                Notifikasi::kirim($registration->event->organizer_id, 'pembayaran_masuk', 'Pembayaran masuk',
                    "Pembayaran QRIS untuk \"{$judul}\" diterima ({$registration->kode}).", $dataEvent);
                EmailTiket::tiket($registration->fresh());
            } else {
                Notifikasi::kirim($registration->user_id, 'pesanan_kedaluwarsa', 'Pesanan dibatalkan',
                    "Pesanan Anda untuk \"{$judul}\" dibatalkan karena waktu pembayaran habis.", $dataEvent);
            }
        }

        return $registration->fresh();
    }

    // Pendaftaran baru: peserta mendapat konfirmasi, penyelenggara melihat pendaftar baru.
    private function kabariPendaftaran(Registration $registration, User $peserta): void
    {
        $event = $registration->event;
        $dataEvent = ['event_id' => $event->id, 'registration_id' => $registration->id];

        if ($registration->status === 'lunas') {
            Notifikasi::kirim($peserta, 'tiket_aktif', 'Tiket aktif',
                "Anda terdaftar di \"{$event->judul}\". Tunjukkan QR tiket Anda saat masuk.", $dataEvent);
        } else {
            $pesan = "Selesaikan pembayaran QRIS untuk \"{$event->judul}\" sebelum waktunya habis.";
            Notifikasi::kirim($peserta, 'menunggu_pembayaran', 'Menunggu pembayaran', $pesan, $dataEvent);
        }

        Notifikasi::kirim($event->organizer_id, 'pendaftar_baru', 'Pendaftar baru',
            "{$peserta->nama} mendaftar di \"{$event->judul}\".", $dataEvent);
    }

    private function canModify(User $user, Event $event): bool
    {
        if ($user->is_admin) {
            return true;
        }

        return in_array('event_organizer', $user->roles ?? [], true)
            && $event->organizer_id === $user->id;
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Anda tidak punya akses untuk mengelola event ini.'], 403);
    }
}
