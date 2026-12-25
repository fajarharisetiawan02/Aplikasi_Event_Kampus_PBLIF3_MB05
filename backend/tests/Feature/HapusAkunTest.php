<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Registration;
use App\Models\User;
use App\Support\Waktu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class HapusAkunTest extends TestCase
{
    use RefreshDatabase;

    private function akun(string $email): User
    {
        return User::unguarded(fn () => User::create([
            'nama' => 'Uji', 'email' => $email, 'password' => Hash::make('rahasia123'), 'roles' => ['user'],
        ]));
    }

    private function event(User $eo, int $selisihHari): Event
    {
        $event = new Event();
        $event->forceFill([
            'organizer_id' => $eo->id, 'judul' => 'Seminar', 'kategori' => 'Seminar', 'deskripsi' => 'Uji',
            'tanggal' => Waktu::hariIni()->addDays($selisihHari)->toDateString(), 'lokasi' => 'Aula',
            'harga' => 50000, 'kuota' => 10, 'status' => 'published',
        ])->save();

        return $event;
    }

    private function tiket(Event $event, User $user, string $metode): void
    {
        Registration::create([
            'user_id' => $user->id, 'event_id' => $event->id, 'kode' => 'EVT-' . strtoupper(substr(md5(uniqid()), 0, 8)),
            'jumlah' => 1, 'total_harga' => 50000, 'metode' => $metode, 'status' => 'lunas',
        ]);
    }

    private function hapus(User $user)
    {
        return $this->actingAs($user, 'sanctum')->deleteJson('/api/profile', ['password' => 'rahasia123']);
    }

    public function test_penyelenggara_dengan_peserta_tidak_bisa_hapus_akun(): void
    {
        $eo = $this->akun('eo@tes.test');
        $event = $this->event($eo, -5);
        $this->tiket($event, $this->akun('mhs@tes.test'), 'cash');

        $this->hapus($eo)->assertUnprocessable();

        $this->assertDatabaseHas('events', ['id' => $event->id]);
    }

    public function test_peserta_dengan_tiket_aktif_atau_qris_tidak_bisa_hapus_akun(): void
    {
        $eo = $this->akun('eo@tes.test');
        $aktif = $this->akun('aktif@tes.test');
        $qris = $this->akun('qris@tes.test');
        $this->tiket($this->event($eo, 5), $aktif, 'cash');
        $this->tiket($this->event($eo, -5), $qris, 'qris');

        $this->hapus($aktif)->assertUnprocessable();
        $this->hapus($qris)->assertUnprocessable();
    }

    public function test_akun_tanpa_tanggungan_tetap_bisa_dihapus(): void
    {
        $eo = $this->akun('eo@tes.test');
        $lama = $this->akun('lama@tes.test');
        $this->tiket($this->event($eo, -5), $lama, 'cash');
        $kosong = $this->akun('kosong@tes.test');

        $this->hapus($lama)->assertOk();
        $this->hapus($kosong)->assertOk();
    }
}
