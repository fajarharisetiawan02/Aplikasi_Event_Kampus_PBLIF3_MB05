<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

// Pengajuan refund tiket QRIS dari event yang dibatalkan.
class Refund extends Model
{
    protected $table = 'refund';

    public const MENUNGGU = 'menunggu';
    public const SELESAI = 'selesai';
    public const DITOLAK = 'ditolak';

    protected $fillable = ['registration_id', 'user_id', 'event_id', 'nominal', 'bank', 'nomor_rekening', 'atas_nama'];

    protected $attributes = ['status' => self::MENUNGGU];

    protected function casts(): array
    {
        return [
            'nominal' => 'integer',
            'diproses_at' => 'datetime',
        ];
    }

    public function registration(): BelongsTo
    {
        return $this->belongsTo(Registration::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function event(): BelongsTo
    {
        return $this->belongsTo(Event::class);
    }

    public function toApiArray(bool $untukAdmin = false): array
    {
        $data = [
            'id' => $this->id,
            'registration_id' => $this->registration_id,
            'nominal' => $this->nominal,
            'bank' => $this->bank,
            'nomor_rekening' => $this->nomor_rekening,
            'atas_nama' => $this->atas_nama,
            'status' => $this->status,
            'catatan_admin' => $this->catatan_admin,
            'referensi_transfer' => $this->referensi_transfer,
            'diajukan' => $this->created_at?->toIso8601String(),
            'diproses' => $this->diproses_at?->toIso8601String(),
        ];

        if ($untukAdmin) {
            $data['peserta'] = [
                'id' => $this->user_id,
                'nama' => $this->user?->nama,
                'email' => $this->user?->email,
            ];
            $data['event'] = [
                'id' => $this->event_id,
                'judul' => $this->event?->judul,
            ];
            $data['kode'] = $this->registration?->kode;
        }

        return $data;
    }
}
