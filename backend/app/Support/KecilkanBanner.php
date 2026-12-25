<?php

namespace App\Support;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

// Kecilkan banner saat diunggah (lebar maksimal 1280 px, JPEG kualitas 80) supaya cepat dimuat di aplikasi.
// Kalau pustaka gambar tidak ada, gambar terlalu besar untuk diproses, atau hasilnya tidak lebih kecil,
// file asli disimpan apa adanya, jadi unggahan tidak pernah gagal karena ini.
class KecilkanBanner
{
    private const LEBAR_MAKS = 1280;
    private const KUALITAS = 80;
    private const PIKSEL_MAKS = 16000000;

    // Mengembalikan path di disk "public", misalnya "banners/abc.jpg".
    public static function simpan(UploadedFile $file): string
    {
        try {
            $hasil = static::proses($file);
        } catch (Throwable $e) {
            report($e);
            $hasil = null;
        }

        if ($hasil === null) {
            return $file->store('banners', 'public');
        }

        $path = 'banners/'.Str::random(40).'.jpg';
        Storage::disk('public')->put($path, $hasil);

        return $path;
    }

    // Isi JPEG hasil kecilan, atau null bila file asli sebaiknya dipakai.
    private static function proses(UploadedFile $file): ?string
    {
        if (! function_exists('imagecreatefromstring') || ! function_exists('imagejpeg')) {
            return null;
        }

        $lokasi = $file->getRealPath();
        $ukuran = @getimagesize($lokasi);

        if (! $ukuran || ($ukuran[0] * $ukuran[1]) > self::PIKSEL_MAKS) {
            return null;
        }

        $gambar = @imagecreatefromstring((string) file_get_contents($lokasi));

        if (! $gambar) {
            return null;
        }

        // Foto dari kamera HP sering disimpan miring lewat data EXIF; putar dulu supaya tidak terbalik.
        if (($ukuran[2] ?? null) === IMAGETYPE_JPEG && function_exists('exif_read_data')) {
            $putar = match (@exif_read_data($lokasi)['Orientation'] ?? 1) {
                3 => 180,
                6 => -90,
                8 => 90,
                default => 0,
            };

            if ($putar !== 0 && ($diputar = imagerotate($gambar, $putar, 0))) {
                $gambar = $diputar;
            }
        }

        if (imagesx($gambar) > self::LEBAR_MAKS) {
            $kecil = imagescale($gambar, self::LEBAR_MAKS);

            if ($kecil) {
                $gambar = $kecil;
            }
        }

        // Ratakan di atas latar putih, karena JPEG tidak mengenal bagian transparan.
        $kanvas = imagecreatetruecolor(imagesx($gambar), imagesy($gambar));
        imagefill($kanvas, 0, 0, imagecolorallocate($kanvas, 255, 255, 255));
        imagecopy($kanvas, $gambar, 0, 0, 0, 0, imagesx($gambar), imagesy($gambar));

        ob_start();
        imagejpeg($kanvas, null, self::KUALITAS);
        $jpeg = (string) ob_get_clean();

        $sudahKecil = $ukuran[0] <= self::LEBAR_MAKS;

        // Gambar yang sudah kecil dan malah membesar setelah diolah ulang, pakai aslinya.
        if ($jpeg === '' || ($sudahKecil && strlen($jpeg) >= $file->getSize())) {
            return null;
        }

        return $jpeg;
    }
}
