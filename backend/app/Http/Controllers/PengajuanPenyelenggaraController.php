<?php

namespace App\Http\Controllers;

use App\Models\Notifikasi;
use App\Models\Panitia;
use App\Models\PengajuanPenyelenggara;
use App\Models\Registration;
use App\Models\User;
use App\Services\EmailKeputusan;
use App\Services\PencabutanPenyelenggara;
use App\Support\Waktu;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

// Mahasiswa mengajukan diri menjadi penyelenggara (atas nama organisasi), admin menyetujui,
// menolak, atau mencabut. Satu akun, dan setelah disetujui akun hanya dipakai di mode penyelenggara.
class PengajuanPenyelenggaraController extends Controller
{
    // CREATE: mahasiswa mengajukan diri
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        $data = $request->validate([
            'organisasi' => ['required', 'string', 'min:3', 'max:100'],
            'jabatan' => ['required', 'string', 'min:2', 'max:60'],
            'bukti_url' => ['required', 'string', 'max:500'],
        ], [
            'organisasi.min' => 'Nama organisasi minimal 3 karakter.',
            'jabatan.min' => 'Jabatan minimal 2 karakter.',
            'bukti_url.required' => 'Bukti wajib diunggah.',
        ]);

        if ($user->is_admin || $user->isPenyelenggara()) {
            return response()->json(['message' => 'Akun Anda sudah bisa membuat event.'], 422);
        }

        if ($user->isPanitia()) {
            return response()->json(['message' => 'Akun panitia tidak bisa mengajukan diri sebagai penyelenggara.'], 403);
        }

        if ($user->pengajuanPenyelenggara()->where('status', 'menunggu')->exists()) {
            return response()->json(['message' => 'Pengajuan Anda masih menunggu persetujuan admin.'], 422);
        }

        if ($pesan = $this->pesanTiketAktif($user)) {
            return response()->json(['message' => $pesan], 422);
        }

        $pengajuan = new PengajuanPenyelenggara($data);
        $pengajuan->user_id = $user->id;
        $pengajuan->save();

        Notifikasi::kirimKeAdmin('pengajuan_baru', 'Pengajuan penyelenggara baru',
            "{$user->nama} mengajukan diri untuk {$pengajuan->organisasi}.", ['pengajuan_id' => $pengajuan->id]);

        return response()->json([
            'message' => 'Pengajuan terkirim. Admin akan memeriksanya.',
            'data' => $pengajuan->toApiArray(),
        ], 201);
    }

    // CREATE: unggah bukti (foto atau PDF surat tugas atau SK pengurus)
    public function uploadBukti(Request $request): JsonResponse
    {
        $request->validate([
            'bukti' => ['required', 'file', 'mimes:jpg,jpeg,png,webp,pdf', 'max:2048'],
        ], [
            'bukti.file' => 'Bukti harus berupa file.',
            'bukti.mimes' => 'Format bukti harus JPG, PNG, WEBP, atau PDF.',
            'bukti.max' => 'Ukuran bukti maksimal 2 MB.',
        ]);

        $path = $request->file('bukti')->store('bukti-penyelenggara', 'public');

        return response()->json([
            'message' => 'Bukti berhasil diunggah.',
            'data' => ['bukti_url' => url('storage/' . $path)],
        ], 201);
    }

    // READ (admin): daftar pengajuan, bisa difilter menurut status
    public function index(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $query = PengajuanPenyelenggara::with('user')->latest('id');

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        return response()->json([
            'data' => $query->get()->map(fn ($p) => $p->toApiArray(true))->values(),
        ]);
    }

    // UPDATE (admin): setujui, pemohon mendapat role penyelenggara
    public function setujui(Request $request, PengajuanPenyelenggara $pengajuan): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        if ($pengajuan->status !== 'menunggu') {
            return response()->json(['message' => 'Hanya pengajuan yang menunggu yang bisa disetujui.'], 422);
        }

        $pemohon = $pengajuan->user;

        // Tiket bisa saja dibeli setelah pengajuan dikirim, jadi dicek lagi saat disetujui.
        if ($pesan = $this->pesanTiketAktif($pemohon, true)) {
            return response()->json(['message' => $pesan], 422);
        }

        DB::transaction(function () use ($pengajuan, $pemohon, $request) {
            $roles = $pemohon->roles ?? ['user'];
            if (! in_array('event_organizer', $roles, true)) {
                $roles[] = 'event_organizer';
            }
            $pemohon->forceFill(['roles' => array_values($roles)])->save();

            $this->putuskan($pengajuan, 'disetujui', $request->user(), null);
        });

        Notifikasi::kirim($pemohon, 'pengajuan_disetujui', 'Pengajuan disetujui',
            'Akun Anda kini bisa membuat event. Masuk ulang untuk membuka mode penyelenggara.', ['pengajuan_id' => $pengajuan->id]);
        EmailKeputusan::pengajuanDisetujui($pengajuan);

        return response()->json([
            'message' => $pemohon->nama . ' kini menjadi penyelenggara.',
            'data' => $pengajuan->fresh('user')->toApiArray(true),
        ]);
    }

    // UPDATE (admin): tolak, alasan wajib
    public function tolak(Request $request, PengajuanPenyelenggara $pengajuan): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate(['alasan' => ['required', 'string', 'min:3', 'max:500']]);

        if ($pengajuan->status !== 'menunggu') {
            return response()->json(['message' => 'Hanya pengajuan yang menunggu yang bisa ditolak.'], 422);
        }

        $this->putuskan($pengajuan, 'ditolak', $request->user(), $data['alasan']);

        Notifikasi::kirim($pengajuan->user_id, 'pengajuan_ditolak', 'Pengajuan ditolak',
            "Pengajuan penyelenggara Anda ditolak. Alasan: {$data['alasan']}", ['pengajuan_id' => $pengajuan->id]);
        EmailKeputusan::pengajuanDitolak($pengajuan, $data['alasan']);

        return response()->json([
            'message' => 'Pengajuan ditolak.',
            'data' => $pengajuan->fresh('user')->toApiArray(true),
        ]);
    }

    // UPDATE (admin): cabut role penyelenggara. Akun kembali menjadi mahasiswa biasa
    // dan akun panitia dari event miliknya dinonaktifkan.
    public function cabut(Request $request, PengajuanPenyelenggara $pengajuan): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate(['alasan' => ['required', 'string', 'min:3', 'max:500']]);

        if ($pengajuan->status !== 'disetujui') {
            return response()->json(['message' => 'Hanya penyelenggara yang sudah disetujui yang bisa dicabut.'], 422);
        }

        $pemohon = $pengajuan->user;

        // Event yang belum selesai atau saldo yang belum ditarik harus beres dulu.
        $hambatan = PencabutanPenyelenggara::hambatan($pemohon);
        if ($hambatan['ada']) {
            return response()->json(['message' => PencabutanPenyelenggara::pesanAdmin($pemohon, $hambatan)], 422);
        }

        DB::transaction(function () use ($pengajuan, $pemohon, $request, $data) {
            PencabutanPenyelenggara::cabut($pemohon);

            $this->putuskan($pengajuan, 'dicabut', $request->user(), $data['alasan']);
        });

        Notifikasi::kirim($pemohon, 'akses_dicabut', 'Akses penyelenggara dicabut',
            "Akses penyelenggara Anda dicabut. Alasan: {$data['alasan']}", ['pengajuan_id' => $pengajuan->id]);
        EmailKeputusan::aksesDicabut($pengajuan, $data['alasan']);

        return response()->json([
            'message' => $pemohon->nama . ' kembali menjadi mahasiswa biasa.',
            'data' => $pengajuan->fresh('user')->toApiArray(true),
        ]);
    }

    private function putuskan(PengajuanPenyelenggara $pengajuan, string $status, User $admin, ?string $alasan): void
    {
        $pengajuan->forceFill([
            'status' => $status,
            'alasan' => $alasan,
            'diputuskan_oleh' => $admin->id,
            'diputuskan_at' => now(),
        ])->save();
    }

    // Mahasiswa yang masih punya tiket aktif (belum lunas atau lunas untuk event yang belum lewat)
    // belum boleh menjadi penyelenggara, karena akun penyelenggara tidak punya tampilan peserta.
    private function pesanTiketAktif(User $user, bool $untukAdmin = false): ?string
    {
        $tiket = Registration::with('event')
            ->where('user_id', $user->id)
            ->whereIn('status', Registration::AKTIF)
            ->whereHas('event', fn ($q) => $q->whereDate('tanggal', '>=', Waktu::hariIni()))
            ->first();

        if (! $tiket) {
            return null;
        }

        $subjek = $untukAdmin ? $user->nama . ' masih' : 'Anda masih';

        return "$subjek punya tiket untuk event \"{$tiket->event->judul}\" yang belum selesai. "
            . ($untukAdmin
                ? 'Pengajuan bisa disetujui setelah acara itu selesai atau pendaftarannya dibatalkan.'
                : 'Pengajuan bisa dilakukan setelah acaranya selesai atau pendaftaran Anda dibatalkan.');
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Hanya admin yang boleh melakukan ini.'], 403);
    }
}
