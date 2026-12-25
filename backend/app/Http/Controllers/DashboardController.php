<?php

namespace App\Http\Controllers;

use App\Models\Event;
use App\Models\Registration;
use App\Support\Waktu;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    // Tiket dihitung terjual hanya kalau sudah lunas. Status hadir juga lunas.
    private const TERJUAL = ['lunas', 'hadir'];

    private const JUMLAH_EVENT_TERBARU = 3;

    // READ: ringkasan untuk penyelenggara. Admin melihat semua event.
    public function penyelenggara(Request $request): JsonResponse
    {
        $user = $request->user();

        $bolehKelola = $user->is_admin || in_array('event_organizer', $user->roles ?? [], true);
        if (! $bolehKelola) {
            return response()->json(['message' => 'Anda tidak punya akses ke dashboard penyelenggara.'], 403);
        }

        $eventQuery = fn () => Event::query()
            ->when(! $user->is_admin, fn ($q) => $q->where('organizer_id', $user->id));

        $idEvent = $eventQuery()->select('id');
        $pendaftaran = fn () => Registration::query()->whereIn('event_id', $idEvent);

        $terbaru = $eventQuery()->latest()->limit(self::JUMLAH_EVENT_TERBARU)->get();

        // Tiket dan pendapatan per event, hanya untuk event yang ditampilkan.
        $perEvent = Registration::query()
            ->selectRaw('event_id, SUM(jumlah) as tiket, SUM(total_harga) as pendapatan')
            ->whereIn('event_id', $terbaru->pluck('id'))
            ->whereIn('status', self::TERJUAL)
            ->groupBy('event_id')
            ->get()
            ->keyBy('event_id');

        return response()->json([
            'data' => [
                'total_event' => $eventQuery()->count(),
                'event_aktif' => $eventQuery()
                    ->where('status', 'published')
                    ->whereDate('tanggal', '>=', Waktu::hariIni())
                    ->count(),
                'tiket_terjual' => (int) $pendaftaran()->whereIn('status', self::TERJUAL)->sum('jumlah'),
                'peserta_hadir' => (int) $pendaftaran()->where('status', 'hadir')->sum('jumlah'),
                'total_pendapatan' => (int) $pendaftaran()->whereIn('status', self::TERJUAL)->sum('total_harga'),
                'event_menunggu' => $eventQuery()->where('status', 'pending')->count(),
                'event_ditolak' => $eventQuery()->where('status', 'rejected')->count(),
                'pembayaran_belum_selesai' => $pendaftaran()
                    ->where('metode', 'qris')
                    ->where('status', 'menunggu_pembayaran')
                    ->count(),
                'event_terbaru' => $terbaru->map(fn (Event $e) => [
                    'id' => $e->id,
                    'judul' => $e->judul,
                    'tanggal' => $e->tanggal->toDateString(),
                    'lokasi' => $e->lokasi,
                    'banner' => $this->urlBanner($e->getAttribute('banner_url')),
                    'status' => $e->status,
                    'harga' => (int) $e->harga,
                    'kuota' => (int) $e->kuota,
                    'terjual' => (int) ($perEvent[$e->id]->tiket ?? 0),
                    'pendapatan' => (int) ($perEvent[$e->id]->pendapatan ?? 0),
                ])->values(),
            ],
        ]);
    }

    // Banner yang tersimpan relatif (storage/banners/x.jpg) dikirim sebagai URL lewat rute api/banners.
    // URL lengkap dan gambar bawaan aplikasi (assets/...) dikirim apa adanya.
    private function urlBanner(?string $banner): ?string
    {
        if (! $banner) {
            return null;
        }

        if (str_starts_with($banner, 'http') || str_starts_with($banner, 'assets/')) {
            return $banner;
        }

        return url('api/banners/' . basename($banner));
    }
}
