<?php

namespace App\Http\Controllers;

use App\Models\Notifikasi;
use App\Models\Penarikan;
use App\Models\User;
use App\Services\EmailKeputusan;
use App\Services\SaldoPenyelenggara;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

// Penarikan hasil penjualan tiket. Penyelenggara mengajukan, admin menyetujui lalu mencairkan.
class PenarikanController extends Controller
{
    private const BATAS_DAFTAR = 100;

    // READ (penyelenggara): saldo dan riwayat penarikan milik sendiri
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        if (! $user->isPenyelenggara()) {
            return $this->forbidden('Hanya penyelenggara yang punya saldo penjualan.');
        }

        $riwayat = Penarikan::where('user_id', $user->id)
            ->latest('id')
            ->limit(self::BATAS_DAFTAR)
            ->get()
            ->map(fn (Penarikan $p) => $p->toApiArray())
            ->values();

        return response()->json([
            'data' => [
                'saldo' => SaldoPenyelenggara::untuk($user),
                'riwayat' => $riwayat,
            ],
        ]);
    }

    // CREATE (penyelenggara): ajukan penarikan
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        if (! $user->isPenyelenggara()) {
            return $this->forbidden('Hanya penyelenggara yang dapat mengajukan penarikan.');
        }

        $minimum = (int) config('penarikan.minimum');

        $data = $request->validate([
            'nominal' => ['required', 'integer', 'min:' . $minimum],
            'bank' => ['required', 'string', 'min:2', 'max:40'],
            'nomor_rekening' => ['required', 'string', 'regex:/^[0-9]{5,25}$/'],
            'atas_nama' => ['required', 'string', 'min:2', 'max:80'],
        ], [
            'nominal.min' => 'Nominal penarikan minimal Rp' . $this->rupiah($minimum) . '.',
            'nominal.integer' => 'Nominal penarikan harus berupa angka.',
            'nomor_rekening.regex' => 'Nomor rekening hanya boleh angka (5 sampai 25 digit).',
        ]);

        // Saldo dihitung ulang di dalam transaksi dengan mengunci baris pengguna,
        // supaya dua pengajuan bersamaan tidak bisa sama-sama lolos melewati saldo.
        $penarikan = DB::transaction(function () use ($user, $data) {
            User::whereKey($user->id)->lockForUpdate()->first();

            $saldo = SaldoPenyelenggara::untuk($user);
            $tersedia = $saldo['saldo_tersedia'];
            if ($data['nominal'] > $tersedia) {
                $pesan = 'Saldo tidak cukup. Saldo yang bisa ditarik Rp' . $this->rupiah($tersedia) . '.';
                if ($saldo['tertahan'] > 0) {
                    $pesan .= ' Rp' . $this->rupiah($saldo['tertahan']) . ' masih tertahan sampai eventnya selesai.';
                }

                throw ValidationException::withMessages(['nominal' => $pesan]);
            }

            return Penarikan::create([
                'user_id' => $user->id,
                'nominal' => $data['nominal'],
                'bank' => trim($data['bank']),
                'nomor_rekening' => $data['nomor_rekening'],
                'atas_nama' => trim($data['atas_nama']),
                'status' => Penarikan::MENUNGGU,
            ]);
        });

        Notifikasi::kirimKeAdmin('penarikan_baru', 'Pengajuan penarikan baru',
            $user->nama . ' mengajukan penarikan Rp' . $this->rupiah($penarikan->nominal) . '.',
            ['penarikan_id' => $penarikan->id]);

        return response()->json([
            'message' => 'Pengajuan penarikan dikirim. Menunggu persetujuan admin.',
            'data' => $penarikan->toApiArray(),
            'saldo' => SaldoPenyelenggara::untuk($user),
        ], 201);
    }

    // UPDATE (penyelenggara): batalkan pengajuan yang belum diproses
    public function batal(Request $request, Penarikan $penarikan): JsonResponse
    {
        $user = $request->user();
        if ($penarikan->user_id !== $user->id) {
            return $this->forbidden('Pengajuan ini bukan milik Anda.');
        }

        $berubah = Penarikan::whereKey($penarikan->id)
            ->where('status', Penarikan::MENUNGGU)
            ->update(['status' => Penarikan::DIBATALKAN, 'updated_at' => now()]);

        if ($berubah === 0) {
            return response()->json(['message' => 'Pengajuan yang sudah diproses tidak bisa dibatalkan.'], 409);
        }

        return response()->json([
            'message' => 'Pengajuan penarikan dibatalkan.',
            'data' => $penarikan->fresh()->toApiArray(),
            'saldo' => SaldoPenyelenggara::untuk($user),
        ]);
    }

    // READ (admin): semua pengajuan, bisa disaring per status
    public function indexAdmin(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden('Hanya admin yang dapat melihat pengajuan penarikan.');
        }

        $data = $request->validate([
            'status' => ['nullable', 'in:' . implode(',', [
                Penarikan::MENUNGGU, Penarikan::DISETUJUI, Penarikan::DITOLAK, Penarikan::DICAIRKAN, Penarikan::DIBATALKAN,
            ])],
        ]);

        $daftar = Penarikan::with('user')
            ->when($data['status'] ?? null, fn ($q, $status) => $q->where('status', $status))
            ->latest('id')
            ->limit(self::BATAS_DAFTAR)
            ->get()
            ->map(fn (Penarikan $p) => $p->toApiArray(true))
            ->values();

        $jumlah = Penarikan::selectRaw('status, COUNT(*) as jml, SUM(nominal) as total')
            ->groupBy('status')
            ->get()
            ->keyBy('status');

        $hitung = fn (string $s) => (int) ($jumlah[$s]->jml ?? 0);
        $total = fn (string $s) => (int) ($jumlah[$s]->total ?? 0);

        // Pengajuan yang belum dicairkan padahal sudah melewati tenggat hari kerjanya.
        $terlambat = Penarikan::whereIn('status', [Penarikan::MENUNGGU, Penarikan::DISETUJUI])
            ->get()
            ->filter(fn (Penarikan $p) => $p->terlambat())
            ->count();

        return response()->json([
            'data' => [
                'ringkasan' => [
                    'menunggu' => $hitung(Penarikan::MENUNGGU),
                    'disetujui' => $hitung(Penarikan::DISETUJUI),
                    'dicairkan' => $hitung(Penarikan::DICAIRKAN),
                    'ditolak' => $hitung(Penarikan::DITOLAK),
                    'terlambat' => $terlambat,
                    'nominal_menunggu' => $total(Penarikan::MENUNGGU),
                    'nominal_disetujui' => $total(Penarikan::DISETUJUI),
                    'nominal_dicairkan' => $total(Penarikan::DICAIRKAN),
                ],
                'baris' => $daftar,
            ],
        ]);
    }

    // UPDATE (admin): setujui pengajuan yang menunggu
    public function setujui(Request $request, Penarikan $penarikan): JsonResponse
    {
        return $this->proses($request, $penarikan, Penarikan::MENUNGGU, Penarikan::DISETUJUI,
            'penarikan_disetujui', 'Penarikan disetujui',
            fn (Penarikan $p) => 'Penarikan Rp' . $this->rupiah($p->nominal) . ' disetujui dan segera ditransfer admin.');
    }

    // UPDATE (admin): tolak pengajuan yang menunggu, wajib dengan alasan
    public function tolak(Request $request, Penarikan $penarikan): JsonResponse
    {
        $request->validate(['catatan' => ['required', 'string', 'min:3', 'max:200']], [
            'catatan.required' => 'Alasan penolakan wajib diisi.',
            'catatan.min' => 'Alasan penolakan terlalu pendek.',
        ]);

        return $this->proses($request, $penarikan, Penarikan::MENUNGGU, Penarikan::DITOLAK,
            'penarikan_ditolak', 'Penarikan ditolak',
            fn (Penarikan $p) => 'Penarikan Rp' . $this->rupiah($p->nominal) . ' ditolak: ' . $p->catatan_admin);
    }

    // UPDATE (admin): tandai sudah ditransfer, hanya dari status disetujui
    public function cairkan(Request $request, Penarikan $penarikan): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden('Hanya admin yang dapat memproses penarikan.');
        }

        // Nomor referensi atau kode transaksi dari bukti transfer, sebagai catatan bahwa uangnya benar-benar dikirim.
        $request->validate([
            'referensi' => ['required', 'string', 'min:3', 'max:60'],
        ], [
            'referensi.required' => 'Isi nomor referensi atau kode transaksi dari bukti transfer.',
            'referensi.min' => 'Nomor referensi minimal 3 karakter.',
            'referensi.max' => 'Nomor referensi maksimal 60 karakter.',
        ]);

        return $this->proses($request, $penarikan, Penarikan::DISETUJUI, Penarikan::DICAIRKAN,
            'penarikan_dicairkan', 'Penarikan dicairkan',
            fn (Penarikan $p) => 'Dana Rp' . $this->rupiah($p->nominal) . ' sudah ditransfer ke ' . $p->bank . ' ' . $p->nomor_rekening . '.');
    }

    // Perpindahan status memakai update bersyarat, jadi pengajuan yang sama tidak bisa diproses dua kali
    // walaupun dua admin menekan tombol hampir bersamaan.
    private function proses(Request $request, Penarikan $penarikan, string $dari, string $ke, string $jenis, string $judul, callable $pesan): JsonResponse
    {
        $admin = $request->user();
        if (! $admin->is_admin) {
            return $this->forbidden('Hanya admin yang dapat memproses penarikan.');
        }

        $sekarang = now();
        $ubah = [
            'status' => $ke,
            'diproses_oleh' => $admin->id,
            'diproses_at' => $sekarang,
            'updated_at' => $sekarang,
        ];

        if ($request->filled('catatan')) {
            $ubah['catatan_admin'] = trim((string) $request->input('catatan'));
        }
        if ($ke === Penarikan::DICAIRKAN) {
            $ubah['dicairkan_at'] = $sekarang;
            $ubah['referensi_transfer'] = trim((string) $request->input('referensi'));
        }

        $berubah = Penarikan::whereKey($penarikan->id)->where('status', $dari)->update($ubah);

        if ($berubah === 0) {
            return response()->json([
                'message' => 'Pengajuan ini sudah diproses atau statusnya berubah. Muat ulang daftar.',
            ], 409);
        }

        $penarikan->refresh()->load('user');

        Notifikasi::kirim($penarikan->user_id, $jenis, $judul, $pesan($penarikan), ['penarikan_id' => $penarikan->id]);

        match ($ke) {
            Penarikan::DISETUJUI => EmailKeputusan::penarikanDisetujui($penarikan),
            Penarikan::DITOLAK => EmailKeputusan::penarikanDitolak($penarikan),
            Penarikan::DICAIRKAN => EmailKeputusan::penarikanDicairkan($penarikan),
            default => null,
        };

        return response()->json([
            'message' => $judul . '.',
            'data' => $penarikan->toApiArray(true),
        ]);
    }

    private function rupiah(int $angka): string
    {
        return number_format($angka, 0, ',', '.');
    }

    private function forbidden(string $pesan): JsonResponse
    {
        return response()->json(['message' => $pesan], 403);
    }
}
