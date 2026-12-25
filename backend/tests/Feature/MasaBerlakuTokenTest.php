<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\TestCase;

// Sesi login tidak boleh berlaku selamanya: admin 4 jam, pengguna aplikasi 30 hari.
class MasaBerlakuTokenTest extends TestCase
{
    use RefreshDatabase;

    private function buat(bool $admin): User
    {
        $user = new User([
            'nama' => 'Pengguna Uji',
            'email' => ($admin ? 'admin' : 'budi') . '@tes.test',
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ]);
        $user->forceFill(['roles' => ['user'], 'is_admin' => $admin])->save();

        return $user;
    }

    private function masuk(string $email)
    {
        return $this->postJson('/api/login', ['email' => $email, 'password' => 'rahasia123']);
    }

    public function test_token_admin_berlaku_4_jam(): void
    {
        $this->buat(true);
        $this->masuk('admin@tes.test')->assertOk();

        $token = PersonalAccessToken::first();
        $this->assertEqualsWithDelta(now()->addHours(4)->timestamp, $token->expires_at->timestamp, 5);
    }

    public function test_token_pengguna_berlaku_30_hari(): void
    {
        $this->buat(false);
        $this->masuk('budi@tes.test')->assertOk();

        $token = PersonalAccessToken::first();
        $this->assertEqualsWithDelta(now()->addDays(30)->timestamp, $token->expires_at->timestamp, 5);
    }

    public function test_token_yang_sudah_lewat_masa_berlaku_ditolak(): void
    {
        $this->buat(true);
        $jwb = $this->masuk('admin@tes.test')->assertOk();
        $token = $jwb->json('data.token');

        $this->withToken($token)->getJson('/api/profile')->assertOk();

        $this->travel(9)->hours();
        // guard menyimpan pengguna dari permintaan sebelumnya; di tes perlu dilupakan
        $this->app['auth']->forgetGuards();

        $this->withToken($token)->getJson('/api/profile')->assertUnauthorized();
    }
}
