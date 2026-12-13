<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

// Profil dan ganti kata sandi dari web admin memakai endpoint yang sama dengan aplikasi mahasiswa.
// Admin tidak punya NIM, jadi pastikan data profil admin tetap bisa disimpan tanpa NIM.
class AdminAkunTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        $user = new User([
            'nama' => 'Admin Kampus',
            'email' => 'admin@tes.test',
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ]);
        $user->forceFill(['roles' => ['user'], 'is_admin' => true])->save();

        return $user;
    }

    private function masuk(User $user): array
    {
        return ['Authorization' => 'Bearer ' . $user->createToken('web')->plainTextToken];
    }

    public function test_admin_bisa_mengubah_profil_tanpa_nim(): void
    {
        $admin = $this->admin();

        $this->putJson('/api/profile', [
            'nama' => 'Admin Baru',
            'nim' => '',
            'no_hp' => '085512345678',
        ], $this->masuk($admin))
            ->assertOk()
            ->assertJsonPath('data.nama', 'Admin Baru')
            ->assertJsonPath('data.no_hp', '085512345678');

        $admin->refresh();
        $this->assertSame('Admin Baru', $admin->nama);
        $this->assertNull($admin->nim);
        $this->assertTrue((bool) $admin->is_admin);
    }

    public function test_admin_bisa_mengubah_nama_tanpa_mengirim_nomor_hp(): void
    {
        $admin = $this->admin();

        $this->putJson('/api/profile', ['nama' => 'Admin Tanpa Telepon'], $this->masuk($admin))
            ->assertOk()
            ->assertJsonPath('data.nama', 'Admin Tanpa Telepon');

        $this->assertSame('081234567890', $admin->fresh()->no_hp);
    }

    public function test_mahasiswa_tetap_wajib_mengisi_nomor_hp(): void
    {
        $user = new User(['nama' => 'Mahasiswa', 'email' => 'mhs@tes.test', 'no_hp' => '081111111111', 'password' => 'rahasia123']);
        $user->forceFill(['roles' => ['user']])->save();

        $this->putJson('/api/profile', ['nama' => 'Mahasiswa Baru'], $this->masuk($user))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['no_hp']);
    }

    public function test_profil_admin_divalidasi(): void
    {
        $this->putJson('/api/profile', ['nama' => 'Ab', 'nim' => '', 'no_hp' => '123'], $this->masuk($this->admin()))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['nama', 'no_hp']);
    }

    public function test_admin_bisa_mengganti_kata_sandi(): void
    {
        $admin = $this->admin();

        $this->putJson('/api/password', [
            'current_password' => 'rahasia123',
            'new_password' => 'sandibaru456',
        ], $this->masuk($admin))->assertOk();

        $this->assertTrue(Hash::check('sandibaru456', $admin->fresh()->password));

        $this->postJson('/api/login', ['email' => 'admin@tes.test', 'password' => 'sandibaru456'])->assertOk();
        $this->postJson('/api/login', ['email' => 'admin@tes.test', 'password' => 'rahasia123'])->assertStatus(401);
    }

    public function test_kata_sandi_lama_yang_salah_ditolak(): void
    {
        $admin = $this->admin();

        $this->putJson('/api/password', [
            'current_password' => 'salah-salah',
            'new_password' => 'sandibaru456',
        ], $this->masuk($admin))
            ->assertStatus(422)
            ->assertJsonPath('message', 'Password lama salah.');

        $this->assertTrue(Hash::check('rahasia123', $admin->fresh()->password));
    }

    public function test_kata_sandi_baru_tidak_boleh_sama_atau_terlalu_pendek(): void
    {
        $header = $this->masuk($this->admin());

        $this->putJson('/api/password', ['current_password' => 'rahasia123', 'new_password' => 'rahasia123'], $header)
            ->assertStatus(422)->assertJsonValidationErrors(['new_password']);

        $this->putJson('/api/password', ['current_password' => 'rahasia123', 'new_password' => '123'], $header)
            ->assertStatus(422)->assertJsonValidationErrors(['new_password']);
    }

    public function test_ganti_kata_sandi_mencabut_token_perangkat_lain(): void
    {
        $admin = $this->admin();
        $lain = $admin->createToken('perangkat-lain');
        $header = $this->masuk($admin);

        $this->putJson('/api/password', [
            'current_password' => 'rahasia123',
            'new_password' => 'sandibaru456',
        ], $header)->assertOk();

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $lain->accessToken->id]);
        $this->assertSame(1, $admin->tokens()->count());
    }
}
