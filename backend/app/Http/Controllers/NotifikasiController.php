<?php

namespace App\Http\Controllers;

use App\Models\Notifikasi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

// Notifikasi milik pengguna yang sedang login (mahasiswa, penyelenggara, atau admin).
class NotifikasiController extends Controller
{
    // READ: daftar notifikasi terbaru, bisa disaring yang belum dibaca saja
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $request->validate([
            'belum_dibaca' => ['nullable', 'boolean'],
            'sebelum_id' => ['nullable', 'integer', 'min:1'],
        ]);

        $query = Notifikasi::where('user_id', $user->id)->orderByDesc('id');

        if ($request->boolean('belum_dibaca')) {
            $query->whereNull('dibaca_at');
        }

        if ($request->filled('sebelum_id')) {
            $query->where('id', '<', (int) $request->query('sebelum_id'));
        }

        $items = $query->limit(30)->get();

        return response()->json([
            'data' => $items->map->toApiArray()->values(),
            'belum_dibaca' => $this->jumlahBelumDibaca($user->id),
            'ada_lagi' => $items->count() === 30,
        ]);
    }

    // READ: hanya jumlah yang belum dibaca, ringan untuk badge lonceng
    public function jumlah(Request $request): JsonResponse
    {
        return response()->json(['belum_dibaca' => $this->jumlahBelumDibaca($request->user()->id)]);
    }

    // UPDATE: tandai satu notifikasi sudah dibaca
    public function baca(Request $request, int $notifikasi): JsonResponse
    {
        $item = $this->milikSaya($request, $notifikasi);

        if ($item->dibaca_at === null) {
            $item->forceFill(['dibaca_at' => now()])->save();
        }

        return response()->json([
            'data' => $item->toApiArray(),
            'belum_dibaca' => $this->jumlahBelumDibaca($request->user()->id),
        ]);
    }

    // UPDATE: tandai semua sudah dibaca
    public function bacaSemua(Request $request): JsonResponse
    {
        Notifikasi::where('user_id', $request->user()->id)
            ->whereNull('dibaca_at')
            ->update(['dibaca_at' => now()]);

        return response()->json(['message' => 'Semua notifikasi sudah dibaca.', 'belum_dibaca' => 0]);
    }

    // DELETE: hapus satu notifikasi
    public function destroy(Request $request, int $notifikasi): JsonResponse
    {
        $this->milikSaya($request, $notifikasi)->delete();

        return response()->json([
            'message' => 'Notifikasi dihapus.',
            'belum_dibaca' => $this->jumlahBelumDibaca($request->user()->id),
        ]);
    }

    // DELETE: bersihkan semua notifikasi yang sudah dibaca
    public function hapusDibaca(Request $request): JsonResponse
    {
        Notifikasi::where('user_id', $request->user()->id)->whereNotNull('dibaca_at')->delete();

        return response()->json(['message' => 'Notifikasi yang sudah dibaca dibersihkan.']);
    }

    private function milikSaya(Request $request, int $id): Notifikasi
    {
        // Notifikasi pengguna lain dijawab 404, bukan 403, supaya keberadaannya tidak bocor.
        return Notifikasi::where('user_id', $request->user()->id)->findOrFail($id);
    }

    private function jumlahBelumDibaca(int $userId): int
    {
        return Notifikasi::where('user_id', $userId)->whereNull('dibaca_at')->count();
    }
}
