<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use App\Services\PayKitaService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PesananKedaluwarsaTest extends TestCase
{
    use RefreshDatabase;

    private function akun(string $email, array $peran = ['user']): User
    {
        $user = new User();
        $user->forceFill(['nama' => 'Uji', 'email' => $email, 'password' => 'rahasia123', 'roles' => $peran])->save();

        return $user;
    }

    // Event berkuota 1 yang kuotanya dipegang satu pesanan QRIS yang sudah lewat batas waktu.
    private function siapkan(string $statusPayKita): array
    {
        $this->mock(PayKitaService::class, function ($m) use ($statusPayKita) {
            $m->shouldReceive('ambilOrder')->andReturn(['status' => $statusPayKita]);
            $m->shouldReceive('buatOrder')->andReturn(['id' => 'ORD-2', 'pay_amount' => 50002]);
        });

        $event = new Event();
        $event->forceFill([
            'organizer_id' => $this->akun('eo@tes.test', ['user', 'event_organizer'])->id,
            'judul' => 'Seminar', 'kategori' => 'Seminar', 'deskripsi' => 'Uji',
            'tanggal' => now()->addDays(10)->toDateString(), 'lokasi' => 'Aula',
            'harga' => 50000, 'kuota' => 1, 'kuota_terjual' => 1, 'status' => 'published', 'tipe' => 'daftar',
        ])->save();

        $lama = Registration::create([
            'user_id' => $this->akun('lama@tes.test')->id, 'event_id' => $event->id, 'kode' => 'EVT-LAMA',
            'jumlah' => 1, 'total_harga' => 50000, 'metode' => 'qris', 'status' => 'menunggu_pembayaran',
        ]);
        $lama->forceFill(['paykita_order_id' => 'ORD-1', 'expires_at' => now()->subHour()])->save();

        return [$event, $lama];
    }

    public function test_kuota_kembali_saat_daftar_event_dibuka(): void
    {
        [$event, $lama] = $this->siapkan('expired');

        $this->getJson('/api/events')->assertOk()->assertJsonPath('data.0.kuota_terjual', 0);

        $this->assertSame('dibatalkan', $lama->fresh()->status);
    }

    public function test_orang_lain_bisa_mendaftar_setelah_pesanan_kedaluwarsa(): void
    {
        [$event] = $this->siapkan('expired');
        Sanctum::actingAs($this->akun('baru@tes.test'));

        $this->postJson("/api/events/{$event->id}/register")->assertCreated();

        $this->assertSame(1, $event->fresh()->kuota_terjual);
    }

    public function test_pesanan_yang_ternyata_sudah_dibayar_menjadi_lunas(): void
    {
        [$event, $lama] = $this->siapkan('paid');

        $this->getJson("/api/events/{$event->id}")->assertOk()->assertJsonPath('data.kuota_terjual', 1);

        $this->assertSame('lunas', $lama->fresh()->status);
    }
}
