<?php

namespace App\Http\Controllers;

use App\Models\Notifikasi;
use App\Models\PengajuanPenyelenggara;
use App\Models\PermintaanKembali;
use App\Services\EmailKeputusan;
use App\Services\PencabutanPenyelenggara;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

// Penyelenggara meminta kembali menjadi mahasiswa biasa. Hanya admin yang memutuskan, dan
// permintaan tidak bisa disetujui selama masih ada event berjalan atau saldo yang belum ditarik.
class PermintaanKembaliController extends Controller
{
    // READ (penyelenggara): hal yang masih menggantung dan permintaan terakhir
    public function saya(Request $request): JsonResponse
    {
        $user = $request->user();
        if (! $user->isPenyelenggara()) {
            return response()->json(['message' => 'Fitur ini hanya untuk penyelenggara.'], 403);
        }

        $hambatan = PencabutanPenyelenggara::hambatan($user);
        $terakhir = PermintaanKembali::where('user_id', $user->id)->latest('id')->first();

        return response()->json([
            'data' => [
                'event_berjalan' => $hambatan['event_berjalan'],
                'saldo' => $hambatan['saldo'],
                'bisa_diajukan' => ! $hambatan['ada'],
                'permintaan' => $terakhir?->toApiArray(),
            ],
        ]);
    }

    // CREATE (penyelenggara): kirim permintaan
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        if (! $user->isPenyelenggara()) {
            return response()->json(['message' => 'Fitur ini hanya untuk penyelenggara.'], 403);
        }

        $data = $request->validate([
            'alasan' => ['required', 'string', 'min:3', 'max:500'],
        ], [
            'alasan.required' => 'Alasan wajib diisi.',
            'alasan.min' => 'Alasan minimal 3 karakter.',
        ]);

        if (PermintaanKembali::where('user_id', $user->id)->where('status', 'menunggu')->exists()) {
            return response()->json(['message' => 'Permintaan Anda masih menunggu persetujuan admin.'], 422);
        }

        $hambatan = PencabutanPenyelenggara::hambatan($user);
        if ($hambatan['ada']) {
            return response()->json(['message' => PencabutanPenyelenggara::pesanPenyelenggara($hambatan)], 422);
        }

        $permintaan = new PermintaanKembali($data);
        $permintaan->user_id = $user->id;
        $permintaan->save();

        Notifikasi::kirimKeAdmin('permintaan_kembali', 'Permintaan kembali menjadi mahasiswa',
            "{$user->nama} meminta kembali menjadi mahasiswa.", ['permintaan_id' => $permintaan->id]);

        return response()->json([
            'message' => 'Permintaan terkirim. Admin akan memeriksanya.',
            'data' => $permintaan->toApiArray(),
        ], 201);
    }

    // UPDATE (admin): setujui, peran penyelenggara dicabut
    public function setujui(Request $request, PermintaanKembali $permintaan): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        if ($permintaan->status !== 'menunggu') {
            return response()->json(['message' => 'Hanya permintaan yang menunggu yang bisa disetujui.'], 422);
        }

        $pemohon = $permintaan->user;

        // Keadaan bisa berubah sejak permintaan dikirim, jadi dicek lagi saat disetujui.
        $hambatan = PencabutanPenyelenggara::hambatan($pemohon);
        if ($hambatan['ada']) {
            return response()->json(['message' => PencabutanPenyelenggara::pesanAdmin($pemohon, $hambatan)], 422);
        }

        DB::transaction(function () use ($permintaan, $pemohon, $request) {
            PencabutanPenyelenggara::cabut($pemohon);

            $permintaan->forceFill([
                'status' => 'disetujui',
                'diputuskan_oleh' => $request->user()->id,
                'diputuskan_at' => now(),
            ])->save();

            PengajuanPenyelenggara::where('user_id', $pemohon->id)->where('status', 'disetujui')->update([
                'status' => 'dicabut',
                'alasan' => 'Atas permintaan penyelenggara: ' . $permintaan->alasan,
                'diputuskan_oleh' => $request->user()->id,
                'diputuskan_at' => now(),
            ]);
        });

        Notifikasi::kirim($pemohon, 'kembali_mahasiswa_disetujui', 'Akun kembali menjadi mahasiswa',
            'Permintaan Anda disetujui. Akun Anda kini menjadi mahasiswa biasa. Masuk kembali untuk melanjutkan.',
            ['permintaan_id' => $permintaan->id]);
        EmailKeputusan::kembaliDisetujui($permintaan);

        return response()->json([
            'message' => $pemohon->nama . ' kembali menjadi mahasiswa biasa.',
            'data' => $permintaan->fresh()->toApiArray(),
        ]);
    }

    // UPDATE (admin): tolak, alasan wajib
    public function tolak(Request $request, PermintaanKembali $permintaan): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate(['alasan' => ['required', 'string', 'min:3', 'max:500']]);

        if ($permintaan->status !== 'menunggu') {
            return response()->json(['message' => 'Hanya permintaan yang menunggu yang bisa ditolak.'], 422);
        }

        $permintaan->forceFill([
            'status' => 'ditolak',
            'alasan_admin' => $data['alasan'],
            'diputuskan_oleh' => $request->user()->id,
            'diputuskan_at' => now(),
        ])->save();

        Notifikasi::kirim($permintaan->user_id, 'kembali_mahasiswa_ditolak', 'Permintaan ditolak',
            "Permintaan Anda untuk kembali menjadi mahasiswa ditolak. Alasan: {$data['alasan']}",
            ['permintaan_id' => $permintaan->id]);
        EmailKeputusan::kembaliDitolak($permintaan, $data['alasan']);

        return response()->json([
            'message' => 'Permintaan ditolak.',
            'data' => $permintaan->fresh()->toApiArray(),
        ]);
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Hanya admin yang boleh melakukan ini.'], 403);
    }
}
