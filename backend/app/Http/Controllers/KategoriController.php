<?php

namespace App\Http\Controllers;

use App\Models\Event;
use App\Models\Kategori;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

// Daftar kategori event dibaca semua pengguna; hanya admin yang boleh mengubahnya.
class KategoriController extends Controller
{
    // READ (publik): kategori untuk beranda, jelajah, dan form event
    public function index(): JsonResponse
    {
        $data = Kategori::orderBy('urutan')->orderBy('id')->get()
            ->map(fn (Kategori $k) => $k->toApiArray())->values();

        return response()->json(['data' => $data]);
    }

    // READ (admin): kategori beserta jumlah event yang memakainya
    public function indexAdmin(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $jumlah = Event::selectRaw('kategori, COUNT(*) as total')->groupBy('kategori')->pluck('total', 'kategori');

        $data = Kategori::orderBy('urutan')->orderBy('id')->get()
            ->map(fn (Kategori $k) => $k->toApiArray((int) ($jumlah[$k->nama] ?? 0)))->values();

        return response()->json(['data' => $data]);
    }

    // CREATE (admin)
    public function store(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $this->validated($request);
        $this->pastikanNamaBelumAda($data['nama']);

        $kategori = Kategori::create($data + ['urutan' => ((int) Kategori::max('urutan')) + 1]);

        return response()->json([
            'message' => 'Kategori ' . $kategori->nama . ' ditambahkan.',
            'data' => $kategori->toApiArray(0),
        ], 201);
    }

    // UPDATE (admin): ganti nama atau ikon. Event yang memakai nama lama ikut diganti.
    public function update(Request $request, Kategori $kategori): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $this->validated($request);
        $namaLama = $kategori->nama;

        if (mb_strtolower($data['nama']) !== mb_strtolower($namaLama)) {
            $this->pastikanNamaBelumAda($data['nama'], $kategori->id);
        }

        DB::transaction(function () use ($kategori, $data, $namaLama) {
            if ($data['nama'] !== $namaLama) {
                // Event lama yang belum punya tipe menentukannya dari nama kategori (musik dan seni = tiket).
                // Tipenya dikunci dulu supaya tidak berubah ketika namanya diganti.
                Event::where('kategori', $namaLama)->whereNull('tipe')->get()
                    ->each(fn (Event $e) => $e->forceFill(['tipe' => $e->tipeEfektif()])->save());

                Event::where('kategori', $namaLama)->update(['kategori' => $data['nama']]);
            }

            $kategori->update($data);
        });

        return response()->json([
            'message' => 'Kategori ' . $kategori->nama . ' diperbarui.',
            'data' => $kategori->fresh()->toApiArray(Event::where('kategori', $kategori->nama)->count()),
        ]);
    }

    // DELETE (admin): hanya kategori yang tidak dipakai event mana pun, dan minimal satu kategori tersisa
    public function destroy(Request $request, Kategori $kategori): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $dipakai = Event::where('kategori', $kategori->nama)->count();

        if ($dipakai > 0) {
            return response()->json([
                'message' => 'Kategori ' . $kategori->nama . ' dipakai ' . $dipakai . ' event, jadi belum bisa dihapus. Pindahkan event itu ke kategori lain dulu.',
            ], 422);
        }

        if (Kategori::count() <= 1) {
            return response()->json(['message' => 'Minimal harus ada satu kategori.'], 422);
        }

        $kategori->delete();

        return response()->json(['message' => 'Kategori ' . $kategori->nama . ' dihapus.']);
    }

    private function validated(Request $request): array
    {
        $data = $request->validate([
            'nama' => ['required', 'string', 'min:2', 'max:40'],
            'ikon' => ['required', Rule::in(Kategori::IKON)],
        ], [
            'nama.required' => 'Nama kategori tidak boleh kosong.',
            'nama.min' => 'Nama kategori minimal 2 karakter.',
            'nama.max' => 'Nama kategori maksimal 40 karakter.',
            'ikon.required' => 'Pilih ikon kategori.',
            'ikon.in' => 'Ikon tidak tersedia.',
        ]);

        $data['nama'] = preg_replace('/\s+/', ' ', trim($data['nama']));

        return $data;
    }

    private function pastikanNamaBelumAda(string $nama, ?int $kecuali = null): void
    {
        $ada = Kategori::cariNama($nama);

        if ($ada && $ada->id !== $kecuali) {
            throw ValidationException::withMessages(['nama' => 'Kategori ' . $ada->nama . ' sudah ada.']);
        }
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Hanya admin yang boleh melakukan ini.'], 403);
    }
}
