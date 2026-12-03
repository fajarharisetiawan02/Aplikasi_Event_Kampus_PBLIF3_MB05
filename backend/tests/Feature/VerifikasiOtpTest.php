<?php

namespace Tests\Feature;

use App\Mail\OtpVerifikasi;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class VerifikasiOtpTest extends TestCase
{
    use RefreshDatabase;

    private function daftar(array $extra = [])
    {
        return $this->postJson('/api/register', array_merge([
            'nama' => 'Budi Mahasiswa',
            'email' => 'budi@tes.test',
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ], $extra));
    }

    // Kode OTP terakhir yang dikirim ke email itu.
    private function kodeDariEmail(string $email = 'budi@tes.test'): string
    {
        $kode = null;
        Mail::assertSent(OtpVerifikasi::class, function ($m) use (&$kode, $email) {
            if ($m->hasTo($email)) {
                $kode = $m->kode;
            }

            return true;
        });

        return $kode;
    }

    private function verifikasi(string $kode, string $email = 'budi@tes.test')
    {
        return $this->postJson('/api/verifikasi-otp', ['email' => $email, 'kode' => $kode]);
    }

    private function kodeSalah(string $benar): string
    {
        return $benar === '111111' ? '222222' : '111111';
    }

    // ===== NIM opsional =====

    public function test_daftar_tanpa_nim_berhasil_dan_kode_dikirim_ke_email(): void
    {
        Mail::fake();

        $this->daftar()->assertCreated()
            ->assertJsonPath('perlu_verifikasi', true)
            ->assertJsonPath('data.nim', null)
            ->assertJsonMissingPath('data.token');

        $this->assertDatabaseHas('users', ['email' => 'budi@tes.test', 'nim' => null]);
        Mail::assertSent(OtpVerifikasi::class, fn ($m) => $m->hasTo('budi@tes.test') && preg_match('/^[0-9]{6}$/', $m->kode) === 1);
    }

    public function test_daftar_dengan_nim_tetap_bisa_dan_nim_salah_ditolak(): void
    {
        Mail::fake();

        $this->daftar(['nim' => '3312511140'])->assertCreated()->assertJsonPath('data.nim', '3312511140');

        $this->daftar(['email' => 'lain@tes.test', 'nim' => 'abc'])
            ->assertStatus(422)->assertJsonValidationErrors('nim');
    }

    public function test_nim_tidak_boleh_kembar_tapi_akun_tanpa_nim_boleh_banyak(): void
    {
        Mail::fake();

        $this->daftar(['nim' => '3312511140'])->assertCreated();
        $this->daftar(['email' => 'dua@tes.test', 'nim' => '3312511140'])
            ->assertStatus(422)->assertJsonValidationErrors('nim');

        $this->daftar(['email' => 'tiga@tes.test'])->assertCreated();
        $this->daftar(['email' => 'empat@tes.test'])->assertCreated();
    }

    public function test_ubah_profil_tanpa_nim(): void
    {
        $user = User::unguarded(fn () => User::create([
            'nama' => 'Budi', 'email' => 'budi@tes.test', 'password' => 'rahasia123',
            'roles' => ['user'], 'is_admin' => false,
        ]));

        $this->actingAs($user, 'sanctum')
            ->putJson('/api/profile', ['nama' => 'Budi Baru', 'no_hp' => '081234567890'])
            ->assertOk()->assertJsonPath('data.nim', null);
    }

    // ===== login sebelum verifikasi =====

    public function test_login_ditolak_sebelum_email_diverifikasi(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();

        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'rahasia123'])
            ->assertForbidden()->assertJsonPath('perlu_verifikasi', true);
    }

    public function test_password_salah_tetap_401_pada_akun_yang_belum_diverifikasi(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();

        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'salah123'])
            ->assertStatus(401)->assertJsonMissingPath('perlu_verifikasi');
    }

    public function test_akun_lama_tanpa_kode_otp_tetap_bisa_login(): void
    {
        User::unguarded(fn () => User::create([
            'nama' => 'Akun Lama', 'email' => 'lama@tes.test', 'password' => 'rahasia123',
            'roles' => ['user'], 'is_admin' => false,
        ]));

        $this->postJson('/api/login', ['email' => 'lama@tes.test', 'password' => 'rahasia123'])
            ->assertOk()->assertJsonStructure(['data' => ['token']]);
    }

    // ===== verifikasi kode =====

    public function test_kode_benar_memverifikasi_akun_lalu_bisa_login(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();
        $kode = $this->kodeDariEmail();

        $this->verifikasi($kode)->assertOk();

        $user = User::where('email', 'budi@tes.test')->first();
        $this->assertNotNull($user->email_verified_at);
        $this->assertNull($user->otp_hash);

        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'rahasia123'])
            ->assertOk()->assertJsonStructure(['data' => ['token']]);
    }

    public function test_kode_salah_ditolak_dan_dihitung(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();
        $benar = $this->kodeDariEmail();

        $this->verifikasi($this->kodeSalah($benar))->assertStatus(422);

        $user = User::where('email', 'budi@tes.test')->first();
        $this->assertSame(1, (int) $user->otp_attempts);
        $this->assertNull($user->email_verified_at);
    }

    public function test_kode_harus_6_angka(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();

        $this->verifikasi('abc')->assertStatus(422)->assertJsonValidationErrors('kode');
    }

    public function test_lima_kode_salah_mengunci_sampai_kode_baru_diminta(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();
        $benar = $this->kodeDariEmail();

        for ($i = 0; $i < 5; $i++) {
            $this->verifikasi($this->kodeSalah($benar))->assertStatus(422);
        }

        // kode yang benar pun ditolak setelah terkunci
        $this->verifikasi($benar)->assertStatus(429);
        $this->assertNull(User::where('email', 'budi@tes.test')->first()->email_verified_at);

        // minta kode baru membuka kunci
        Mail::fake();
        $this->travel(61)->seconds();
        $this->postJson('/api/kirim-ulang-otp', ['email' => 'budi@tes.test'])->assertOk();
        $baru = $this->kodeDariEmail();

        $this->verifikasi($baru)->assertOk();
    }

    public function test_kode_kedaluwarsa_ditolak(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();
        $kode = $this->kodeDariEmail();

        $this->travel(11)->minutes();

        $this->verifikasi($kode)->assertStatus(422);
        $this->assertNull(User::where('email', 'budi@tes.test')->first()->email_verified_at);
    }

    public function test_verifikasi_email_tak_dikenal_ditolak(): void
    {
        $this->verifikasi('123456', 'tidakada@tes.test')->assertStatus(422);
    }

    // ===== kirim ulang =====

    public function test_kirim_ulang_ada_jeda_60_detik_dan_kode_lama_tidak_berlaku(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();
        $lama = $this->kodeDariEmail();

        $this->postJson('/api/kirim-ulang-otp', ['email' => 'budi@tes.test'])
            ->assertStatus(429)->assertJsonStructure(['tunggu_detik']);

        Mail::fake();
        $this->travel(61)->seconds();
        $this->postJson('/api/kirim-ulang-otp', ['email' => 'budi@tes.test'])->assertOk();
        $baru = $this->kodeDariEmail();

        if ($lama !== $baru) {
            $this->verifikasi($lama)->assertStatus(422);
        }
        $this->verifikasi($baru)->assertOk();
    }

    public function test_kirim_ulang_untuk_email_tak_dikenal_atau_sudah_terverifikasi_tidak_mengirim_apa_apa(): void
    {
        Mail::fake();

        $this->postJson('/api/kirim-ulang-otp', ['email' => 'tidakada@tes.test'])->assertOk();

        User::unguarded(fn () => User::create([
            'nama' => 'Akun Lama', 'email' => 'lama@tes.test', 'password' => 'rahasia123',
            'roles' => ['user'], 'is_admin' => false,
        ]));
        $this->postJson('/api/kirim-ulang-otp', ['email' => 'lama@tes.test'])->assertOk();

        Mail::assertNothingSent();
    }

    // ===== daftar ulang sebelum verifikasi =====

    public function test_email_yang_belum_diverifikasi_boleh_daftar_ulang_dan_data_diperbarui(): void
    {
        Mail::fake();
        $this->daftar(['nim' => '3312511140'])->assertCreated();
        $lama = $this->kodeDariEmail();

        Mail::fake();
        $this->travel(61)->seconds();

        // NIM milik akun itu sendiri tidak dianggap kembar
        $this->daftar(['nama' => 'Nama Baru', 'nim' => '3312511140', 'password' => 'baru12345'])->assertCreated();

        $this->assertSame(1, User::where('email', 'budi@tes.test')->count());
        $this->assertSame('Nama Baru', User::where('email', 'budi@tes.test')->first()->nama);

        $baru = $this->kodeDariEmail();
        if ($lama !== $baru) {
            $this->verifikasi($lama)->assertStatus(422);
        }
        $this->verifikasi($baru)->assertOk();

        // password lama tidak berlaku, password baru berlaku
        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'rahasia123'])->assertStatus(401);
        $this->postJson('/api/login', ['email' => 'budi@tes.test', 'password' => 'baru12345'])->assertOk();
    }

    public function test_daftar_ulang_terlalu_cepat_ditolak(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();

        $this->daftar(['nama' => 'Nama Baru'])->assertStatus(429)->assertJsonStructure(['tunggu_detik']);
        $this->assertSame('Budi Mahasiswa', User::where('email', 'budi@tes.test')->first()->nama);
    }

    public function test_email_yang_sudah_diverifikasi_tidak_bisa_daftar_lagi(): void
    {
        Mail::fake();
        $this->daftar()->assertCreated();
        $this->verifikasi($this->kodeDariEmail())->assertOk();

        $this->travel(61)->seconds();
        $this->daftar(['nama' => 'Orang Lain'])
            ->assertStatus(422)->assertJsonValidationErrors('email');
        $this->assertSame('Budi Mahasiswa', User::where('email', 'budi@tes.test')->first()->nama);
    }

    public function test_nim_milik_akun_lain_tetap_ditolak_saat_daftar_ulang(): void
    {
        Mail::fake();
        $this->daftar(['email' => 'lain@tes.test', 'nim' => '3312511140'])->assertCreated();
        $this->daftar()->assertCreated();

        $this->travel(61)->seconds();
        $this->daftar(['nim' => '3312511140'])->assertStatus(422)->assertJsonValidationErrors('nim');
    }
}
