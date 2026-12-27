<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

// Permintaan penyelenggara untuk kembali menjadi mahasiswa biasa.
class PermintaanKembali extends Model
{
    protected $table = 'permintaan_kembali';

    protected $fillable = ['user_id', 'alasan'];

    protected $attributes = ['status' => 'menunggu'];

    protected function casts(): array
    {
        return ['diputuskan_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'alasan' => $this->alasan,
            'status' => $this->status,
            'alasan_admin' => $this->alasan_admin,
            'diajukan' => $this->created_at?->toIso8601String(),
            'diputuskan' => $this->diputuskan_at?->toIso8601String(),
        ];
    }
}
