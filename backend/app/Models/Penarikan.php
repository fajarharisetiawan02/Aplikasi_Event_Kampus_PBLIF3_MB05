<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use App\Support\HariKerja;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

// Pengajuan penarikan hasil penjualan tiket oleh penyelenggara.
class Penarikan extends Model
{
    protected $table = 'penarikan';

    public const MENUNGGU = 'menunggu';
    public const DISETUJUI = 'disetujui';
    public const DITOLAK = 'ditolak';
    public const DICAIRKAN = 'dicairkan';
    public const DIBATALKAN = 'dibatalkan';

    // Status yang masih mengurangi saldo penyelenggara. Yang ditolak atau dibatalkan mengembalikan saldo.
    public const MENGURANGI_SALDO = [self::MENUNGGU, self::DISETUJUI, self::DICAIRKAN];

    protected $fillable = [
        'user_id', 'nominal', 'bank', 'nomor_rekening', 'atas_nama', 'status',
        'catatan_admin', 'referensi_transfer', 'diproses_oleh', 'diproses_at', 'dicairkan_at',
    ];

    protected function casts(): array
    {
        return [
            'nominal' => 'integer',
            'diproses_at' => 'datetime',
            'dicairkan_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function pemroses(): BelongsTo
    {
        return $this->belongsTo(User::class, 'diproses_oleh');
    }

    // Batas pencairan: paling lambat sekian hari kerja sejak pengajuan dibuat.
    public function tenggatCair(): ?CarbonImmutable
    {
        if ($this->created_at === null) {
            return null;
        }

        return HariKerja::tambah($this->created_at, (int) config('penarikan.hari_kerja_cair'));
    }

    // Pengajuan yang belum dicairkan dan sudah melewati tenggat (sampai akhir hari tenggat).
    public function terlambat(): bool
    {
        if (! in_array($this->status, [self::MENUNGGU, self::DISETUJUI], true)) {
            return false;
        }

        $tenggat = $this->tenggatCair();

        return $tenggat !== null && now()->greaterThan($tenggat->endOfDay());
    }

    public function toApiArray(bool $denganPenyelenggara = false): array
    {
        $data = [
            'id' => $this->id,
            'nominal' => $this->nominal,
            'bank' => $this->bank,
            'nomor_rekening' => $this->nomor_rekening,
            'atas_nama' => $this->atas_nama,
            'status' => $this->status,
            'catatan_admin' => $this->catatan_admin,
            'referensi' => $this->referensi_transfer,
            'dibuat' => $this->created_at?->toIso8601String(),
            'diproses' => $this->diproses_at?->toIso8601String(),
            'dicairkan' => $this->dicairkan_at?->toIso8601String(),
            'tenggat' => $this->tenggatCair()?->toDateString(),
            'terlambat' => $this->terlambat(),
        ];

        if ($denganPenyelenggara && $this->relationLoaded('user')) {
            $data['penyelenggara'] = [
                'id' => $this->user->id,
                'nama' => $this->user->nama,
                'email' => $this->user->email,
                'no_hp' => $this->user->no_hp,
            ];
        }

        return $data;
    }
}
