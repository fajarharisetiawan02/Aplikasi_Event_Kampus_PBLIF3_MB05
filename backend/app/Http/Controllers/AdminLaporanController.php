<?php

namespace App\Http\Controllers;

use App\Models\Event;
use App\Models\Registration;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminLaporanController extends Controller
{
    // Tiket yang sudah dibayar. Yang masih menunggu pembayaran belum dihitung sebagai terjual.
    private const SAH = ['lunas', 'hadir'];

    // Laporan rekap per event untuk admin: tiket terjual, peserta hadir, dan pendapatan.
    // Hanya event yang pernah tayang (terbit atau dibatalkan). Penyaringan memakai tanggal acara.
    public function index(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return response()->json(['message' => 'Hanya admin yang dapat melihat laporan.'], 403);
        }

        $data = $request->validate([
            'dari' => ['nullable', 'date_format:Y-m-d'],
            'sampai' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:dari'],
            'kategori' => ['nullable', 'string', 'max:40'],
        ], [
            'sampai.after_or_equal' => 'Tanggal akhir tidak boleh sebelum tanggal awal.',
        ]);

        $events = Event::without('jenisTiket')
            ->with('organizer')
            ->whereIn('status', ['published', 'cancelled'])
            ->when($data['dari'] ?? null, fn ($q, $dari) => $q->whereDate('tanggal', '>=', $dari))
            ->when($data['sampai'] ?? null, fn ($q, $sampai) => $q->whereDate('tanggal', '<=', $sampai))
            ->when($data['kategori'] ?? null, fn ($q, $kategori) => $q->where('kategori', $kategori))
            ->orderByDesc('tanggal')
            ->orderByDesc('id')
            ->get();

        $rekap = Registration::selectRaw('event_id, status, SUM(jumlah) as jml, SUM(total_harga) as total')
            ->whereIn('event_id', $events->pluck('id'))
            ->whereIn('status', self::SAH)
            ->groupBy('event_id', 'status')
            ->get()
            ->groupBy('event_id');

        $baris = $events->map(function (Event $event) use ($rekap) {
            $kelompok = $rekap->get($event->id, collect());

            return [
                'id' => $event->id,
                'judul' => $event->judul,
                'kategori' => $event->kategori,
                'penyelenggara' => $event->organizer?->nama,
                'tanggal' => $event->tanggal?->format('Y-m-d'),
                'status' => $event->status,
                'kuota' => (int) $event->kuota,
                'tiket_terjual' => (int) $kelompok->sum('jml'),
                'hadir' => (int) $kelompok->where('status', 'hadir')->sum('jml'),
                'pendapatan' => (int) $kelompok->sum('total'),
            ];
        })->values();

        return response()->json([
            'data' => [
                'baris' => $baris,
                'total' => [
                    'event' => $baris->count(),
                    'tiket_terjual' => (int) $baris->sum('tiket_terjual'),
                    'hadir' => (int) $baris->sum('hadir'),
                    'pendapatan' => (int) $baris->sum('pendapatan'),
                ],
            ],
        ]);
    }
}
