<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\PanitiaKadaluarsa;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

// Admin melihat daftar akun dan mengaktifkan atau menonaktifkannya.
class AdminPenggunaController extends Controller
{
    // READ (admin): semua akun yang emailnya sudah terverifikasi
    public function index(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        PanitiaKadaluarsa::hapus();

        $pengguna = User::whereNull('otp_hash')->orderBy('id')->get();

        return response()->json([
            'data' => $pengguna->map(fn (User $u) => $u->toAdminArray())->values(),
        ]);
    }

    // UPDATE (admin): aktifkan atau nonaktifkan akun. Akun yang dinonaktifkan langsung keluar
    // dari semua perangkat dan tidak bisa masuk lagi sampai diaktifkan.
    public function ubahAktif(Request $request, User $pengguna): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $request->validate(['aktif' => ['required', 'boolean']]);
        $aktif = $request->boolean('aktif');

        if ($pengguna->menungguVerifikasi()) {
            return response()->json(['message' => 'Akun ini belum memverifikasi emailnya.'], 422);
        }

        if ($pengguna->is_admin) {
            return response()->json(['message' => 'Akun admin tidak bisa dinonaktifkan.'], 422);
        }

        DB::transaction(function () use ($pengguna, $aktif) {
            $pengguna->forceFill(['nonaktif_at' => $aktif ? null : now()])->save();

            if (! $aktif) {
                $pengguna->tokens()->delete();
            }
        });

        return response()->json([
            'message' => $aktif
                ? $pengguna->nama . ' diaktifkan kembali.'
                : $pengguna->nama . ' dinonaktifkan.',
            'data' => $pengguna->fresh()->toAdminArray(),
        ]);
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Hanya admin yang boleh melakukan ini.'], 403);
    }
}
