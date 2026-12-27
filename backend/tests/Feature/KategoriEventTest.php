<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Kategori;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KategoriEventTest extends TestCase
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

    private function admin(): User
    {
        return User::where('email', 'admin@tes.test')->first() ?? $this->akun('admin@tes.test', ['user'], true);
    }

    private function buatEvent(string $kategori, ?string $tipe = null): Event
    {
        $eo = User::where('email', 'eo@tes.test')->first() ?? $this->akun('eo@tes.test', ['user', 'event_organizer']);

        $event = new Event();
        $event->forceFill([
            'judul' => 'Event ' . $kategori,
            'deskripsi' => 'Deskripsi uji',
            'kategori' => $kategori,
            'tanggal' => now()->addDays(10)->toDateString(),
            'lokasi' => 'Aula',
            'harga' => 0,
            'kuota' => 50,
            'kuota_terjual' => 0,
            'status' => 'published',
            'tipe' => $tipe,
            'organizer_id' => $eo->id,
        ])->save();

        return $event;
    }

    // ===== daftar =====

    public function test_daftar_publik_berisi_lima_kategori_awal_tanpa_login(): void
    {
        $respon = $this->getJson('/api/kategori')->assertOk()->assertJsonCount(5, 'data');

        $this->assertSame(
            ['Musik', 'Olahraga', 'Seminar', 'Seni', 'Teknologi'],
            collect($respon->json('data'))->pluck('nama')->all(),
        );
        $this->assertSame('music_note', $respon->json('data.0.ikon'));
    }

    public function test_daftar_admin_memuat_jumlah_event_dan_hanya_untuk_admin(): void
    {
        $this->getJson('/api/admin/kategori')->assertUnauthorized();
        $this->actingAs($this->akun('mhs@tes.test'), 'sanctum')->getJson('/api/admin/kategori')->assertForbidden();

        $this->buatEvent('Seminar');
        $this->buatEvent('Seminar');

        $respon = $this->actingAs($this->admin(), 'sanctum')->getJson('/api/admin/kategori')->assertOk();
        $data = collect($respon->json('data'))->keyBy('nama');

        $this->assertSame(2, $data['Seminar']['jumlah_event']);
        $this->assertSame(0, $data['Musik']['jumlah_event']);
    }

    // ===== tambah =====

    public function test_admin_menambah_kategori_dan_muncul_di_daftar_publik(): void
    {
        $this->actingAs($this->admin(), 'sanctum')
            ->postJson('/api/admin/kategori', ['nama' => '  Kuliner   Kampus ', 'ikon' => 'restaurant'])
            ->assertCreated()
            ->assertJsonPath('data.nama', 'Kuliner Kampus')
            ->assertJsonPath('data.jumlah_event', 0);

        $nama = collect($this->getJson('/api/kategori')->json('data'))->pluck('nama');
        $this->assertSame('Kuliner Kampus', $nama->last());
        $this->assertCount(6, $nama);
    }

    public function test_bukan_admin_tidak_bisa_mengubah_kategori(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $musik = Kategori::cariNama('Musik');

        $this->postJson('/api/admin/kategori', ['nama' => 'Baru', 'ikon' => 'mic'])->assertUnauthorized();
        $this->actingAs($eo, 'sanctum')->postJson('/api/admin/kategori', ['nama' => 'Baru', 'ikon' => 'mic'])->assertForbidden();
        $this->actingAs($eo, 'sanctum')->putJson('/api/admin/kategori/' . $musik->id, ['nama' => 'X', 'ikon' => 'mic'])->assertForbidden();
        $this->actingAs($eo, 'sanctum')->deleteJson('/api/admin/kategori/' . $musik->id)->assertForbidden();

        $this->assertSame(5, Kategori::count());
    }

    public function test_nama_kosong_terlalu_pendek_atau_ikon_tidak_dikenal_ditolak(): void
    {
        $admin = $this->admin();

        $this->actingAs($admin, 'sanctum')->postJson('/api/admin/kategori', ['nama' => '', 'ikon' => 'mic'])
            ->assertStatus(422)->assertJsonValidationErrors('nama');
        $this->actingAs($admin, 'sanctum')->postJson('/api/admin/kategori', ['nama' => 'A', 'ikon' => 'mic'])
            ->assertStatus(422)->assertJsonValidationErrors('nama');
        $this->actingAs($admin, 'sanctum')->postJson('/api/admin/kategori', ['nama' => 'Baru', 'ikon' => 'bukan_ikon'])
            ->assertStatus(422)->assertJsonValidationErrors('ikon');
    }

    public function test_nama_kembar_ditolak_tanpa_membedakan_huruf(): void
    {
        $this->actingAs($this->admin(), 'sanctum')
            ->postJson('/api/admin/kategori', ['nama' => 'musik', 'ikon' => 'mic'])
            ->assertStatus(422)->assertJsonValidationErrors('nama');

        $this->assertSame(5, Kategori::count());
    }

    // ===== ubah =====

    public function test_ganti_nama_ikut_mengganti_kategori_event_dan_menjaga_tipe_event_lama(): void
    {
        $musik = Kategori::cariNama('Musik');
        $lama = $this->buatEvent('Musik'); // tipe kosong: dulu musik dianggap tiket
        $this->assertSame('tiket', $lama->tipeEfektif());

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson('/api/admin/kategori/' . $musik->id, ['nama' => 'Konser', 'ikon' => 'mic'])
            ->assertOk()
            ->assertJsonPath('data.nama', 'Konser')
            ->assertJsonPath('data.ikon', 'mic')
            ->assertJsonPath('data.jumlah_event', 1);

        $lama->refresh();
        $this->assertSame('Konser', $lama->kategori);
        $this->assertSame('tiket', $lama->tipeEfektif());
        $this->assertSame(0, Event::where('kategori', 'Musik')->count());
    }

    public function test_mengubah_ikon_saja_atau_huruf_besar_kecil_nama_sendiri_boleh(): void
    {
        $seni = Kategori::cariNama('Seni');
        $admin = $this->admin();

        $this->actingAs($admin, 'sanctum')->putJson('/api/admin/kategori/' . $seni->id, ['nama' => 'Seni', 'ikon' => 'camera_alt'])
            ->assertOk()->assertJsonPath('data.ikon', 'camera_alt');
        $this->actingAs($admin, 'sanctum')->putJson('/api/admin/kategori/' . $seni->id, ['nama' => 'SENI', 'ikon' => 'camera_alt'])
            ->assertOk()->assertJsonPath('data.nama', 'SENI');
    }

    public function test_ganti_nama_menjadi_nama_kategori_lain_ditolak(): void
    {
        $seni = Kategori::cariNama('Seni');

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson('/api/admin/kategori/' . $seni->id, ['nama' => 'Seminar', 'ikon' => 'palette'])
            ->assertStatus(422)->assertJsonValidationErrors('nama');
    }

    // ===== hapus =====

    public function test_kategori_yang_dipakai_event_tidak_bisa_dihapus(): void
    {
        $seminar = Kategori::cariNama('Seminar');
        $this->buatEvent('Seminar');

        $this->actingAs($this->admin(), 'sanctum')->deleteJson('/api/admin/kategori/' . $seminar->id)
            ->assertStatus(422)
            ->assertJsonPath('message', fn (string $m) => str_contains($m, 'dipakai 1 event'));

        $this->assertNotNull(Kategori::find($seminar->id));
    }

    public function test_kategori_kosong_bisa_dihapus(): void
    {
        $olahraga = Kategori::cariNama('Olahraga');

        $this->actingAs($this->admin(), 'sanctum')->deleteJson('/api/admin/kategori/' . $olahraga->id)->assertOk();

        $this->assertNull(Kategori::find($olahraga->id));
        $this->assertCount(4, $this->getJson('/api/kategori')->json('data'));
    }

    public function test_kategori_terakhir_tidak_bisa_dihapus(): void
    {
        $admin = $this->admin();
        Kategori::whereNotIn('nama', ['Seminar'])->delete();
        $seminar = Kategori::cariNama('Seminar');

        $this->actingAs($admin, 'sanctum')->deleteJson('/api/admin/kategori/' . $seminar->id)
            ->assertStatus(422)->assertJsonPath('message', 'Minimal harus ada satu kategori.');
    }

    // ===== event memakai daftar kategori =====

    private function dataEvent(string $kategori): array
    {
        return [
            'judul' => 'Lomba Uji',
            'deskripsi' => 'Deskripsi lomba',
            'kategori' => $kategori,
            'banner_url' => 'https://contoh.test/banner.jpg',
            'tanggal' => now()->addDays(14)->toDateString(),
            'lokasi' => 'Lapangan',
            'harga' => 0,
            'kuota' => 30,
            'tipe' => 'daftar',
        ];
    }

    public function test_event_boleh_memakai_kategori_baru_dan_ditolak_kalau_kategorinya_tidak_ada(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        Kategori::create(['nama' => 'Kuliner', 'ikon' => 'restaurant', 'urutan' => 6]);

        $this->actingAs($eo, 'sanctum')->postJson('/api/events', $this->dataEvent('Kuliner'))
            ->assertCreated()->assertJsonPath('data.kategori', 'Kuliner');

        $this->actingAs($eo, 'sanctum')->postJson('/api/events', $this->dataEvent('Tidak Ada'))
            ->assertStatus(422)->assertJsonValidationErrors('kategori');
    }

    public function test_kategori_event_disimpan_dengan_penulisan_yang_terdaftar(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);

        $this->actingAs($eo, 'sanctum')->postJson('/api/events', $this->dataEvent('seminar'))
            ->assertCreated()->assertJsonPath('data.kategori', 'Seminar');
    }

    public function test_kategori_yang_dihapus_tidak_bisa_dipakai_event_baru(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        Kategori::cariNama('Olahraga')->delete();

        $this->actingAs($eo, 'sanctum')->postJson('/api/events', $this->dataEvent('Olahraga'))
            ->assertStatus(422)->assertJsonValidationErrors('kategori');
    }
}
