<?php

namespace Tests\Feature;

use App\Mail\KeputusanAdmin;
use App\Models\Event;
use App\Models\Notifikasi;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class UbahJadwalDanKuotaTest extends TestCase
{
    use RefreshDatabase;

    private function siapkan(): array
    {
        Mail::fake();

        $akun = function (string $email, array $peran) {
            $user = new User();
            $user->forceFill(['nama' => 'Uji', 'email' => $email, 'password' => 'rahasia123', 'roles' => $peran])->save();

            return $user;
        };
        $penyelenggara = $akun('eo@tes.test', ['user', 'event_organizer']);

        \App\Models\Kategori::firstOrCreate(['nama' => 'Seminar']);

        $event = (new Event)->forceFill([
            'organizer_id' => $penyelenggara->id,
            'judul' => 'Seminar Data',
            'deskripsi' => 'Uji',
            'kategori' => 'Seminar',
            'banner_url' => 'assets/banner.png',
            'tanggal' => now()->addDays(10)->toDateString(),
            'lokasi' => 'Aula',
            'harga' => 0,
            'kuota' => 20,
            'kuota_terjual' => 2,
            'status' => 'published',
            'tipe' => 'daftar',
        ]);
        $event->save();

        $peserta = $akun('mhs@tes.test', ['user']);
        $reg = (new Registration)->forceFill([
            'user_id' => $peserta->id,
            'event_id' => $event->id,
            'kode' => 'TKT-UBAH-1',
            'jumlah' => 1,
            'total_harga' => 0,
            'metode' => 'cash',
            'status' => 'lunas',
        ]);
        $reg->save();

        Sanctum::actingAs($penyelenggara);

        return [$event, $peserta];
    }

    private function isian(Event $event, array $ubah = []): array
    {
        return $ubah + [
            'judul' => $event->judul,
            'deskripsi' => $event->deskripsi,
            'kategori' => $event->kategori,
            'banner_url' => $event->banner_url,
            'tanggal' => $event->tanggal->toDateString(),
            'lokasi' => $event->lokasi,
            'harga' => 0,
            'kuota' => 20,
        ];
    }

    public function test_peserta_dikabari_saat_tanggal_atau_lokasi_berubah(): void
    {
        [$event, $peserta] = $this->siapkan();

        $this->putJson("/api/events/{$event->id}", $this->isian($event, ['lokasi' => 'Gedung Utama']))->assertOk();

        $this->assertSame(1, Notifikasi::where('user_id', $peserta->id)->where('jenis', 'jadwal_berubah')->count());
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo($peserta->email)
            && $m->subjek === 'Jadwal event berubah: Seminar Data');
    }

    public function test_tidak_ada_kabar_kalau_jadwal_tetap(): void
    {
        [$event] = $this->siapkan();

        $this->putJson("/api/events/{$event->id}", $this->isian($event, ['deskripsi' => 'Deskripsi baru']))->assertOk();

        $this->assertSame(0, Notifikasi::where('jenis', 'jadwal_berubah')->count());
        Mail::assertNothingSent();
    }

    public function test_kuota_tidak_boleh_di_bawah_jumlah_pendaftar(): void
    {
        [$event] = $this->siapkan();

        $this->putJson("/api/events/{$event->id}", $this->isian($event, ['kuota' => 1]))
            ->assertStatus(422)
            ->assertJsonValidationErrors('kuota');
        $this->putJson("/api/events/{$event->id}", $this->isian($event, ['kuota' => 2]))->assertOk();
    }
}
