<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminBatalkanEventTest extends TestCase
{
    use RefreshDatabase;

    private function akun(string $email, array $roles = ['user'], bool $admin = false): User
    {
        $user = new User([
            'nama' => 'Akun ' . $email,
            'email' => $email,
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ]);
        $user->forceFill(['roles' => $roles, 'is_admin' => $admin])->save();

        return $user;
    }

    private function buatEvent(User $eo, string $status = 'published'): Event
    {
        $event = new Event();
        $event->forceFill([
            'judul' => 'Event Uji',
            'deskripsi' => 'Deskripsi uji',
            'kategori' => 'Seminar',
            'tanggal' => now()->addDays(10)->toDateString(),
            'lokasi' => 'Aula',
            'harga' => 50000,
            'kuota' => 100,
            'kuota_terjual' => 0,
            'status' => $status,
            'organizer_id' => $eo->id,
        ])->save();

        return $event;
    }

    private function daftar(User $user, Event $event, string $status): Registration
    {
        return Registration::create([
            'user_id' => $user->id,
            'event_id' => $event->id,
            'kode' => 'EVT-' . strtoupper(substr(md5(uniqid('', true)), 0, 8)),
            'jumlah' => 1,
            'total_harga' => $event->harga,
            'metode' => 'cash',
            'status' => $status,
        ]);
    }

    public function test_hanya_admin_yang_bisa_membatalkan_event(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Melanggar aturan'])->assertUnauthorized();

        Sanctum::actingAs($eo);
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Melanggar aturan'])->assertForbidden();

        Sanctum::actingAs($this->akun('mhs@tes.test'));
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Melanggar aturan'])->assertForbidden();

        $this->assertSame('published', $event->fresh()->status);
    }

    public function test_alasan_wajib_diisi(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));
        $this->putJson("/api/events/{$event->id}/cancel", [])->assertStatus(422);
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'a'])->assertStatus(422);

        $this->assertSame('published', $event->fresh()->status);
    }

    public function test_hanya_event_terbit_yang_bisa_dibatalkan(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $menunggu = $this->buatEvent($eo, 'pending');

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));
        $this->putJson("/api/events/{$menunggu->id}/cancel", ['alasan' => 'Tidak jadi'])->assertStatus(422);

        $this->assertSame('pending', $menunggu->fresh()->status);
    }

    public function test_pembatalan_menyembunyikan_event_dan_membatalkan_pesanan_belum_dibayar(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $mhs1 = $this->akun('mhs1@tes.test');
        $mhs2 = $this->akun('mhs2@tes.test');

        $lunas = $this->daftar($mhs1, $event, 'lunas');
        $menunggu = $this->daftar($mhs2, $event, 'menunggu_pembayaran');

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Narasumber berhalangan'])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.alasan_pembatalan', 'Narasumber berhalangan')
            ->assertJsonPath('tiket_sudah_dibayar', 1);

        $event->refresh();
        $this->assertSame('cancelled', $event->status);
        $this->assertNotNull($event->dibatalkan_at);

        // Tiket yang sudah dibayar tidak diubah; pesanan yang belum dibayar dibatalkan.
        $this->assertSame('lunas', $lunas->fresh()->status);
        $this->assertSame('dibatalkan', $menunggu->fresh()->status);

        // Event hilang dari daftar dan detail publik.
        $this->getJson('/api/events')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson("/api/events/{$event->id}")->assertNotFound();
    }

    public function test_mahasiswa_tidak_bisa_mendaftar_ke_event_yang_dibatalkan(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Dibatalkan panitia'])->assertOk();

        Sanctum::actingAs($this->akun('mhs@tes.test'));
        $this->postJson("/api/events/{$event->id}/register", ['metode' => 'cash'])->assertNotFound();
    }

    public function test_penyelenggara_melihat_alasan_pembatalan(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Lokasi tidak tersedia'])->assertOk();

        Sanctum::actingAs($eo);
        $this->getJson('/api/my-events')
            ->assertOk()
            ->assertJsonPath('data.0.status', 'cancelled')
            ->assertJsonPath('data.0.alasan_pembatalan', 'Lokasi tidak tersedia');
    }
}
