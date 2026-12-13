<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Throwable;

// Notifikasi dalam aplikasi. Dibuat oleh sistem saat ada kejadian penting (event disetujui, tiket lunas, dan sebagainya).
class Notifikasi extends Model
{
    protected $table = 'notifikasi';

    protected $fillable = ['user_id', 'jenis', 'judul', 'pesan', 'data', 'dibaca_at'];

    protected function casts(): array
    {
        return [
            'data' => 'array',
            'dibaca_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    // Kirim ke satu pengguna. Kegagalan notifikasi tidak boleh membatalkan proses utamanya,
    // jadi galat hanya dicatat.
    public static function kirim(User|int|null $tujuan, string $jenis, string $judul, string $pesan, array $data = []): void
    {
        if ($tujuan === null) {
            return;
        }

        try {
            static::create([
                'user_id' => $tujuan instanceof User ? $tujuan->id : $tujuan,
                'jenis' => $jenis,
                'judul' => $judul,
                'pesan' => mb_substr($pesan, 0, 300),
                'data' => $data ?: null,
            ]);
        } catch (Throwable $e) {
            report($e);
        }
    }

    // Kirim ke semua admin.
    public static function kirimKeAdmin(string $jenis, string $judul, string $pesan, array $data = []): void
    {
        try {
            User::where('is_admin', true)->pluck('id')->each(
                fn ($id) => static::kirim($id, $jenis, $judul, $pesan, $data)
            );
        } catch (Throwable $e) {
            report($e);
        }
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'jenis' => $this->jenis,
            'judul' => $this->judul,
            'pesan' => $this->pesan,
            'data' => $this->data ?? (object) [],
            'dibaca' => $this->dibaca_at !== null,
            'dibuat' => $this->created_at?->toIso8601String(),
        ];
    }
}
