<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TicketType extends Model
{
    protected $fillable = ['event_id', 'nama', 'harga', 'kuota', 'terjual', 'keterangan', 'urutan'];

    protected function casts(): array
    {
        return [
            'harga' => 'integer',
            'kuota' => 'integer',
            'terjual' => 'integer',
            'urutan' => 'integer',
        ];
    }

    public function event(): BelongsTo
    {
        return $this->belongsTo(Event::class);
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'nama' => $this->nama,
            'harga' => $this->harga,
            'kuota' => $this->kuota,
            'terjual' => $this->terjual,
            'sisa' => max(0, $this->kuota - $this->terjual),
            'keterangan' => $this->keterangan,
        ];
    }
}
