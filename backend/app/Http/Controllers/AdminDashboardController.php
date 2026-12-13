<?php

namespace App\Http\Controllers;

use App\Models\Event;
use App\Models\Registration;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminDashboardController extends Controller
{
    // Tiket yang sudah dibayar. Yang masih menunggu pembayaran belum dihitung sebagai terjual.
    private const SAH = ['lunas', 'hadir'];

    private const JUMLAH_BULAN = 12;

    // Ringkasan seluruh platform untuk Beranda admin.
    public function index(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return response()->json(['message' => 'Hanya admin yang dapat melihat ringkasan ini.'], 403);
        }

        $sah = Registration::whereIn('status', self::SAH);

        $awal = now()->startOfMonth()->subMonths(self::JUMLAH_BULAN - 1);

        // Satu bulan satu wadah, supaya bulan tanpa penjualan tetap muncul dengan angka 0.
        $tren = [];
        for ($i = 0; $i < self::JUMLAH_BULAN; $i++) {
            $tren[$awal->copy()->addMonths($i)->format('Y-m')] = ['tiket' => 0, 'pendapatan' => 0];
        }

        Registration::whereIn('status', self::SAH)
            ->where('created_at', '>=', $awal)
            ->get(['jumlah', 'total_harga', 'created_at'])
            ->each(function ($r) use (&$tren) {
                $kunci = $r->created_at->format('Y-m');
                if (isset($tren[$kunci])) {
                    $tren[$kunci]['tiket'] += (int) $r->jumlah;
                    $tren[$kunci]['pendapatan'] += (int) $r->total_harga;
                }
            });

        $daftarTren = [];
        foreach ($tren as $bulan => $nilai) {
            $daftarTren[] = ['bulan' => $bulan] + $nilai;
        }

        return response()->json([
            'data' => [
                'tiket_terjual' => (int) (clone $sah)->sum('jumlah'),
                'pendapatan' => (int) (clone $sah)->sum('total_harga'),
                'peserta_hadir' => (int) Registration::where('status', 'hadir')->sum('jumlah'),
                'menunggu_pembayaran' => Registration::where('status', 'menunggu_pembayaran')->count(),
                'event_terbit' => Event::where('status', 'published')->count(),
                'event_menunggu' => Event::where('status', 'pending')->count(),
                'tren' => $daftarTren,
            ],
        ]);
    }
}
