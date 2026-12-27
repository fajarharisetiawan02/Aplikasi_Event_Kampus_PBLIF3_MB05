<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

// Pencatat lama proses permintaan API, untuk mencari sumber lambat. Aktif hanya bila CATAT_WAKTU=true di .env.
// Yang dicatat hanya metode, alamat, status, dan angka waktu, tanpa isi permintaan atau token.
class CatatWaktu
{
    public function handle(Request $request, Closure $next): Response
    {
        if (! config('app.catat_waktu')) {
            return $next($request);
        }

        $jumlahQuery = 0;
        $waktuQuery = 0.0;

        DB::listen(function ($query) use (&$jumlahQuery, &$waktuQuery) {
            $jumlahQuery++;
            $waktuQuery += $query->time;
        });

        $mulaiAplikasi = defined('LARAVEL_START') ? LARAVEL_START : $request->server('REQUEST_TIME_FLOAT');
        $mulaiPermintaan = microtime(true);

        $response = $next($request);

        $sekarang = microtime(true);

        Log::info('waktu_permintaan', [
            'permintaan' => $request->method().' /'.$request->path(),
            'status' => $response->getStatusCode(),
            'total_ms' => $mulaiAplikasi ? round(($sekarang - $mulaiAplikasi) * 1000) : null,
            'persiapan_ms' => $mulaiAplikasi ? round(($mulaiPermintaan - $mulaiAplikasi) * 1000) : null,
            'proses_ms' => round(($sekarang - $mulaiPermintaan) * 1000),
            'query' => $jumlahQuery,
            'query_ms' => round($waktuQuery),
        ]);

        return $response;
    }
}
