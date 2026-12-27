<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PembayaranQrisDanTanggalTest extends TestCase
{
    use RefreshDatabase;

    private function akun(string $email, array $peran): User
    {
        $user = new User();
        $user->forceFill(['nama' => 'Uji', 'email' => $email, 'password' => 'rahasia123', 'roles' => $peran])->save();

        return $user;
    }

    private function event(User $eo, int $selisihHari): Event
    {
        \App\Models\Kategori::firstOrCreate(['nama' => 'Seminar']);

        $event = new Event();
        $event->forceFill([
            'organizer_id' => $eo->id, 'judul' => 'Seminar Data', 'kategori' => 'Seminar', 'deskripsi' => 'Uji',
            'banner_url' => 'assets/banner.png', 'tanggal' => now()->addDays($selisihHari)->toDateString(),
            'lokasi' => 'Aula', 'harga' => 50000, 'kuota' => 10, 'status' => 'published', 'tipe' => 'daftar',
        ])->save();

        return $event;
    }

    private function isian(Event $event, array $ubah = []): array
    {
        return $ubah + [
            'judul' => $event->judul, 'deskripsi' => $event->deskripsi, 'kategori' => $event->kategori,
            'banner_url' => $event->banner_url, 'tanggal' => $event->tanggal->toDateString(),
            'lokasi' => $event->lokasi, 'harga' => 50000, 'kuota' => 10,
        ];
    }

    public function test_event_berbayar_tidak_bisa_didaftar_dengan_tunai(): void
    {
        $event = $this->event($this->akun('eo@tes.test', ['user', 'event_organizer']), 10);
        Sanctum::actingAs($this->akun('mhs@tes.test', ['user']));

        $this->postJson("/api/events/{$event->id}/register", ['metode' => 'cash'])->assertStatus(422);

        $this->assertSame(0, Registration::count());
    }

    public function test_saldo_tidak_menghitung_tiket_tunai(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->event($eo, -5);

        foreach (['cash' => 'EVT-A', 'qris' => 'EVT-B'] as $metode => $kode) {
            Registration::create([
                'user_id' => $this->akun("{$metode}@tes.test", ['user'])->id, 'event_id' => $event->id,
                'kode' => $kode, 'jumlah' => 1, 'total_harga' => 50000, 'metode' => $metode, 'status' => 'lunas',
            ]);
        }

        Sanctum::actingAs($eo);

        $this->getJson('/api/penarikan')->assertOk()->assertJsonPath('data.saldo.pendapatan_kotor', 50000);
    }

    public function test_penyelenggara_tidak_bisa_memundurkan_tanggal_ke_masa_lalu(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->event($eo, 10);
        Sanctum::actingAs($eo);

        $this->putJson("/api/events/{$event->id}", $this->isian($event, ['tanggal' => now()->subDays(3)->toDateString()]))
            ->assertStatus(422)
            ->assertJsonValidationErrors('tanggal');
        $this->postJson('/api/events', $this->isian($event, ['tanggal' => now()->subDays(3)->toDateString()]))
            ->assertStatus(422)
            ->assertJsonValidationErrors('tanggal');
    }

    public function test_event_yang_sudah_lewat_masih_bisa_diedit_tanpa_mengubah_tanggal(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->event($eo, -5);
        Sanctum::actingAs($eo);

        $this->putJson("/api/events/{$event->id}", $this->isian($event, ['deskripsi' => 'Rangkuman acara']))->assertOk();
    }

    public function test_event_selesai_yang_dananya_sudah_ditarik_tidak_bisa_dibatalkan(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->event($eo, -5);
        Registration::create([
            'user_id' => $this->akun('mhs@tes.test', ['user'])->id, 'event_id' => $event->id,
            'kode' => 'EVT-C', 'jumlah' => 1, 'total_harga' => 50000, 'metode' => 'qris', 'status' => 'lunas',
        ]);
        $penarikan = \App\Models\Penarikan::create([
            'user_id' => $eo->id, 'nominal' => 50000, 'bank' => 'BCA', 'nomor_rekening' => '1234567890',
            'atas_nama' => 'Uji', 'status' => \App\Models\Penarikan::MENUNGGU,
        ]);

        $admin = $this->akun('admin@tes.test', ['user']);
        $admin->forceFill(['is_admin' => true])->save();
        Sanctum::actingAs($admin);

        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Uji batal'])->assertStatus(422);
        $this->assertSame('published', $event->fresh()->status);

        $penarikan->forceFill(['status' => \App\Models\Penarikan::DIBATALKAN])->save();

        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Uji batal'])->assertOk();
    }
}
