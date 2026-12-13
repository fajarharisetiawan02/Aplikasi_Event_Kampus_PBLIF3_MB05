<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminDashboardTest extends TestCase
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

    private function buatEvent(User $eo, string $status = 'published', int $harga = 50000): Event
    {
        $event = new Event();
        $event->forceFill([
            'judul' => 'Event Uji',
            'deskripsi' => 'Deskripsi uji',
            'kategori' => 'Seminar',
            'tanggal' => now()->addDays(10)->toDateString(),
            'lokasi' => 'Aula',
            'harga' => $harga,
            'kuota' => 100,
            'kuota_terjual' => 0,
            'status' => $status,
            'organizer_id' => $eo->id,
        ])->save();

        return $event;
    }

    private function daftar(User $user, Event $event, string $status, int $jumlah = 1, $dibuat = null): Registration
    {
        $registrasi = Registration::create([
            'user_id' => $user->id,
            'event_id' => $event->id,
            'kode' => 'EVT-' . strtoupper(substr(md5(uniqid('', true)), 0, 8)),
            'jumlah' => $jumlah,
            'total_harga' => $event->harga * $jumlah,
            'metode' => 'cash',
            'status' => $status,
        ]);

        if ($dibuat !== null) {
            $registrasi->forceFill(['created_at' => $dibuat])->save();
        }

        return $registrasi;
    }

    public function test_ringkasan_butuh_login_dan_hanya_untuk_admin(): void
    {
        $this->getJson('/api/admin/dashboard')->assertUnauthorized();

        Sanctum::actingAs($this->akun('mhs@tes.test'));
        $this->getJson('/api/admin/dashboard')->assertForbidden();
    }

    public function test_penjualan_hanya_menghitung_tiket_yang_sudah_dibayar(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $mhs = $this->akun('mhs@tes.test');

        $this->daftar($mhs, $event, 'lunas', 2);
        $this->daftar($mhs, $event, 'hadir', 1);
        $this->daftar($mhs, $event, 'menunggu_pembayaran', 3);
        $this->daftar($mhs, $event, 'dibatalkan', 4);

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));

        $this->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('data.tiket_terjual', 3)
            ->assertJsonPath('data.pendapatan', 150000)
            ->assertJsonPath('data.peserta_hadir', 1)
            ->assertJsonPath('data.menunggu_pembayaran', 1);
    }

    public function test_menghitung_event_terbit_dan_event_menunggu(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $this->buatEvent($eo, 'published');
        $this->buatEvent($eo, 'published');
        $this->buatEvent($eo, 'pending');
        $this->buatEvent($eo, 'rejected');

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));

        $this->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('data.event_terbit', 2)
            ->assertJsonPath('data.event_menunggu', 1);
    }

    public function test_tren_memuat_12_bulan_dan_penjualan_masuk_ke_bulan_yang_benar(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $event = $this->buatEvent($eo);
        $mhs = $this->akun('mhs@tes.test');

        $this->daftar($mhs, $event, 'lunas', 2);
        $this->daftar($mhs, $event, 'lunas', 1, now()->subMonths(3)->startOfMonth()->addDays(2));
        $this->daftar($mhs, $event, 'lunas', 5, now()->subMonths(30)); // di luar 12 bulan terakhir

        Sanctum::actingAs($this->akun('admin@tes.test', ['user'], true));

        $respon = $this->getJson('/api/admin/dashboard')->assertOk()->assertJsonCount(12, 'data.tren');
        $tren = collect($respon->json('data.tren'))->keyBy('bulan');

        $this->assertSame(now()->subMonths(11)->format('Y-m'), $respon->json('data.tren.0.bulan'));
        $this->assertSame(now()->format('Y-m'), $respon->json('data.tren.11.bulan'));
        $this->assertSame(2, $tren[now()->format('Y-m')]['tiket']);
        $this->assertSame(100000, $tren[now()->format('Y-m')]['pendapatan']);
        $this->assertSame(1, $tren[now()->subMonths(3)->format('Y-m')]['tiket']);
        $this->assertSame(0, $tren[now()->subMonths(5)->format('Y-m')]['tiket']);
    }
}
