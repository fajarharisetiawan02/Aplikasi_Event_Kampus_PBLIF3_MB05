<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

// Perintah admin:atur dan seeder admin.
class AturAkunAdminTest extends TestCase
{
    use RefreshDatabase;

    private const TANYA_SANDI = 'Kata sandi baru (minimal 8 karakter)';
    private const TANYA_ULANG = 'Ulangi kata sandi';

    private function admin(string $email = 'admin@tes.test'): User
    {
        $user = new User(['nama' => 'Admin Kampus', 'email' => $email, 'password' => 'rahasia123']);
        $user->forceFill(['roles' => ['user'], 'is_admin' => true])->save();

        return $user;
    }

    public function test_mengganti_email_dan_kata_sandi_admin_yang_ada(): void
    {
        $this->admin();

        $this->artisan('admin:atur', ['email' => 'Baru@Kampus.ac.id'])
            ->expectsQuestion(self::TANYA_SANDI, 'sandi-baru-123')
            ->expectsQuestion(self::TANYA_ULANG, 'sandi-baru-123')
            ->assertSuccessful();

        $this->assertSame(1, User::where('is_admin', true)->count());
        $this->postJson('/api/login', ['email' => 'baru@kampus.ac.id', 'password' => 'sandi-baru-123'])->assertOk();
        $this->postJson('/api/login', ['email' => 'admin@tes.test', 'password' => 'rahasia123'])->assertStatus(401);
    }

    public function test_sesi_login_lama_dicabut(): void
    {
        $admin = $this->admin();
        $admin->createToken('web');

        $this->artisan('admin:atur', ['email' => 'baru@kampus.ac.id'])
            ->expectsQuestion(self::TANYA_SANDI, 'sandi-baru-123')
            ->expectsQuestion(self::TANYA_ULANG, 'sandi-baru-123')
            ->assertSuccessful();

        $this->assertSame(0, $admin->tokens()->count());
    }

    public function test_membuat_admin_kalau_belum_ada(): void
    {
        $this->artisan('admin:atur', ['email' => 'baru@kampus.ac.id', '--nama' => 'Tim EventIn'])
            ->expectsQuestion(self::TANYA_SANDI, 'sandi-baru-123')
            ->expectsQuestion(self::TANYA_ULANG, 'sandi-baru-123')
            ->assertSuccessful();

        $admin = User::where('email', 'baru@kampus.ac.id')->first();
        $this->assertTrue($admin->is_admin);
        $this->assertSame('Tim EventIn', $admin->nama);
    }

    public function test_kata_sandi_tidak_sama_atau_terlalu_pendek_ditolak(): void
    {
        $admin = $this->admin();

        $this->artisan('admin:atur', ['email' => 'baru@kampus.ac.id'])
            ->expectsQuestion(self::TANYA_SANDI, 'sandi-baru-123')
            ->expectsQuestion(self::TANYA_ULANG, 'beda-sandi-123')
            ->assertFailed();

        $this->artisan('admin:atur', ['email' => 'baru@kampus.ac.id'])
            ->expectsQuestion(self::TANYA_SANDI, 'pendek')
            ->expectsQuestion(self::TANYA_ULANG, 'pendek')
            ->assertFailed();

        $this->assertSame('admin@tes.test', $admin->fresh()->email);
    }

    public function test_email_tidak_valid_atau_dipakai_akun_lain_ditolak(): void
    {
        $this->admin();
        $mahasiswa = new User(['nama' => 'Mhs', 'email' => 'mhs@tes.test', 'password' => 'rahasia123']);
        $mahasiswa->forceFill(['roles' => ['user']])->save();

        $this->artisan('admin:atur', ['email' => 'bukan-email'])->assertFailed();
        $this->artisan('admin:atur', ['email' => 'mhs@tes.test'])->assertFailed();
    }

    public function test_beberapa_admin_wajib_menyebut_yang_diganti(): void
    {
        $this->admin('admin1@tes.test');
        $this->admin('admin2@tes.test');

        $this->artisan('admin:atur', ['email' => 'baru@kampus.ac.id'])->assertFailed();

        $this->artisan('admin:atur', ['email' => 'baru@kampus.ac.id', '--lama' => 'admin2@tes.test'])
            ->expectsQuestion(self::TANYA_SANDI, 'sandi-baru-123')
            ->expectsQuestion(self::TANYA_ULANG, 'sandi-baru-123')
            ->assertSuccessful();

        $this->assertTrue(User::where('email', 'admin1@tes.test')->exists());
        $this->assertTrue(User::where('email', 'baru@kampus.ac.id')->exists());
    }

    public function test_seeder_di_lokal_membuat_akun_bawaan_dan_tidak_menimpa_yang_ada(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->assertTrue(User::where('email', 'admin@kampus.ac.id')->where('is_admin', true)->exists());
        $this->postJson('/api/login', ['email' => 'admin@kampus.ac.id', 'password' => 'admin123'])->assertUnauthorized();

        // Seeder dijalankan lagi setelah kata sandi diganti: tidak dikembalikan.
        User::where('email', 'admin@kampus.ac.id')->update(['password' => bcrypt('sandi-baru-123')]);
        $this->seed(DatabaseSeeder::class);

        $this->assertSame(1, User::where('is_admin', true)->count());
        $this->postJson('/api/login', ['email' => 'admin@kampus.ac.id', 'password' => 'sandi-baru-123'])->assertOk();
    }

    public function test_seeder_di_produksi_tidak_membuat_akun_bawaan(): void
    {
        $this->app['env'] = 'production';

        // Dipanggil langsung: perintah db:seed di produksi meminta konfirmasi lebih dulu.
        (new DatabaseSeeder())->run();

        $this->assertSame(0, User::where('is_admin', true)->count());
    }
}
