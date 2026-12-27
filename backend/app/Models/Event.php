<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

class Event extends Model
{
    // Jenis tiket selalu ikut dimuat, supaya setiap respons event membawa daftar jenisnya.
    protected $with = ['jenisTiket'];

    protected $fillable = [
        'judul', 'deskripsi', 'kategori', 'banner_url',
        'tanggal', 'waktu', 'lokasi', 'alamat', 'narahubung', 'narahubung_telepon',
        'harga', 'kuota', 'status', 'tipe', 'min_anggota', 'max_anggota',
    ];

    protected function casts(): array
    {
        return [
            'tanggal' => 'date:Y-m-d',
            'harga' => 'integer',
            'kuota' => 'integer',
            'kuota_terjual' => 'integer',
            'min_anggota' => 'integer',
            'max_anggota' => 'integer',
        ];
    }

    public function organizer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'organizer_id');
    }

    public function panitia(): HasMany
    {
        return $this->hasMany(Panitia::class);
    }

    // Jenis tiket (Reguler, VIP, ...). Kosong berarti event memakai satu harga dan satu kuota seperti biasa.
    public function jenisTiket(): HasMany
    {
        return $this->hasMany(TicketType::class)->orderBy('urutan')->orderBy('id');
    }

    // Banner hasil unggah disimpan sebagai path relatif (storage/banners/...), supaya
    // tidak ikut berubah kalau alamat server berganti. URL/asset lain disimpan apa adanya.
    public function setBannerUrlAttribute(?string $value): void
    {
        if ($value !== null && str_contains($value, '/storage/banners/')) {
            $value = 'storage/banners/' . Str::after($value, '/storage/banners/');
        } elseif ($value !== null && str_contains($value, '/api/banners/')) {
            $value = 'storage/banners/' . Str::after($value, '/api/banners/');
        }

        $this->attributes['banner_url'] = $value;
    }

    private function bannerLengkap(): ?string
    {
        // Banner unggahan dilayani lewat rute API supaya mendapat header CORS (dibutuhkan Flutter web).
        if ($this->banner_url && str_starts_with($this->banner_url, 'storage/banners/')) {
            return url('api/banners/' . basename($this->banner_url));
        }

        if ($this->banner_url && str_starts_with($this->banner_url, 'storage/')) {
            return url($this->banner_url);
        }

        return $this->banner_url;
    }

    // Event lama belum punya tipe: musik dan seni dianggap tiket, sisanya pendaftaran biasa.
    public function tipeEfektif(): string
    {
        return $this->tipe ?? (in_array($this->kategori, ['Musik', 'Seni'], true) ? 'tiket' : 'daftar');
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'judul' => $this->judul,
            'deskripsi' => $this->deskripsi,
            'kategori' => $this->kategori,
            'banner_url' => $this->bannerLengkap(),
            'tanggal' => $this->tanggal?->format('Y-m-d'),
            'waktu' => $this->waktu,
            'lokasi' => $this->lokasi,
            'alamat' => $this->alamat,
            'narahubung' => $this->narahubung,
            'narahubung_telepon' => $this->narahubung_telepon,
            // Kalau event punya jenis tiket: harga = harga termurah, kuota = jumlah semua jenis.
            'harga' => $this->harga,
            'kuota' => $this->kuota,
            'kuota_terjual' => $this->kuota_terjual,
            'tipe' => $this->tipeEfektif(),
            'min_anggota' => $this->min_anggota,
            'max_anggota' => $this->max_anggota,
            'status' => $this->status,
            'alasan_penolakan' => $this->alasan_penolakan,
            'alasan_pembatalan' => $this->alasan_pembatalan,
            'dibatalkan_at' => $this->dibatalkan_at ? \Illuminate\Support\Carbon::parse($this->dibatalkan_at)->toIso8601String() : null,
            'jenis_tiket' => $this->jenisTiket->map->toApiArray()->values(),
            'organizer' => [
                'id' => $this->organizer_id,
                'nama' => $this->organizer?->nama,
            ],
        ];
    }
}
