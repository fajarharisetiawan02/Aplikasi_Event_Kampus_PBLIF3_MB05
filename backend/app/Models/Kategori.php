<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

// Kategori event (Musik, Seminar, dan seterusnya) yang dikelola admin.
class Kategori extends Model
{
    protected $table = 'kategori_event';

    protected $fillable = ['nama', 'ikon', 'urutan'];

    // Kunci ikon yang boleh dipilih admin. Aplikasi mengubah kunci ini menjadi ikon Material.
    public const IKON = [
        'music_note', 'sports_soccer', 'school', 'palette', 'computer',
        'theater_comedy', 'restaurant', 'volunteer_activism', 'business_center', 'science',
        'camera_alt', 'mic', 'menu_book', 'groups', 'emoji_events', 'favorite', 'category',
    ];

    // Nama kategori yang tersimpan, dicocokkan tanpa membedakan huruf besar atau kecil.
    public static function cariNama(string $nama): ?self
    {
        return self::whereRaw('LOWER(nama) = ?', [mb_strtolower(trim($nama))])->first();
    }

    public function toApiArray(?int $jumlahEvent = null): array
    {
        $data = [
            'id' => $this->id,
            'nama' => $this->nama,
            'ikon' => $this->ikon,
        ];

        if ($jumlahEvent !== null) {
            $data['jumlah_event'] = $jumlahEvent;
        }

        return $data;
    }
}
