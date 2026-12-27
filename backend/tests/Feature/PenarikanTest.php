<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Notifikasi;
use App\Models\Penarikan;
use App\Models\Registration;
use App\Models\User;
use App\Support\HariKerja;
use App\Support\Waktu;
use Carbon\Carbon;
use App\Mail\KeputusanAdmin;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PenarikanTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        Carbon::setTestNow(); // jangan biarkan jam palsu bocor ke tes lain
        parent::tearDown();
    }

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

    private function eo(string $email = 'eo@tes.test'): User
    {
        return $this->akun($email, ['user', 'event_organizer']);
    }

    private function admin(): User
    {
        return $this->akun('admin@tes.test', ['user'], true);
    }

    // Event milik $eo dengan beberapa tiket terjual: lunas 2 x 50.000, hadir 1 x 50.000, sisanya belum dihitung.
    // Secara bawaan event sudah selesai (tanggalnya lewat), jadi hasil penjualannya bisa ditarik.
    private function eventDenganPenjualan(User $eo, bool $selesai = true, string $judul = 'Seminar AI', string $status = 'published'): Event
    {
        $event = new Event();
        $event->forceFill([
            'judul' => $judul,
            'deskripsi' => 'Uji',
            'kategori' => 'Seminar',
            'tanggal' => ($selesai ? now()->subDays(3) : now()->addDays(5))->toDateString(),
            'lokasi' => 'Aula',
            'harga' => 50000,
            'kuota' => 100,
            'kuota_terjual' => 0,
            'status' => $status,
            'organizer_id' => $eo->id,
        ])->save();

        $awalan = $eo->id . '-' . $event->id;
        $this->daftar($this->akun($awalan . '-a@pembeli.test'), $event, 'lunas', 2);
        $this->daftar($this->akun($awalan . '-b@pembeli.test'), $event, 'hadir');
        $this->daftar($this->akun($awalan . '-c@pembeli.test'), $event, 'menunggu_pembayaran');
        $this->daftar($this->akun($awalan . '-d@pembeli.test'), $event, 'dibatalkan');

        return $event;
    }

    private function daftar(User $user, Event $event, string $status, int $jumlah = 1): Registration
    {
        return Registration::create([
            'user_id' => $user->id,
            'event_id' => $event->id,
            'kode' => 'EVT-' . strtoupper(substr(md5(uniqid('', true)), 0, 8)),
            'jumlah' => $jumlah,
            'total_harga' => $event->harga * $jumlah,
            'metode' => 'qris',
            'status' => $status,
        ]);
    }

    private function payload(array $timpa = []): array
    {
        return array_merge([
            'nominal' => 100000,
            'bank' => 'BCA',
            'nomor_rekening' => '1234567890',
            'atas_nama' => 'Budi Santoso',
        ], $timpa);
    }

    public function test_butuh_login_dan_hanya_penyelenggara(): void
    {
        $this->getJson('/api/penarikan')->assertUnauthorized();
        $this->postJson('/api/penarikan', $this->payload())->assertUnauthorized();

        Sanctum::actingAs($this->akun('mhs@tes.test'));
        $this->getJson('/api/penarikan')->assertForbidden();
        $this->postJson('/api/penarikan', $this->payload())->assertForbidden();
    }

    public function test_saldo_hanya_menghitung_tiket_yang_sudah_dibayar(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);

        // Penjualan penyelenggara lain tidak ikut terhitung.
        $this->eventDenganPenjualan($this->eo('eo2@tes.test'));

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertOk()
            ->assertJsonPath('data.saldo.pendapatan_kotor', 150000)
            ->assertJsonPath('data.saldo.pendapatan_bersih', 150000)
            ->assertJsonPath('data.saldo.saldo_tersedia', 150000)
            ->assertJsonPath('data.saldo.dalam_proses', 0)
            ->assertJsonPath('data.riwayat', []);
    }

    public function test_biaya_layanan_mengurangi_saldo(): void
    {
        config(['penarikan.biaya_persen' => 10]);

        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertOk()
            ->assertJsonPath('data.saldo.pendapatan_kotor', 150000)
            ->assertJsonPath('data.saldo.biaya_layanan', 15000)
            ->assertJsonPath('data.saldo.saldo_tersedia', 135000);
    }

    public function test_ajukan_penarikan_mengurangi_saldo_dan_memberi_tahu_admin(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        $admin = $this->admin();

        Sanctum::actingAs($eo);
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 100000]))
            ->assertCreated()
            ->assertJsonPath('data.status', 'menunggu')
            ->assertJsonPath('data.nominal', 100000)
            ->assertJsonPath('saldo.saldo_tersedia', 50000)
            ->assertJsonPath('saldo.dalam_proses', 100000);

        $this->assertDatabaseHas('penarikan', ['user_id' => $eo->id, 'nominal' => 100000, 'status' => 'menunggu']);
        $this->assertDatabaseHas('notifikasi', ['user_id' => $admin->id, 'jenis' => 'penarikan_baru']);
    }

    public function test_tidak_boleh_menarik_lebih_dari_saldo(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);

        Sanctum::actingAs($eo);
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 150001]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('nominal');

        // Dua pengajuan yang jumlahnya melewati saldo: yang kedua ditolak.
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 100000]))->assertCreated();
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 60000]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('nominal');

        $this->assertSame(1, Penarikan::count());
    }

    public function test_validasi_nominal_dan_rekening(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);

        $this->postJson('/api/penarikan', $this->payload(['nominal' => 5000]))
            ->assertUnprocessable()->assertJsonValidationErrors('nominal');
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 'abc']))
            ->assertUnprocessable()->assertJsonValidationErrors('nominal');
        $this->postJson('/api/penarikan', $this->payload(['nomor_rekening' => '12ab-34']))
            ->assertUnprocessable()->assertJsonValidationErrors('nomor_rekening');
        $this->postJson('/api/penarikan', $this->payload(['bank' => '']))
            ->assertUnprocessable()->assertJsonValidationErrors('bank');
        $this->postJson('/api/penarikan', $this->payload(['atas_nama' => '']))
            ->assertUnprocessable()->assertJsonValidationErrors('atas_nama');

        $this->assertSame(0, Penarikan::count());
    }

    public function test_penyelenggara_membatalkan_pengajuan_dan_saldo_kembali(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);

        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload(['nominal' => 150000]))->json('data.id');

        $this->putJson("/api/penarikan/{$id}/batal")
            ->assertOk()
            ->assertJsonPath('data.status', 'dibatalkan')
            ->assertJsonPath('saldo.saldo_tersedia', 150000);

        // Pengajuan yang sudah dibatalkan tidak bisa dibatalkan lagi.
        $this->putJson("/api/penarikan/{$id}/batal")->assertStatus(409);
    }

    public function test_pengajuan_milik_orang_lain_tidak_bisa_dibatalkan(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        Sanctum::actingAs($this->eo('eo2@tes.test'));
        $this->putJson("/api/penarikan/{$id}/batal")->assertForbidden();
        $this->assertSame('menunggu', Penarikan::find($id)->status);
    }

    public function test_admin_menyetujui_lalu_mencairkan(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        Sanctum::actingAs($this->admin());

        // Belum disetujui, belum bisa dicairkan.
        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => 'TRX-001'])->assertStatus(409);

        $this->putJson("/api/admin/penarikan/{$id}/setujui")
            ->assertOk()
            ->assertJsonPath('data.status', 'disetujui');

        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => 'TRX-001'])
            ->assertOk()
            ->assertJsonPath('data.status', 'dicairkan');

        $penarikan = Penarikan::find($id);
        $this->assertNotNull($penarikan->dicairkan_at);
        $this->assertNotNull($penarikan->diproses_oleh);

        $this->assertDatabaseHas('notifikasi', ['user_id' => $eo->id, 'jenis' => 'penarikan_disetujui']);
        $this->assertDatabaseHas('notifikasi', ['user_id' => $eo->id, 'jenis' => 'penarikan_dicairkan']);

        // Dana yang sudah dicairkan tetap mengurangi saldo.
        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertJsonPath('data.saldo.sudah_dicairkan', 100000)
            ->assertJsonPath('data.saldo.saldo_tersedia', 50000);
    }

    public function test_pengajuan_tidak_bisa_diproses_dua_kali(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        Sanctum::actingAs($this->admin());
        $this->putJson("/api/admin/penarikan/{$id}/setujui")->assertOk();
        $this->putJson("/api/admin/penarikan/{$id}/setujui")->assertStatus(409);
        $this->putJson("/api/admin/penarikan/{$id}/tolak", ['catatan' => 'Data rekening salah'])->assertStatus(409);

        $this->assertSame('disetujui', Penarikan::find($id)->status);
    }

    public function test_penolakan_wajib_alasan_dan_mengembalikan_saldo(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload(['nominal' => 150000]))->json('data.id');

        Sanctum::actingAs($this->admin());
        $this->putJson("/api/admin/penarikan/{$id}/tolak")
            ->assertUnprocessable()->assertJsonValidationErrors('catatan');

        $this->putJson("/api/admin/penarikan/{$id}/tolak", ['catatan' => 'Nama rekening tidak sesuai'])
            ->assertOk()
            ->assertJsonPath('data.status', 'ditolak')
            ->assertJsonPath('data.catatan_admin', 'Nama rekening tidak sesuai');

        $notif = Notifikasi::where('user_id', $eo->id)->where('jenis', 'penarikan_ditolak')->first();
        $this->assertNotNull($notif);
        $this->assertStringContainsString('Nama rekening tidak sesuai', $notif->pesan);

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')->assertJsonPath('data.saldo.saldo_tersedia', 150000);
    }

    public function test_hanya_admin_yang_bisa_melihat_dan_memproses(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        $this->getJson('/api/admin/penarikan')->assertForbidden();
        $this->putJson("/api/admin/penarikan/{$id}/setujui")->assertForbidden();
        $this->putJson("/api/admin/penarikan/{$id}/tolak", ['catatan' => 'Tes'])->assertForbidden();
        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => 'TRX-001'])->assertForbidden();

        $this->assertSame('menunggu', Penarikan::find($id)->status);
    }

    public function test_daftar_admin_memuat_ringkasan_dan_bisa_disaring(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $a = $this->postJson('/api/penarikan', $this->payload(['nominal' => 50000]))->json('data.id');
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 40000]))->assertCreated();

        Sanctum::actingAs($this->admin());
        $this->putJson("/api/admin/penarikan/{$a}/setujui")->assertOk();

        $this->getJson('/api/admin/penarikan')
            ->assertOk()
            ->assertJsonPath('data.ringkasan.menunggu', 1)
            ->assertJsonPath('data.ringkasan.disetujui', 1)
            ->assertJsonPath('data.ringkasan.nominal_menunggu', 40000)
            ->assertJsonPath('data.ringkasan.nominal_disetujui', 50000)
            ->assertJsonCount(2, 'data.baris')
            ->assertJsonPath('data.baris.0.penyelenggara.email', 'eo@tes.test');

        $this->getJson('/api/admin/penarikan?status=disetujui')
            ->assertOk()
            ->assertJsonCount(1, 'data.baris')
            ->assertJsonPath('data.baris.0.id', $a);

        $this->getJson('/api/admin/penarikan?status=ngawur')->assertUnprocessable();
    }

    public function test_penjualan_event_yang_belum_selesai_tertahan_dan_tidak_bisa_ditarik(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);                                  // selesai: 150.000
        $this->eventDenganPenjualan($eo, false, 'Konser Kampus');          // belum selesai: 150.000

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertOk()
            ->assertJsonPath('data.saldo.pendapatan_kotor', 150000)
            ->assertJsonPath('data.saldo.tertahan', 150000)
            ->assertJsonPath('data.saldo.saldo_tersedia', 150000)
            ->assertJsonPath('data.saldo.hari_kerja_cair', 7);

        // Menarik lebih dari saldo tersedia ditolak, dan pesannya menyebut dana yang tertahan.
        $this->postJson('/api/penarikan', $this->payload(['nominal' => 200000]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('nominal');
        $this->assertStringContainsString(
            'tertahan',
            $this->postJson('/api/penarikan', $this->payload(['nominal' => 200000]))->json('errors.nominal.0')
        );

        $this->assertSame(0, Penarikan::count());
    }

    public function test_event_yang_baru_berlalu_kemarin_sudah_dianggap_selesai_dan_event_hari_ini_belum(): void
    {
        $eo = $this->eo();

        $kemarin = $this->eventDenganPenjualan($eo, true, 'Kemarin');
        $kemarin->forceFill(['tanggal' => Waktu::hariIni()->subDay()->toDateString()])->save();

        $hariIni = $this->eventDenganPenjualan($eo, false, 'Hari Ini');
        $hariIni->forceFill(['tanggal' => Waktu::hariIni()->toDateString()])->save();

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertJsonPath('data.saldo.saldo_tersedia', 150000)
            ->assertJsonPath('data.saldo.tertahan', 150000);
    }

    public function test_event_dianggap_selesai_menurut_waktu_wib_bukan_utc(): void
    {
        $eo = $this->eo();
        $event = $this->eventDenganPenjualan($eo, true, 'Tengah Malam WIB');
        $event->forceFill(['tanggal' => '2026-12-14'])->save();

        // 18.00 UTC tanggal 14 = 01.00 WIB tanggal 15: event tanggal 14 sudah selesai.
        Carbon::setTestNow(Carbon::parse('2026-12-14 18:00:00', 'UTC'));
        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertJsonPath('data.saldo.saldo_tersedia', 150000)
            ->assertJsonPath('data.saldo.tertahan', 0);

        // 16.00 UTC tanggal 14 = 23.00 WIB tanggal 14: event tanggal 14 belum selesai.
        Carbon::setTestNow(Carbon::parse('2026-12-14 16:00:00', 'UTC'));
        $this->getJson('/api/penarikan')
            ->assertJsonPath('data.saldo.saldo_tersedia', 0)
            ->assertJsonPath('data.saldo.tertahan', 150000);
    }

    public function test_event_yang_dibatalkan_tidak_masuk_saldo(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo, true, 'Batal Selesai', 'cancelled');
        $this->eventDenganPenjualan($eo, false, 'Batal Nanti', 'cancelled');

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')
            ->assertJsonPath('data.saldo.saldo_tersedia', 0)
            ->assertJsonPath('data.saldo.tertahan', 0);

        $this->postJson('/api/penarikan', $this->payload())->assertUnprocessable();
    }

    public function test_hari_kerja_melewati_sabtu_dan_minggu(): void
    {
        // Jumat 11 Des 2026 + 7 hari kerja = Selasa 22 Des 2026
        $this->assertSame('2026-12-22', HariKerja::tambah(Carbon::parse('2026-12-11'), 7)->toDateString());
        // Sabtu dihitung mulai Senin berikutnya
        $this->assertSame('2026-12-22', HariKerja::tambah(Carbon::parse('2026-12-12'), 7)->toDateString());
        // Senin + 5 hari kerja = Senin berikutnya
        $this->assertSame('2026-12-21', HariKerja::tambah(Carbon::parse('2026-12-14'), 5)->toDateString());
        $this->assertSame('2026-12-14', HariKerja::tambah(Carbon::parse('2026-12-14'), 0)->toDateString());
    }

    public function test_pengajuan_punya_tenggat_cair_tujuh_hari_kerja(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-11 10:00:00')); // Jumat

        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);

        $this->postJson('/api/penarikan', $this->payload())
            ->assertCreated()
            ->assertJsonPath('data.tenggat', '2026-12-22')
            ->assertJsonPath('data.terlambat', false);

        Carbon::setTestNow();
    }

    public function test_pengajuan_yang_lewat_tenggat_ditandai_terlambat_sampai_dicairkan(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);

        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');
        $lama = Carbon::parse('2026-12-01 09:00:00'); // Selasa; tenggat 7 hari kerja = Kamis 10 Des
        Penarikan::whereKey($id)->update(['created_at' => $lama, 'updated_at' => $lama]);

        Carbon::setTestNow(Carbon::parse('2026-12-10 08:00:00'));
        Sanctum::actingAs($this->admin());

        $this->getJson('/api/admin/penarikan')
            ->assertJsonPath('data.baris.0.tenggat', '2026-12-10')
            ->assertJsonPath('data.baris.0.terlambat', false)
            ->assertJsonPath('data.ringkasan.terlambat', 0);

        Carbon::setTestNow(Carbon::parse('2026-12-11 08:00:00'));
        $this->getJson('/api/admin/penarikan')
            ->assertJsonPath('data.baris.0.terlambat', true)
            ->assertJsonPath('data.ringkasan.terlambat', 1);

        // Setelah dicairkan, tidak lagi dianggap terlambat.
        $this->putJson("/api/admin/penarikan/{$id}/setujui")->assertOk();
        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => 'TRX-001'])->assertOk();
        $this->getJson('/api/admin/penarikan')
            ->assertJsonPath('data.baris.0.terlambat', false)
            ->assertJsonPath('data.ringkasan.terlambat', 0);

        Carbon::setTestNow();
    }

    public function test_mencairkan_wajib_mengisi_referensi_transfer_dan_tampil_ke_penyelenggara(): void
    {
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        Sanctum::actingAs($this->admin());
        $this->putJson("/api/admin/penarikan/{$id}/setujui")->assertOk();

        // Tanpa referensi ditolak dan statusnya tidak berubah.
        $this->putJson("/api/admin/penarikan/{$id}/cairkan")
            ->assertUnprocessable()
            ->assertJsonValidationErrors('referensi');
        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => 'ab'])->assertUnprocessable();
        $this->assertSame(Penarikan::DISETUJUI, Penarikan::find($id)->status);

        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => '  BCA-20261214-778  '])
            ->assertOk()
            ->assertJsonPath('data.referensi', 'BCA-20261214-778');

        Sanctum::actingAs($eo);
        $this->getJson('/api/penarikan')->assertJsonPath('data.riwayat.0.referensi', 'BCA-20261214-778');
    }

    public function test_setujui_dan_cairkan_mengirim_email_ke_penyelenggara(): void
    {
        Mail::fake();
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        Sanctum::actingAs($this->admin());
        $this->putJson("/api/admin/penarikan/{$id}/setujui")->assertOk();
        $this->putJson("/api/admin/penarikan/{$id}/cairkan", ['referensi' => 'TRX-001'])->assertOk();
        app()->terminate();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo($eo->email) && $m->label === 'Disetujui');
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo($eo->email)
            && $m->label === 'Dicairkan'
            && str_contains($m->isi, '7890')          // hanya 4 angka terakhir rekening
            && ! str_contains($m->isi, '1234567890')
            && str_contains($m->isi, 'TRX-001'));
    }

    public function test_penolakan_penarikan_mengirim_email_berisi_alasan(): void
    {
        Mail::fake();
        $eo = $this->eo();
        $this->eventDenganPenjualan($eo);
        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/penarikan', $this->payload())->json('data.id');

        Sanctum::actingAs($this->admin());
        $this->putJson("/api/admin/penarikan/{$id}/tolak", ['catatan' => 'Nama rekening tidak sesuai'])->assertOk();
        app()->terminate();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo($eo->email)
            && $m->disetujui === false && $m->alasan === 'Nama rekening tidak sesuai');
    }
}
