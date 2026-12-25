<?php

namespace Tests\Feature;

use App\Models\User;
use App\Support\KecilkanBanner;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class KecilkanBannerTest extends TestCase
{
    use RefreshDatabase;

    private function pngBesar(int $lebar, int $tinggi): UploadedFile
    {
        // Noise kecil diperbesar halus, supaya mirip foto: PNG-nya besar, JPEG-nya jauh lebih kecil.
        $kecil = imagecreatetruecolor(160, 90);
        for ($x = 0; $x < 160; $x++) {
            for ($y = 0; $y < 90; $y++) {
                imagesetpixel($kecil, $x, $y, imagecolorallocate($kecil, random_int(0, 255), random_int(0, 255), random_int(0, 255)));
            }
        }
        $im = imagescale($kecil, $lebar, $tinggi, IMG_BILINEAR_FIXED);
        $lokasi = tempnam(sys_get_temp_dir(), 'bn').'.png';
        imagepng($im, $lokasi, 6);

        return new UploadedFile($lokasi, 'besar.png', 'image/png', null, true);
    }

    public function test_banner_besar_dikecilkan_menjadi_jpeg_maks_1280(): void
    {
        Storage::fake('public');
        $asli = $this->pngBesar(3000, 1700);
        $ukuranAsli = $asli->getSize();

        $path = KecilkanBanner::simpan($asli);

        $this->assertStringEndsWith('.jpg', $path);
        Storage::disk('public')->assertExists($path);
        $info = getimagesizefromstring(Storage::disk('public')->get($path));
        $this->assertSame(1280, $info[0]);
        $this->assertSame(IMAGETYPE_JPEG, $info[2]);
        $this->assertLessThan($ukuranAsli, Storage::disk('public')->size($path));
    }

    public function test_banner_kecil_yang_sudah_ringan_dipakai_apa_adanya(): void
    {
        Storage::fake('public');
        $file = UploadedFile::fake()->image('kecil.jpg', 320, 180);

        $path = KecilkanBanner::simpan($file);

        Storage::disk('public')->assertExists($path);
    }

    public function test_unggah_banner_lewat_api_menghasilkan_gambar_kecil(): void
    {
        Storage::fake('public');
        $eo = User::unguarded(fn () => User::create([
            'nama' => 'EO', 'email' => 'eo@tes.test', 'password' => 'rahasia123',
            'roles' => ['user', 'event_organizer'], 'is_admin' => false,
        ]));

        $res = $this->actingAs($eo, 'sanctum')->postJson('/api/events/banner', [
            'banner' => $this->pngBesar(1400, 800),
        ]);

        $res->assertCreated();
        $nama = basename($res->json('data.banner_url'));
        $info = getimagesizefromstring(Storage::disk('public')->get('banners/'.$nama));
        $this->assertLessThanOrEqual(1280, $info[0]);
    }
}
