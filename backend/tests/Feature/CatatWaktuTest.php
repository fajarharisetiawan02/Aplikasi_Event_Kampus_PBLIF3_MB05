<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class CatatWaktuTest extends TestCase
{
    use RefreshDatabase;

    public function test_waktu_dicatat_bila_diaktifkan(): void
    {
        config(['app.catat_waktu' => true]);

        Log::shouldReceive('info')->once()->withArgs(function ($pesan, $data) {
            return $pesan === 'waktu_permintaan'
                && $data['permintaan'] === 'GET /api/events'
                && $data['status'] === 200
                && array_key_exists('proses_ms', $data)
                && array_key_exists('query', $data);
        });

        $this->getJson('/api/events')->assertOk();
    }

    public function test_waktu_tidak_dicatat_secara_bawaan(): void
    {
        Log::shouldReceive('info')->never();

        $this->getJson('/api/events')->assertOk();
    }
}
