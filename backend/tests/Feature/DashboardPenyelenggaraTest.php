<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DashboardPenyelenggaraTest extends TestCase
{
    use RefreshDatabase;

    private function akun(string $email, array $roles): User
    {
        $user = new User([
            'nama' => 'Akun ' . $email,
            'email' => $email,
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ]);
        $user->forceFill(['roles' => $roles, 'is_admin' => false])->save();

        return $user;
    }

    private function buatEvent(User $eo, array $ubah = []): Event
    {
        $event = new Event();
        $event->forceFill(array_merge([
            'judul' => 'Event Uji',
            'deskripsi' => 'Deskripsi uji',
            'kategori' => 'Seminar',
            'tanggal' => now()->addDays(10)->toDateString(),
            'lokasi' => 'Aula',
            'harga' => 50000,
            'kuota' => 100,
            'status' => 'published',
            'organizer_id' => $eo->id,
        ], $ubah))->save();

        return $event;
    }

    private function daftar(User $user, Event $event, string $status, string $metode = 'cash'): Registration
    {
        return Registration::create([
            'user_id' => $user->id,
            'event_id' => $event->id,
            'kode' => 'EVT-' . strtoupper(substr(md5(uniqid('', true)), 0, 8)),
            'jumlah' => 1,
            'total_harga' => $event->harga,
            'metode' => $metode,
            'status' => $status,
        ]);
    }

    public function test_penyelenggara_melihat_ringkasan_event_miliknya(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $this->buatEvent($eo, ['status' => 'draft', 'judul' => 'Event Draft']);

        $a = $this->akun('a@kampus.ac.id', ['user']);
        $b = $this->akun('b@kampus.ac.id', ['user']);
        $this->daftar($a, $event, 'lunas');
        $this->daftar($b, $event, 'hadir');

        Sanctum::actingAs($eo);

        $this->getJson('/api/dashboard/penyelenggara')
            ->assertOk()
            ->assertJsonPath('data.total_event', 2)
            ->assertJsonPath('data.event_aktif', 1)
            ->assertJsonPath('data.tiket_terjual', 2)
            ->assertJsonPath('data.peserta_hadir', 1)
            ->assertJsonPath('data.total_pendapatan', 100000)
            ->assertJsonCount(2, 'data.event_terbaru');
    }

    public function test_event_penyelenggara_lain_tidak_ikut_dihitung(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $lain = $this->akun('lain@kampus.ac.id', ['user', 'event_organizer']);
        $eventLain = $this->buatEvent($lain);
        $peserta = $this->akun('p@kampus.ac.id', ['user']);
        $this->daftar($peserta, $eventLain, 'lunas');

        Sanctum::actingAs($eo);

        $this->getJson('/api/dashboard/penyelenggara')
            ->assertOk()
            ->assertJsonPath('data.total_event', 0)
            ->assertJsonPath('data.tiket_terjual', 0)
            ->assertJsonPath('data.total_pendapatan', 0)
            ->assertJsonCount(0, 'data.event_terbaru');
    }

    public function test_pendapatan_hanya_dari_tiket_lunas_dan_hadir(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);

        $this->daftar($this->akun('a@kampus.ac.id', ['user']), $event, 'lunas');
        $this->daftar($this->akun('b@kampus.ac.id', ['user']), $event, 'menunggu_pembayaran', 'qris');
        $this->daftar($this->akun('c@kampus.ac.id', ['user']), $event, 'menunggu_pembayaran', 'cash');
        $this->daftar($this->akun('d@kampus.ac.id', ['user']), $event, 'dibatalkan');

        Sanctum::actingAs($eo);

        $this->getJson('/api/dashboard/penyelenggara')
            ->assertOk()
            ->assertJsonPath('data.tiket_terjual', 1)
            ->assertJsonPath('data.total_pendapatan', 50000)
            ->assertJsonPath('data.pembayaran_belum_selesai', 1)
            ->assertJsonPath('data.event_terbaru.0.terjual', 1)
            ->assertJsonPath('data.event_terbaru.0.pendapatan', 50000);
    }

    public function test_event_menunggu_dan_ditolak_dihitung(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $this->buatEvent($eo, ['status' => 'pending']);
        $this->buatEvent($eo, ['status' => 'pending']);
        $this->buatEvent($eo, ['status' => 'rejected']);
        $this->buatEvent($eo, ['status' => 'published']);

        Sanctum::actingAs($eo);

        $this->getJson('/api/dashboard/penyelenggara')
            ->assertOk()
            ->assertJsonPath('data.total_event', 4)
            ->assertJsonPath('data.event_menunggu', 2)
            ->assertJsonPath('data.event_ditolak', 1);
    }

    public function test_banner_event_dikirim_sebagai_url_lengkap(): void
    {
        $eo = $this->akun('eo@kampus.ac.id', ['user', 'event_organizer']);
        $this->buatEvent($eo, ['banner_url' => 'storage/banners/poster.jpg']);

        Sanctum::actingAs($eo);

        $banner = $this->getJson('/api/dashboard/penyelenggara')
            ->assertOk()
            ->json('data.event_terbaru.0.banner');

        $this->assertStringEndsWith('/api/banners/poster.jpg', $banner);
    }

    public function test_mahasiswa_biasa_tidak_bisa_membuka_dashboard(): void
    {
        Sanctum::actingAs($this->akun('mhs@kampus.ac.id', ['user']));

        $this->getJson('/api/dashboard/penyelenggara')->assertForbidden();
    }

    public function test_dashboard_butuh_login(): void
    {
        $this->getJson('/api/dashboard/penyelenggara')->assertUnauthorized();
    }
}
