<?php

namespace Tests\Feature;

use App\Mail\OtpResetSandi;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

// Lupa kata sandi: kode 6 angka dikirim ke email, lalu dipakai untuk mengatur kata sandi baru.
class LupaSandiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Cache::flush();
        Mail::fake();
    }

    private function buat(array $extra = [], bool $admin = false): User
    {
        $user = new User(array_merge([
            'nama' => 'Budi Mahasiswa',
            'email' => 'budi@tes.test',
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ], $extra));
        $user->forceFill(['roles' => ['user'], 'is_admin' => $admin, 'email_verified_at' => now()])->save();

        return $user;
    }

    private function minta(string $email = 'budi@tes.test')
    {
        return $this->postJson('/api/lupa-sandi', ['email' => $email]);
    }

    private function kode(string $email = 'budi@tes.test'): string
    {
        $kode = null;
        Mail::assertSent(OtpResetSandi::class, function ($m) use (&$kode, $email) {
            if ($m->hasTo($email)) {
                $kode = $m->kode;
            }

            return true;
        });

        return $kode;
    }

    private function atur(string $kode, string $sandi = 'sandibaru1', string $email = 'budi@tes.test')
    {
        return $this->postJson('/api/atur-ulang-sandi', ['email' => $email, 'kode' => $kode, 'password' => $sandi]);
    }

    public function test_kode_dikirim_dan_kata_sandi_bisa_diganti(): void
    {
        $user = $this->buat();

        $this->minta()->assertOk();
        $kode = $this->kode();
        $this->assertMatchesRegularExpression('/^[0-9]{6}$/', $kode);

        $this->atur($kode)->assertOk();

        $this->assertTrue(Hash::check('sandibaru1', $user->fresh()->password));
        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'sandibaru1'])->assertOk();
        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'rahasia123'])->assertUnauthorized();
    }

    public function test_email_tidak_dikenal_dijawab_sama_dan_tidak_dikirimi_email(): void
    {
        $this->minta('tidakada@tes.test')
            ->assertOk()
            ->assertJsonPath('message', 'Jika email terdaftar, kode atur ulang dikirim ke email itu.');

        Mail::assertNothingSent();
    }

    public function test_admin_dan_akun_belum_verifikasi_tidak_dikirimi_kode(): void
    {
        $this->buat(['email' => 'admin@tes.test'], true);
        $belum = $this->buat(['email' => 'baru@tes.test']);
        $belum->forceFill(['otp_hash' => Hash::make('123456')])->save();

        $this->minta('admin@tes.test')->assertOk();
        $this->minta('baru@tes.test')->assertOk();

        Mail::assertNothingSent();
    }

    public function test_kode_salah_ditolak_dan_dibatasi_lima_kali(): void
    {
        $user = $this->buat();
        $this->minta()->assertOk();
        $kode = $this->kode();
        $salah = $kode === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->atur($salah)->assertStatus(422);
        }

        // setelah 5 kali salah, kode yang benar pun tidak diterima
        $this->atur($kode)->assertStatus(429);
        $this->assertTrue(Hash::check('rahasia123', $user->fresh()->password));
    }

    public function test_kode_kedaluwarsa_ditolak(): void
    {
        $this->buat();
        $this->minta()->assertOk();
        $kode = $this->kode();

        $this->travel(16)->minutes();

        $this->atur($kode)->assertStatus(422);
    }

    public function test_kode_hanya_bisa_dipakai_sekali(): void
    {
        $this->buat();
        $this->minta()->assertOk();
        $kode = $this->kode();

        $this->atur($kode)->assertOk();
        $this->atur($kode, 'sandilain22')->assertStatus(422);
    }

    public function test_permintaan_kode_berulang_dibatasi_jeda(): void
    {
        $this->buat();

        $this->minta()->assertOk();
        $this->minta()->assertStatus(429)->assertJsonStructure(['tunggu_detik']);

        $this->travel(61)->seconds();
        $this->minta()->assertOk();
    }

    public function test_semua_sesi_lama_dicabut_setelah_kata_sandi_diganti(): void
    {
        $user = $this->buat();
        $user->createToken('mobile');
        $this->assertSame(1, $user->tokens()->count());

        $this->minta()->assertOk();
        $this->atur($this->kode())->assertOk();

        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_kata_sandi_baru_minimal_enam_karakter(): void
    {
        $this->buat();
        $this->minta()->assertOk();

        $this->atur($this->kode(), '123')->assertStatus(422);
    }
}
