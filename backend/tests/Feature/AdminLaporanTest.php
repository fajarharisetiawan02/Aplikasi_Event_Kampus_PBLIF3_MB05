<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminLaporanTest extends TestCase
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

    private function buatEvent(User $eo, string $judul, string $tanggal, string $status = 'published', string $kategori = 'Seminar', int $harga = 50000): Event
    {
        $event = new Event();
        $event->forceFill([
            'judul' => $judul,
            'deskripsi' => 'Deskripsi uji',
            'kategori' => $kategori,
            'tanggal' => $tanggal,
            'lokasi' => 'Aula',
            'harga' => $harga,
            'kuota' => 100,
            'kuota_terjual' => 0,
            'status' => $status,
            'organizer_id' => $eo->id,
        ])->save();

        return $event;
    }

    private function daftar(User $user, Event $event, string $status, int $jumlah = 1): Registration
    {
        return Registration::create([
            'user_id' => $user->id,
            'event_id' => $event->id,
            'kode' => 'EVT-' . strtoupper(substr(md5(uniqid('', true)), 0, 8)),
            'jumlah' => $jumlah,
            'total_harga' => $event->harga * $jumlah,
            'metode' => 'cash',
            'status' => $status,
        ]);
    }

    private function admin(): User
    {
        return $this->akun('admin@tes.test', ['user'], true);
    }

    public function test_laporan_butuh_login_dan_hanya_untuk_admin(): void
    {
        $this->getJson('/api/admin/laporan')->assertUnauthorized();

        Sanctum::actingAs($this->akun('mhs@tes.test'));
        $this->getJson('/api/admin/laporan')->assertForbidden();

        Sanctum::actingAs($this->akun('eo@tes.test', ['user', 'event_organizer']));
        $this->getJson('/api/admin/laporan')->assertForbidden();
    }

    public function test_rekap_per_event_hanya_menghitung_tiket_yang_dibayar(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo, 'Seminar AI', now()->addDays(5)->toDateString());

        $this->daftar($this->akun('a@tes.test'), $event, 'lunas', 2);
        $this->daftar($this->akun('b@tes.test'), $event, 'hadir');
        $this->daftar($this->akun('c@tes.test'), $event, 'menunggu_pembayaran');
        $this->daftar($this->akun('d@tes.test'), $event, 'dibatalkan');

        Sanctum::actingAs($this->admin());
        $this->getJson('/api/admin/laporan')
            ->assertOk()
            ->assertJsonPath('data.baris.0.judul', 'Seminar AI')
            ->assertJsonPath('data.baris.0.penyelenggara', 'Akun eo@tes.test')
            ->assertJsonPath('data.baris.0.tiket_terjual', 3)
            ->assertJsonPath('data.baris.0.hadir', 1)
            ->assertJsonPath('data.baris.0.pendapatan', 150000)
            ->assertJsonPath('data.total.event', 1)
            ->assertJsonPath('data.total.tiket_terjual', 3)
            ->assertJsonPath('data.total.hadir', 1)
            ->assertJsonPath('data.total.pendapatan', 150000);
    }

    public function test_hanya_event_terbit_dan_dibatalkan_yang_masuk(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $tanggal = now()->addDays(5)->toDateString();
        $this->buatEvent($eo, 'Terbit', $tanggal, 'published');
        $this->buatEvent($eo, 'Dibatalkan', $tanggal, 'cancelled');
        $this->buatEvent($eo, 'Menunggu', $tanggal, 'pending');
        $this->buatEvent($eo, 'Draft', $tanggal, 'draft');
        $this->buatEvent($eo, 'Ditolak', $tanggal, 'rejected');

        Sanctum::actingAs($this->admin());
        $judul = collect($this->getJson('/api/admin/laporan')->assertOk()->json('data.baris'))->pluck('judul')->all();

        $this->assertEqualsCanonicalizing(['Terbit', 'Dibatalkan'], $judul);
    }

    public function test_filter_periode_memakai_tanggal_acara(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $this->buatEvent($eo, 'Awal', '2027-01-10');
        $this->buatEvent($eo, 'Tengah', '2027-02-10');
        $this->buatEvent($eo, 'Akhir', '2027-03-10');

        Sanctum::actingAs($this->admin());

        $this->getJson('/api/admin/laporan?dari=2027-02-01&sampai=2027-02-28')
            ->assertOk()
            ->assertJsonCount(1, 'data.baris')
            ->assertJsonPath('data.baris.0.judul', 'Tengah');

        $this->getJson('/api/admin/laporan?dari=2027-02-01')
            ->assertOk()
            ->assertJsonCount(2, 'data.baris');

        // Urutan: acara terbaru lebih dulu.
        $this->getJson('/api/admin/laporan')
            ->assertOk()
            ->assertJsonPath('data.baris.0.judul', 'Akhir')
            ->assertJsonPath('data.baris.2.judul', 'Awal');
    }

    public function test_filter_kategori(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $tanggal = now()->addDays(5)->toDateString();
        $this->buatEvent($eo, 'Konser', $tanggal, 'published', 'Musik');
        $this->buatEvent($eo, 'Seminar', $tanggal, 'published', 'Seminar');

        Sanctum::actingAs($this->admin());
        $this->getJson('/api/admin/laporan?kategori=Musik')
            ->assertOk()
            ->assertJsonCount(1, 'data.baris')
            ->assertJsonPath('data.baris.0.judul', 'Konser');
    }

    public function test_tanggal_divalidasi(): void
    {
        Sanctum::actingAs($this->admin());

        $this->getJson('/api/admin/laporan?dari=bukan-tanggal')->assertStatus(422);
        $this->getJson('/api/admin/laporan?dari=2027-02-10&sampai=2027-02-01')->assertStatus(422);
    }

    public function test_tanpa_event_hasilnya_nol(): void
    {
        Sanctum::actingAs($this->admin());

        $this->getJson('/api/admin/laporan')
            ->assertOk()
            ->assertJsonCount(0, 'data.baris')
            ->assertJsonPath('data.total.event', 0)
            ->assertJsonPath('data.total.pendapatan', 0);
    }
}
