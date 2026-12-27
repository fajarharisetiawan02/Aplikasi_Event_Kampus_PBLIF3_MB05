<?php

namespace App\Http\Controllers;

use App\Models\Notifikasi;
use App\Models\Refund;
use App\Models\Registration;
use App\Services\EmailKeputusan;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

// Refund tiket QRIS dari event yang dibatalkan. Peserta mengajukan, admin mentransfer manual
// lalu mencatat referensi transfernya (alurnya sama dengan penarikan).
class RefundController extends Controller
{
    private const BATAS_DAFTAR = 200;

    // CREATE (peserta): ajukan refund untuk satu tiket
    public function store(Request $request, Registration $registration): JsonResponse
    {
        if ($registration->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Tiket tidak ditemukan.'], 404);
        }

        $data = $request->validate([
            'bank' => ['required', 'string', 'min:2', 'max:40'],
            'nomor_rekening' => ['required', 'string', 'regex:/^[0-9]{5,25}$/'],
            'atas_nama' => ['required', 'string', 'min:2', 'max:80'],
        ], [
            'nomor_rekening.regex' => 'Nomor rekening hanya boleh angka (5 sampai 25 digit).',
        ]);

        $registration->load('event');

        if ($registration->event->status !== 'cancelled') {
            return response()->json(['message' => 'Refund hanya tersedia untuk event yang dibatalkan.'], 422);
        }

        if ($registration->metode !== 'qris') {
            return response()->json(['message' => 'Tiket ini tidak dibayar lewat QRIS, jadi tidak bisa direfund.'], 422);
        }

        if ($registration->status !== 'lunas') {
            return response()->json(['message' => 'Hanya tiket yang sudah dibayar yang bisa di-refund.'], 422);
        }

        try {
            $refund = DB::transaction(function () use ($registration, $data) {
                Registration::whereKey($registration->id)->lockForUpdate()->first();

                if (Refund::where('registration_id', $registration->id)->exists()) {
                    return null;
                }

                $baru = new Refund($data);
                $baru->registration_id = $registration->id;
                $baru->user_id = $registration->user_id;
                $baru->event_id = $registration->event_id;
                $baru->nominal = $registration->nominalRefund();
                $baru->save();

                return $baru;
            });
        } catch (UniqueConstraintViolationException) {
            $refund = null;
        }

        if ($refund === null) {
            return response()->json(['message' => 'Refund untuk tiket ini sudah diajukan.'], 422);
        }

        Notifikasi::kirimKeAdmin('refund_baru', 'Pengajuan refund baru',
            "{$request->user()->nama} mengajukan refund Rp" . $this->rupiah($refund->nominal)
            . " untuk \"{$registration->event->judul}\".", ['refund_id' => $refund->id]);

        return response()->json([
            'message' => 'Pengajuan refund terkirim. Admin akan memprosesnya.',
            'data' => $refund->toApiArray(),
        ], 201);
    }

    // READ (admin): daftar pengajuan refund, bisa difilter menurut status
    public function index(Request $request): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $query = Refund::with(['user', 'event', 'registration'])->latest('id')->limit(self::BATAS_DAFTAR);

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        return response()->json([
            'data' => $query->get()->map(fn (Refund $r) => $r->toApiArray(true))->values(),
        ]);
    }

    // UPDATE (admin): refund sudah ditransfer, referensi transfer wajib dicatat
    public function selesai(Request $request, Refund $refund): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate([
            'referensi_transfer' => ['required', 'string', 'min:3', 'max:60'],
        ], [
            'referensi_transfer.required' => 'Referensi transfer wajib diisi.',
            'referensi_transfer.min' => 'Referensi transfer minimal 3 karakter.',
        ]);

        if ($refund->status !== Refund::MENUNGGU) {
            return response()->json(['message' => 'Hanya pengajuan yang menunggu yang bisa diselesaikan.'], 422);
        }

        $this->putuskan($refund, Refund::SELESAI, $request->user(), ['referensi_transfer' => $data['referensi_transfer']]);

        Notifikasi::kirim($refund->user_id, 'refund_selesai', 'Refund selesai',
            'Refund Rp' . $this->rupiah($refund->nominal) . " untuk \"{$refund->event->judul}\" sudah ditransfer ke rekening Anda.",
            ['refund_id' => $refund->id, 'event_id' => $refund->event_id]);
        EmailKeputusan::refundSelesai($refund);

        return response()->json([
            'message' => 'Refund ditandai selesai.',
            'data' => $refund->fresh(['user', 'event', 'registration'])->toApiArray(true),
        ]);
    }

    // UPDATE (admin): tolak, alasan wajib
    public function tolak(Request $request, Refund $refund): JsonResponse
    {
        if (! $request->user()->is_admin) {
            return $this->forbidden();
        }

        $data = $request->validate(['alasan' => ['required', 'string', 'min:3', 'max:500']]);

        if ($refund->status !== Refund::MENUNGGU) {
            return response()->json(['message' => 'Hanya pengajuan yang menunggu yang bisa ditolak.'], 422);
        }

        $this->putuskan($refund, Refund::DITOLAK, $request->user(), ['catatan_admin' => $data['alasan']]);

        Notifikasi::kirim($refund->user_id, 'refund_ditolak', 'Refund ditolak',
            "Pengajuan refund untuk \"{$refund->event->judul}\" ditolak. Alasan: {$data['alasan']}",
            ['refund_id' => $refund->id, 'event_id' => $refund->event_id]);
        EmailKeputusan::refundDitolak($refund, $data['alasan']);

        return response()->json([
            'message' => 'Refund ditolak.',
            'data' => $refund->fresh(['user', 'event', 'registration'])->toApiArray(true),
        ]);
    }

    private function putuskan(Refund $refund, string $status, $admin, array $tambahan): void
    {
        $refund->forceFill(array_merge($tambahan, [
            'status' => $status,
            'diproses_oleh' => $admin->id,
            'diproses_at' => now(),
        ]))->save();
        $refund->loadMissing('event');
    }

    private function rupiah(int $nilai): string
    {
        return number_format($nilai, 0, ',', '.');
    }

    private function forbidden(): JsonResponse
    {
        return response()->json(['message' => 'Hanya admin yang boleh melakukan ini.'], 403);
    }
}
