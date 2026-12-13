<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminPenggunaTest extends TestCase
{
    use RefreshDatabase;

    private function user(string $email, array $extra = []): User
    {
        return User::unguarded(fn () => User::create(array_merge([
            'nama' => 'Tes ' . $email,
            'email' => $email,
            'password' => 'rahasia123',
            'no_hp' => '081234567890',
            'roles' => ['user'],
            'is_admin' => false,
        ], $extra)));
    }

    private function admin(): User
    {
        return User::where('email', 'admin@tes.test')->first()
            ?? $this->user('admin@tes.test', ['is_admin' => true]);
    }

    // ===== daftar pengguna =====

    public function test_daftar_pengguna_butuh_login_dan_hanya_untuk_admin(): void
    {
        $this->getJson('/api/admin/pengguna')->assertUnauthorized();

        $this->actingAs($this->user('mhs@tes.test'), 'sanctum')
            ->getJson('/api/admin/pengguna')->assertForbidden();

        $this->actingAs($this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]), 'sanctum')
            ->getJson('/api/admin/pengguna')->assertForbidden();
    }

    public function test_admin_melihat_daftar_dengan_peran_status_dan_nomor_telepon(): void
    {
        $admin = $this->admin();
        $this->user('mhs@tes.test');
        $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $this->user('panitia@tes.test', ['roles' => ['panitia']]);
        $this->user('off@tes.test', ['nonaktif_at' => now()]);

        $respon = $this->actingAs($admin, 'sanctum')->getJson('/api/admin/pengguna')
            ->assertOk()->assertJsonCount(5, 'data');

        $data = collect($respon->json('data'))->keyBy('email');

        $this->assertSame('Admin', $data['admin@tes.test']['peran']);
        $this->assertSame('Mahasiswa', $data['mhs@tes.test']['peran']);
        $this->assertSame('Penyelenggara', $data['eo@tes.test']['peran']);
        $this->assertSame('Panitia', $data['panitia@tes.test']['peran']);
        $this->assertSame('081234567890', $data['mhs@tes.test']['no_hp']);
        $this->assertTrue($data['mhs@tes.test']['aktif']);
        $this->assertFalse($data['off@tes.test']['aktif']);
    }

    public function test_akun_yang_belum_verifikasi_email_tidak_masuk_daftar(): void
    {
        $this->user('baru@tes.test', ['otp_hash' => 'hash-otp']);

        $this->actingAs($this->admin(), 'sanctum')->getJson('/api/admin/pengguna')
            ->assertOk()->assertJsonCount(1, 'data');
    }

    // ===== nonaktifkan dan aktifkan =====

    public function test_hanya_admin_yang_bisa_mengubah_status_akun(): void
    {
        $mhs = $this->user('mhs@tes.test');
        $lain = $this->user('lain@tes.test');

        $this->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => false])->assertUnauthorized();
        $this->actingAs($lain, 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => false])->assertForbidden();

        $this->assertNull($mhs->fresh()->nonaktif_at);
    }

    public function test_menonaktifkan_lalu_mengaktifkan_akun(): void
    {
        $mhs = $this->user('mhs@tes.test');
        $admin = $this->admin();

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => false])
            ->assertOk()->assertJsonPath('data.aktif', false);
        $this->assertNotNull($mhs->fresh()->nonaktif_at);

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => true])
            ->assertOk()->assertJsonPath('data.aktif', true);
        $this->assertNull($mhs->fresh()->nonaktif_at);
    }

    public function test_status_akun_divalidasi(): void
    {
        $mhs = $this->user('mhs@tes.test');

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", [])
            ->assertStatus(422)->assertJsonValidationErrors(['aktif']);
    }

    public function test_akun_admin_tidak_bisa_dinonaktifkan(): void
    {
        $admin = $this->admin();
        $adminLain = $this->user('admin2@tes.test', ['is_admin' => true]);

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/pengguna/{$admin->id}/aktif", ['aktif' => false])->assertStatus(422);
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/pengguna/{$adminLain->id}/aktif", ['aktif' => false])->assertStatus(422);

        $this->assertNull($admin->fresh()->nonaktif_at);
        $this->assertNull($adminLain->fresh()->nonaktif_at);
    }

    public function test_akun_yang_belum_verifikasi_email_tidak_bisa_diubah_statusnya(): void
    {
        $baru = $this->user('baru@tes.test', ['otp_hash' => 'hash-otp']);

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/admin/pengguna/{$baru->id}/aktif", ['aktif' => false])->assertStatus(422);

        $this->assertNull($baru->fresh()->nonaktif_at);
    }

    // ===== dampak ke login =====

    public function test_akun_nonaktif_ditolak_login_dan_bisa_masuk_lagi_setelah_diaktifkan(): void
    {
        $mhs = $this->user('mhs@tes.test');
        $admin = $this->admin();

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => false])->assertOk();

        $this->app['auth']->forgetGuards();
        $this->postJson('/api/login', ['email' => 'mhs@tes.test', 'password' => 'rahasia123'])
            ->assertForbidden()
            ->assertJsonPath('message', 'Akun ini dinonaktifkan oleh admin.');

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => true])->assertOk();

        $this->app['auth']->forgetGuards();
        $this->postJson('/api/login', ['email' => 'mhs@tes.test', 'password' => 'rahasia123'])->assertOk();
    }

    public function test_menonaktifkan_akun_mencabut_semua_token_loginnya(): void
    {
        $mhs = $this->user('mhs@tes.test');
        $mhs->createToken('hp');
        $mhs->createToken('laptop');
        $this->assertSame(2, $mhs->tokens()->count());

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/admin/pengguna/{$mhs->id}/aktif", ['aktif' => false])->assertOk();

        $this->assertSame(0, $mhs->tokens()->count());
    }
}
