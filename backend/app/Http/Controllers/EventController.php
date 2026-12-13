<?php

namespace App\Http\Controllers;

use App\Models\Event;
use App\Models\Kategori;
use App\Models\Notifikasi;
use App\Models\Registration;
use App\Models\User;
use App\Services\PayKitaService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

class EventController extends Controller
{
    // READ: daftar event yang tayang (semua pengguna)
    public function index(Request $request): JsonResponse
    {
        $query = Event::with('organizer')->where('status', 'published')->orderBy('tanggal');

        if ($request->filled('kategori')) {
            $query->where('kategori', $request->kategori);
        }

        if ($request->filled('q')) {
            $query->where('judul', 'like', '%' . $request->q . '%');
        }

        return response()->json([
            'data' => $query->get()->map->toApiArray()->values(),
        ]);
    }

    // READ: detail satu event
    public function show(Event $event): JsonResponse
    {
        if ($event->status !== 'published') {
            return response()->json(['message' => 'Event tidak ditemukan.'], 404);
        }

        return response()->json(['data' => $event->load('organizer')->toApiArray()]);
    }

    // READ: event milik EO yang sedang login (admin melihat semua)
    public function mine(Request $request): JsonResponse
    {
        $user = $request->user();

        if (! $this->canManage($user)) {
            return $this->forbidden();
        }

        $query = Event::with('organizer')->latest();

        if (! $user->is_admin) {
            $query->where('organizer_id', $user->id);
        }

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        return response()->json([
            'data' => $query->get()->map->toApiArray()->values(),
        ]);
    }

    // CREATE
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        if (! $this->canManage($user)) {
            return $this->forbidden();
        }

        $data = $this->validated($request);
        $data['status'] = $this->statusBaru($user, null, $data['status'] ?? null);
        $jenis = $this->ambilJenis($data);

        $event = DB::transaction(function () use ($data, $jenis, $user) {
            $event = new Event($data);
            $event->organizer_id = $user->id;
            $event->save();

            if ($jenis !== null) {
                $this->sinkronJenis($event, $jenis);
            }

            return $event;
        });

        if (! $user->is_admin && $event->status === 'pending') {
            $this->kabariAdminEventMenunggu($event, $user);
        }

        return response()->json([
            'message' => 'Event berhasil dibuat.',
            'data' => $event->refresh()->load('organizer')->toApiArray(),
        ], 201);
    }

    // UPDATE
    public function update(Request $request, Event $event): JsonResponse
    {
        if (! $this->canModify($request->user(), $event)) {
            return $this->forbidden();
        }

        $data = $this->validated($request);
        $statusLama = $event->status;
        $data['status'] = $this->statusBaru($request->user(), $event, $data['status'] ?? null);

        // Diajukan ulang setelah ditolak: alasan lama dihapus.
        if ($data['status'] !== 'rejected') {
            $data['alasan_penolakan'] = null;
        }

        $jenis = $this->ambilJenis($data);

        // Event yang sudah punya jenis tiket: harga dan kuota dihitung dari jenisnya, bukan dari kiriman biasa.
        if ($jenis === null && $event->jenisTiket->isNotEmpty()) {
            unset($data['harga'], $data['kuota']);
        }

        DB::transaction(function () use ($event, $data, $jenis) {
            $event->forceFill($data)->save();

            if ($jenis !== null) {
                $this->sinkronJenis($event, $jenis);
            }
        });

        if (! $request->user()->is_admin) {
            if ($event->status === 'pending' && $statusLama !== 'pending') {
                $this->kabariAdminEventMenunggu($event, $request->user());
            }

            if ($event->status === 'cancelled' && $statusLama !== 'cancelled') {
                $this->kabariPesertaEventBatal($event, null);
            }
        }

        return response()->json([
            'message' => 'Event berhasil diperbarui.',
            'data' => $event->refresh()->load('organizer')->toApiArray(),
        ]);
    }

    // DELETE
    public function destroy(Request $request, Event $event): JsonResponse
    {
        if (! $this->canModify($request->user(), $event)) {
            return $this->forbidden();
        }

        $event->delete();

        return response()->json(['message' => 'Event berhasil dihapus.']);
    }

    // Unggah gambar banner. Hasilnya berupa URL yang dikirim lagi lewat field banner_url saat simpan event.
    public function uploadBanner(Request $request): JsonResponse
    {
        if (! $this->canManage($request->user())) {
            return $this->forbidden();
        }

        $request->validate([
            'banner' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
        ], [
            'banner.image' => 'File harus berupa gambar.',
            'banner.mimes' => 'Format gambar harus JPG, PNG, atau WEBP.',
            'banner.max' => 'Ukuran gambar maksimal 2 MB.',
        ]);

        $path = $request->file('banner')->store('banners', 'public');

        return response()->json([
            'message' => 'Banner berhasil diunggah.',
            'data' => ['banner_url' => url('api/banners/' . basename($path))],
        ], 201);
    }

    // ADMIN: setujui event yang menunggu (atau yang sebelumnya ditolak)
    public function approve(Request $request, Event $event): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        if (! in_array($event->status, ['pending', 'rejected'], true)) {
            return response()->json(['message' => 'Hanya event yang menunggu persetujuan yang bisa disetujui.'], 422);
        }

        $event->forceFill(['status' => 'published', 'alasan_penolakan' => null])->save();

        Notifikasi::kirim($event->organizer_id, 'event_disetujui', 'Event disetujui',
            "\"{$event->judul}\" sudah tayang dan bisa didaftar mahasiswa.", ['event_id' => $event->id]);

        return response()->json([
            'message' => 'Event disetujui dan sudah tampil ke mahasiswa.',
            'data' => $event->load('organizer')->toApiArray(),
        ]);
    }

    // ADMIN: tolak event yang menunggu, alasan wajib diisi
    public function reject(Request $request, Event $event): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate([
            'alasan' => ['required', 'string', 'min:3', 'max:500'],
        ]);

        if ($event->status !== 'pending') {
            return response()->json(['message' => 'Hanya event yang menunggu persetujuan yang bisa ditolak.'], 422);
        }

        $event->forceFill(['status' => 'rejected', 'alasan_penolakan' => $data['alasan']])->save();

        Notifikasi::kirim($event->organizer_id, 'event_ditolak', 'Event ditolak',
            "\"{$event->judul}\" ditolak. Alasan: {$data['alasan']}", ['event_id' => $event->id]);

        return response()->json([
            'message' => 'Event ditolak.',
            'data' => $event->load('organizer')->toApiArray(),
        ]);
    }

    // ADMIN: batalkan event yang sudah terbit, alasan wajib diisi.
    // Event hilang dari daftar mahasiswa dan tidak bisa didaftar lagi. Pesanan yang belum dibayar
    // ikut dibatalkan. Tiket yang sudah dibayar tidak diubah; pengembalian dana diurus penyelenggara.
    public function cancel(Request $request, Event $event): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate([
            'alasan' => ['required', 'string', 'min:3', 'max:500'],
        ]);

        if ($event->status !== 'published') {
            return response()->json(['message' => 'Hanya event yang sudah terbit yang bisa dibatalkan.'], 422);
        }

        $menunggu = Registration::where('event_id', $event->id)->where('status', 'menunggu_pembayaran')->get();

        // Pesanan QRIS yang belum dibayar dibatalkan di PayKita supaya tidak bisa dibayar lagi.
        foreach ($menunggu as $baris) {
            if ($baris->metode === 'qris' && $baris->paykita_order_id) {
                try {
                    app(PayKitaService::class)->batalkanOrder($baris->paykita_order_id);
                } catch (Throwable $e) {
                    report($e);
                }
            }
        }

        // Peserta dicatat sebelum pesanan yang belum dibayar ikut dibatalkan.
        $pesertaIds = Registration::where('event_id', $event->id)
            ->whereIn('status', ['menunggu_pembayaran', 'lunas'])
            ->pluck('user_id');

        DB::transaction(function () use ($event, $data, $menunggu) {
            $event->forceFill([
                'status' => 'cancelled',
                'alasan_pembatalan' => $data['alasan'],
                'dibatalkan_at' => now(),
            ])->save();

            Registration::whereIn('id', $menunggu->pluck('id'))->update(['status' => 'dibatalkan']);
        });

        $sudahBayar = Registration::where('event_id', $event->id)->whereIn('status', ['lunas', 'hadir'])->count();

        Notifikasi::kirim($event->organizer_id, 'event_dibatalkan', 'Event dibatalkan admin',
            "\"{$event->judul}\" dibatalkan. Alasan: {$data['alasan']}", ['event_id' => $event->id]);
        $this->kabariPeserta($pesertaIds, $event, $data['alasan']);

        return response()->json([
            'message' => 'Event dibatalkan.',
            'tiket_sudah_dibayar' => $sudahBayar,
            'data' => $event->load('organizer')->toApiArray(),
        ]);
    }

    // Penyelenggara tidak boleh menerbitkan sendiri: event baru selalu menunggu admin.
    // Event yang sudah tayang tetap tayang saat diedit. Admin bebas menentukan status.
    private function kabariAdminEventMenunggu(Event $event, User $pengaju): void
    {
        Notifikasi::kirimKeAdmin('event_menunggu', 'Event menunggu verifikasi',
            "{$pengaju->nama} mengajukan \"{$event->judul}\".", ['event_id' => $event->id]);
    }

    // Penyelenggara membatalkan event sendiri: peserta yang masih punya tiket aktif diberi tahu.
    private function kabariPesertaEventBatal(Event $event, ?string $alasan): void
    {
        $ids = Registration::where('event_id', $event->id)
            ->whereIn('status', ['menunggu_pembayaran', 'lunas'])
            ->pluck('user_id');

        $this->kabariPeserta($ids, $event, $alasan);
    }

    private function kabariPeserta($userIds, Event $event, ?string $alasan): void
    {
        $pesan = "\"{$event->judul}\" dibatalkan." . ($alasan ? " Alasan: {$alasan}" : '')
            . ' Hubungi penyelenggara untuk pengembalian dana jika sudah membayar.';

        foreach ($userIds->unique() as $id) {
            Notifikasi::kirim($id, 'event_dibatalkan', 'Event dibatalkan', $pesan, ['event_id' => $event->id]);
        }
    }

    private function statusBaru(User $user, ?Event $event, ?string $diminta): string
    {
        if ($user->is_admin) {
            return $diminta ?? $event?->status ?? 'published';
        }

        if ($event && $diminta === 'cancelled') {
            return 'cancelled';
        }

        if ($event?->status === 'published') {
            return 'published';
        }

        $diminta ??= $event?->status === 'draft' ? 'draft' : 'pending';

        return $diminta === 'draft' ? 'draft' : 'pending';
    }

    private function validated(Request $request): array
    {
        $data = $request->validate([
            'judul' => ['required', 'string', 'min:3', 'max:150'],
            'deskripsi' => ['required', 'string'],
            'kategori' => ['required', 'string', function (string $atribut, mixed $nilai, \Closure $gagal) {
                if (! Kategori::cariNama((string) $nilai)) {
                    $gagal('Kategori tidak tersedia.');
                }
            }],
            'banner_url' => ['nullable', 'string', 'max:500'],
            'tanggal' => ['required', 'date'],
            'waktu' => ['nullable', 'string', 'max:50'],
            'lokasi' => ['required', 'string', 'max:150'],
            'alamat' => ['nullable', 'string', 'max:255'],
            'narahubung' => ['nullable', 'string', 'max:100'],
            'narahubung_telepon' => ['nullable', 'string', 'max:20', 'regex:/^[0-9+\-\s]+$/'],
            // Harga dan kuota boleh dikosongkan kalau event memakai jenis tiket (dihitung dari jenisnya).
            'harga' => ['required_without:jenis_tiket', 'nullable', 'integer', 'min:0'],
            'kuota' => ['required_without:jenis_tiket', 'nullable', 'integer', 'min:1'],
            'status' => ['sometimes', 'in:draft,pending,published,rejected,cancelled'],
            'tipe' => ['nullable', 'in:tiket,daftar,tim'],
            'min_anggota' => ['nullable', 'required_if:tipe,tim', 'integer', 'min:1', 'max:50'],
            'max_anggota' => ['nullable', 'required_if:tipe,tim', 'integer', 'min:1', 'max:50', 'gte:min_anggota'],
            'jenis_tiket' => ['sometimes', 'array', 'max:6'],
            'jenis_tiket.*.id' => ['nullable', 'integer'],
            'jenis_tiket.*.nama' => ['required', 'string', 'min:2', 'max:40', 'distinct:ignore_case'],
            'jenis_tiket.*.harga' => ['required', 'integer', 'min:0', 'max:100000000'],
            'jenis_tiket.*.kuota' => ['required', 'integer', 'min:1', 'max:100000'],
            'jenis_tiket.*.keterangan' => ['nullable', 'string', 'max:150'],
        ], [
            'jenis_tiket.max' => 'Jenis tiket maksimal 6 per event.',
            'jenis_tiket.*.nama.required' => 'Nama jenis tiket tidak boleh kosong.',
            'jenis_tiket.*.nama.distinct' => 'Nama jenis tiket tidak boleh sama.',
            'jenis_tiket.*.harga.required' => 'Harga jenis tiket wajib diisi.',
            'jenis_tiket.*.kuota.required' => 'Kuota jenis tiket wajib diisi.',
            'min_anggota.required_if' => 'Isi jumlah anggota minimal untuk event tim.',
            'max_anggota.required_if' => 'Isi jumlah anggota maksimal untuk event tim.',
            'max_anggota.gte' => 'Anggota maksimal tidak boleh lebih kecil dari minimal.',
        ]);

        // Simpan nama kategori persis seperti yang terdaftar (huruf besar/kecilnya).
        $data['kategori'] = Kategori::cariNama($data['kategori'])->nama;

        // Batas anggota hanya berlaku untuk event tim.
        if (($data['tipe'] ?? null) !== 'tim') {
            $data['min_anggota'] = null;
            $data['max_anggota'] = null;
        }

        return $data;
    }

    // Memisahkan daftar jenis tiket dari data event. Hasil null berarti jenis tiket tidak diubah.
    // Kalau ada jenis tiket, harga event = harga termurah dan kuota event = jumlah kuota semua jenis.
    private function ambilJenis(array &$data): ?array
    {
        if (! array_key_exists('jenis_tiket', $data)) {
            return null;
        }

        $jenis = array_values(Arr::pull($data, 'jenis_tiket') ?? []);

        if ($jenis !== [] && ($data['tipe'] ?? null) !== 'tiket') {
            throw ValidationException::withMessages([
                'jenis_tiket' => 'Jenis tiket hanya untuk event bertipe tiket.',
            ]);
        }

        if ($jenis !== []) {
            $data['harga'] = (int) collect($jenis)->min('harga');
            $data['kuota'] = (int) collect($jenis)->sum('kuota');
        }

        return $jenis;
    }

    // Menyamakan jenis tiket di database dengan daftar kiriman penyelenggara:
    // yang punya id diperbarui, yang tidak punya id dibuat, yang tidak dikirim lagi dihapus.
    // Jenis yang sudah terjual tidak boleh dihapus, dan kuotanya tidak boleh di bawah jumlah terjual.
    private function sinkronJenis(Event $event, array $jenis): void
    {
        $ada = $event->jenisTiket()->lockForUpdate()->get()->keyBy('id');

        // Event yang sudah punya pendaftar tanpa jenis tiket tidak bisa dialihkan ke jenis tiket,
        // karena jumlah terjual per jenisnya tidak bisa dihitung.
        if ($ada->isEmpty() && $jenis !== []) {
            $lama = Registration::where('event_id', $event->id)
                ->whereIn('status', Registration::AKTIF)
                ->exists();

            if ($lama) {
                throw ValidationException::withMessages([
                    'jenis_tiket' => 'Event ini sudah punya pendaftar, jadi jenis tiket tidak bisa ditambahkan.',
                ]);
            }
        }

        // Jenis yang tidak dikirim lagi dihapus lebih dulu, supaya namanya bisa dipakai jenis baru.
        $dikirim = collect($jenis)->pluck('id')->filter()->map(fn ($id) => (int) $id)->all();

        foreach ($ada as $id => $baris) {
            if (in_array($id, $dikirim, true)) {
                continue;
            }

            if ($baris->terjual > 0) {
                throw ValidationException::withMessages([
                    'jenis_tiket' => "Jenis tiket {$baris->nama} sudah punya pendaftar dan tidak bisa dihapus.",
                ]);
            }

            $baris->delete();
        }

        foreach ($jenis as $urutan => $j) {
            $baris = isset($j['id']) ? $ada->get($j['id']) : null;

            if (isset($j['id']) && ! $baris) {
                throw ValidationException::withMessages(['jenis_tiket' => 'Jenis tiket tidak ditemukan.']);
            }

            $isi = [
                'nama' => trim($j['nama']),
                'harga' => (int) $j['harga'],
                'kuota' => (int) $j['kuota'],
                'keterangan' => isset($j['keterangan']) && trim($j['keterangan']) !== '' ? trim($j['keterangan']) : null,
                'urutan' => $urutan,
            ];

            if ($baris) {
                if ($isi['kuota'] < $baris->terjual) {
                    throw ValidationException::withMessages([
                        'jenis_tiket' => "Kuota {$baris->nama} tidak boleh di bawah jumlah yang sudah terdaftar ({$baris->terjual}).",
                    ]);
                }

                $baris->update($isi);
            } else {
                $event->jenisTiket()->create($isi + ['terjual' => 0]);
            }
        }

        // Jumlah terjual di event mengikuti jumlah terjual semua jenis.
        if ($jenis !== []) {
            $event->forceFill([
                'kuota_terjual' => (int) $event->jenisTiket()->sum('terjual'),
            ])->save();
        }
    }

    private function canManage(User $user): bool
    {
        return $user->is_admin || in_array('event_organizer', $user->roles ?? [], true);
    }

    private function canModify(User $user, Event $event): bool
    {
        return $user->is_admin || ($this->canManage($user) && $event->organizer_id === $user->id);
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Kamu tidak punya akses untuk mengelola event.'], 403);
    }
}