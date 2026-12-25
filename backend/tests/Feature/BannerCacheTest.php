<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\File;
use Tests\TestCase;

class BannerCacheTest extends TestCase
{
    public function test_banner_dikirim_dengan_header_cache(): void
    {
        $dir = storage_path('app/public/banners');
        File::ensureDirectoryExists($dir);
        $nama = 'tes-cache-'.uniqid().'.png';
        File::put($dir.'/'.$nama, base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));

        try {
            $res = $this->get('/api/banners/'.$nama);
            $res->assertOk();
            $this->assertStringContainsString('max-age=604800', $res->headers->get('Cache-Control'));
        } finally {
            File::delete($dir.'/'.$nama);
        }
    }
}
