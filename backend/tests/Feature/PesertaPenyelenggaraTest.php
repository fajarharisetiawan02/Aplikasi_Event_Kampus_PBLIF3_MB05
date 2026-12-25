<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PesertaPenyelenggaraTest extends TestCase
{
    use RefreshDatabase;

    private int $urutNim = 3312511100;

    private function akun(string $email, array $roles, ?string $nim = null): User
    {
        // NIM harus unik, jadi kalau tidak diisi dibuat berurutan per akun
        $nim ??= (string) ++$this->urutNim;

        $user = new User([
            'nama' => 'Akun ' . $email,
            'email' => $email,
            'nim' => $nim,
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ]);
        $user->forceFill(['roles' => $roles, 'is_admin' => false])->save();

        return $user;
    }

    private function buatEvent(User $eo): Event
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
            'kuota_terjual' => 1,
            'status' => 'published',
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

    public function test_penyelenggara_melihat_peserta_eventnya_lengkap_dengan_data_mahasiswa(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $mhs = $this->akun('mhs@kampus.ac.id', ['user'], '3312511999');
        $this->daftar($mhs, $event, 'menunggu_pembayaran');

        Sanctum::actingAs($eo);

        $this->getJson("/api/events/{$event->id}/participants")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.status', 'menunggu_pembayaran')
            ->assertJsonPath('data.0.peserta.nim', '3312511999')
            ->assertJsonPath('data.0.peserta.email', 'mhs@kampus.ac.id');
    }

    public function test_penyelenggara_lain_tidak_bisa_melihat_peserta(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $lain = $this->akun('lain@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        Sanctum::actingAs($lain);

        $this->getJson("/api/events/{$event->id}/participants")->assertForbidden();
    }

    public function test_mahasiswa_biasa_tidak_bisa_melihat_peserta(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        Sanctum::actingAs($this->akun('mhs@kampus.ac.id', ['user']));

        $this->getJson("/api/events/{$event->id}/participants")->assertForbidden();
    }

    public function test_penyelenggara_tidak_bisa_menandai_lunas_tapi_bisa_check_in(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $event->forceFill(['tanggal' => \App\Support\Waktu::hariIni()->toDateString()])->save();
        $reg = $this->daftar($this->akun('mhs@kampus.ac.id', ['user']), $event, 'menunggu_pembayaran');

        Sanctum::actingAs($eo);

        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'lunas'])->assertStatus(422);
        $this->assertSame('menunggu_pembayaran', $reg->fresh()->status);

        $reg->update(['status' => 'lunas']);

        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'hadir'])
            ->assertOk()
            ->assertJsonPath('data.status', 'hadir');
    }

    public function test_check_in_manual_ditolak_di_luar_hari_event(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $reg = $this->daftar($this->akun('mhs@kampus.ac.id', ['user']), $event, 'lunas');

        Sanctum::actingAs($eo);

        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'hadir'])->assertStatus(422);
        $this->assertSame('lunas', $reg->fresh()->status);
    }

    public function test_check_in_ditolak_kalau_belum_lunas(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $reg = $this->daftar($this->akun('mhs@kampus.ac.id', ['user']), $event, 'menunggu_pembayaran');

        Sanctum::actingAs($eo);

        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'hadir'])->assertStatus(422);
        $this->assertSame('menunggu_pembayaran', $reg->fresh()->status);
    }

    public function test_pembatalan_mengembalikan_kuota(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $reg = $this->daftar($this->akun('mhs@kampus.ac.id', ['user']), $event, 'lunas');

        Sanctum::actingAs($eo);

        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'dibatalkan'])
            ->assertOk()
            ->assertJsonPath('data.status', 'dibatalkan');

        $this->assertSame(0, (int) $event->fresh()->kuota_terjual);
    }

    public function test_penyelenggara_lain_tidak_bisa_mengubah_status(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $lain = $this->akun('lain@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $reg = $this->daftar($this->akun('mhs@kampus.ac.id', ['user']), $event, 'menunggu_pembayaran');

        Sanctum::actingAs($lain);

        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'lunas'])->assertForbidden();
        $this->assertSame('menunggu_pembayaran', $reg->fresh()->status);
    }
}