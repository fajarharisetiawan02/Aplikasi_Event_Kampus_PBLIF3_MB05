<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Notifikasi;
use App\Models\Registration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotifikasiTest extends TestCase
{
    use RefreshDatabase;

    private int $urutNim = 3312511200;

    private function akun(string $email, array $roles = ['user'], bool $admin = false): User
    {
        $user = new User([
            'nama' => 'Akun ' . $email,
            'email' => $email,
            'nim' => $admin ? null : (string) ++$this->urutNim,
            'no_hp' => '081234567890',
            'password' => 'rahasia123',
        ]);
        $user->forceFill(['roles' => $roles, 'is_admin' => $admin])->save();

        return $user;
    }

    private function buatEvent(User $eo, string $status = 'published', int $harga = 50000): Event
    {
        $event = new Event();
        $event->forceFill([
            'judul' => 'Event Uji',
            'deskripsi' => 'Deskripsi uji',
            'kategori' => 'Seminar',
            'tanggal' => now()->addDays(10)->toDateString(),
            'lokasi' => 'Aula',
            'harga' => $harga,
            'kuota' => 100,
            'kuota_terjual' => 0,
            'status' => $status,
            'organizer_id' => $eo->id,
        ])->save();

        return $event;
    }

    private function daftar(User $user, Event $event, string $status): Registration
    {
        return Registration::create([
            'user_id' => $user->id,
            'event_id' => $event->id,
            'kode' => 'EVT-' . strtoupper(substr(md5(uniqid('', true)), 0, 8)),
            'jumlah' => 1,
            'total_harga' => $event->harga,
            'metode' => 'cash',
            'status' => $status,
        ]);
    }

    private function jenis(User $user): array
    {
        return Notifikasi::where('user_id', $user->id)->pluck('jenis')->all();
    }

    public function test_harus_login(): void
    {
        $this->getJson('/api/notifikasi')->assertUnauthorized();
        $this->getJson('/api/notifikasi/jumlah')->assertUnauthorized();
    }

    public function test_daftar_hanya_milik_sendiri_dan_menghitung_belum_dibaca(): void
    {
        $a = $this->akun('a@tes.test');
        $b = $this->akun('b@tes.test');
        Notifikasi::kirim($a, 'x', 'Satu', 'Pesan satu');
        Notifikasi::kirim($a, 'x', 'Dua', 'Pesan dua');
        Notifikasi::kirim($b, 'x', 'Milik B', 'Bukan untuk A');

        Sanctum::actingAs($a);
        $res = $this->getJson('/api/notifikasi')->assertOk();

        $res->assertJsonCount(2, 'data')->assertJsonPath('belum_dibaca', 2)->assertJsonPath('ada_lagi', false);
        $this->assertSame('Dua', $res->json('data.0.judul')); // terbaru di atas
        $this->getJson('/api/notifikasi/jumlah')->assertOk()->assertJsonPath('belum_dibaca', 2);
    }

    public function test_tandai_dibaca_dan_saring_belum_dibaca(): void
    {
        $a = $this->akun('a@tes.test');
        Notifikasi::kirim($a, 'x', 'Satu', 'Pesan satu');
        Notifikasi::kirim($a, 'x', 'Dua', 'Pesan dua');
        $pertama = Notifikasi::where('judul', 'Satu')->first();

        Sanctum::actingAs($a);
        $this->putJson("/api/notifikasi/{$pertama->id}/baca")
            ->assertOk()->assertJsonPath('data.dibaca', true)->assertJsonPath('belum_dibaca', 1);

        $this->getJson('/api/notifikasi?belum_dibaca=1')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/notifikasi')->assertOk()->assertJsonCount(2, 'data');
    }

    public function test_tandai_semua_dibaca(): void
    {
        $a = $this->akun('a@tes.test');
        foreach (['1', '2', '3'] as $n) {
            Notifikasi::kirim($a, 'x', "Judul {$n}", 'Pesan');
        }

        Sanctum::actingAs($a);
        $this->putJson('/api/notifikasi/baca-semua')->assertOk()->assertJsonPath('belum_dibaca', 0);
        $this->getJson('/api/notifikasi/jumlah')->assertJsonPath('belum_dibaca', 0);
    }

    public function test_tidak_bisa_membaca_atau_menghapus_milik_orang_lain(): void
    {
        $a = $this->akun('a@tes.test');
        $b = $this->akun('b@tes.test');
        Notifikasi::kirim($b, 'x', 'Milik B', 'Rahasia');
        $milikB = Notifikasi::first();

        Sanctum::actingAs($a);
        $this->putJson("/api/notifikasi/{$milikB->id}/baca")->assertNotFound();
        $this->deleteJson("/api/notifikasi/{$milikB->id}")->assertNotFound();
        $this->assertNull($milikB->fresh()->dibaca_at);
        $this->assertDatabaseCount('notifikasi', 1);
    }

    public function test_hapus_satu_dan_bersihkan_yang_sudah_dibaca(): void
    {
        $a = $this->akun('a@tes.test');
        Notifikasi::kirim($a, 'x', 'Satu', 'Pesan');
        Notifikasi::kirim($a, 'x', 'Dua', 'Pesan');
        Notifikasi::kirim($a, 'x', 'Tiga', 'Pesan');
        $satu = Notifikasi::where('judul', 'Satu')->first();
        $dua = Notifikasi::where('judul', 'Dua')->first();
        $dua->forceFill(['dibaca_at' => now()])->save();

        Sanctum::actingAs($a);
        $this->deleteJson("/api/notifikasi/{$satu->id}")->assertOk()->assertJsonPath('belum_dibaca', 1);
        $this->deleteJson('/api/notifikasi/dibaca')->assertOk();

        $this->assertSame(['Tiga'], Notifikasi::pluck('judul')->all());
    }

    public function test_daftar_dipotong_30_dan_bisa_lanjut_dengan_sebelum_id(): void
    {
        $a = $this->akun('a@tes.test');
        foreach (range(1, 35) as $n) {
            Notifikasi::kirim($a, 'x', "Judul {$n}", 'Pesan');
        }

        Sanctum::actingAs($a);
        $hal1 = $this->getJson('/api/notifikasi')->assertOk()->assertJsonCount(30, 'data')->assertJsonPath('ada_lagi', true);
        $terakhir = collect($hal1->json('data'))->last()['id'];

        $this->getJson("/api/notifikasi?sebelum_id={$terakhir}")
            ->assertOk()->assertJsonCount(5, 'data')->assertJsonPath('ada_lagi', false);
    }

    public function test_event_diajukan_penyelenggara_memberi_tahu_admin(): void
    {
        $admin = $this->akun('admin@tes.test', ['user'], true);
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);

        Sanctum::actingAs($eo);
        $this->postJson('/api/events', [
            'judul' => 'Seminar Baru', 'deskripsi' => 'Deskripsi', 'kategori' => 'Seminar', 'banner_url' => 'https://contoh.test/banner.jpg',
            'tanggal' => now()->addDays(5)->toDateString(), 'lokasi' => 'Aula', 'harga' => 0, 'kuota' => 50,
        ])->assertCreated();

        $this->assertContains('event_menunggu', $this->jenis($admin));
        $this->assertSame([], $this->jenis($eo));
    }

    public function test_draft_tidak_memberi_tahu_admin_tapi_pengajuan_dari_draft_ya(): void
    {
        $admin = $this->akun('admin@tes.test', ['user'], true);
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $data = [
            'judul' => 'Seminar Draft', 'deskripsi' => 'Deskripsi', 'kategori' => 'Seminar', 'banner_url' => 'https://contoh.test/banner.jpg',
            'tanggal' => now()->addDays(5)->toDateString(), 'lokasi' => 'Aula', 'harga' => 0, 'kuota' => 50,
            'status' => 'draft',
        ];

        Sanctum::actingAs($eo);
        $id = $this->postJson('/api/events', $data)->assertCreated()->json('data.id');
        $this->assertSame([], $this->jenis($admin));

        $this->putJson("/api/events/{$id}", array_merge($data, ['status' => 'pending']))->assertOk();
        $this->assertSame(['event_menunggu'], $this->jenis($admin));

        // Disimpan lagi saat masih menunggu: tidak dikirim dua kali.
        $this->putJson("/api/events/{$id}", array_merge($data, ['status' => 'pending']))->assertOk();
        $this->assertSame(['event_menunggu'], $this->jenis($admin));
    }

    public function test_setujui_dan_tolak_event_memberi_tahu_penyelenggara(): void
    {
        $admin = $this->akun('admin@tes.test', ['user'], true);
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $a = $this->buatEvent($eo, 'pending');
        $b = $this->buatEvent($eo, 'pending');

        Sanctum::actingAs($admin);
        $this->putJson("/api/events/{$a->id}/approve")->assertOk();
        $this->putJson("/api/events/{$b->id}/reject", ['alasan' => 'Data belum lengkap'])->assertOk();

        $this->assertEqualsCanonicalizing(['event_disetujui', 'event_ditolak'], $this->jenis($eo));
        $ditolak = Notifikasi::where('jenis', 'event_ditolak')->first();
        $this->assertStringContainsString('Data belum lengkap', $ditolak->pesan);
        $this->assertSame($b->id, $ditolak->data['event_id']);
    }

    public function test_pembatalan_event_memberi_tahu_penyelenggara_dan_peserta_aktif_saja(): void
    {
        $admin = $this->akun('admin@tes.test', ['user'], true);
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $lunas = $this->akun('lunas@tes.test');
        $menunggu = $this->akun('menunggu@tes.test');
        $batal = $this->akun('batal@tes.test');
        $event = $this->buatEvent($eo);
        $this->daftar($lunas, $event, 'lunas');
        $this->daftar($menunggu, $event, 'menunggu_pembayaran');
        $this->daftar($batal, $event, 'dibatalkan');

        Sanctum::actingAs($admin);
        $this->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Narasumber berhalangan'])->assertOk();

        $this->assertSame(['event_dibatalkan'], $this->jenis($eo));
        $this->assertSame(['event_dibatalkan'], $this->jenis($lunas));
        $this->assertSame(['event_dibatalkan'], $this->jenis($menunggu));
        $this->assertSame([], $this->jenis($batal));
        $this->assertStringContainsString('Narasumber berhalangan', Notifikasi::where('user_id', $lunas->id)->first()->pesan);
    }

    public function test_daftar_event_gratis_memberi_tiket_aktif_dan_pendaftar_baru(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $mhs = $this->akun('mhs@tes.test');
        $event = $this->buatEvent($eo, 'published', 0);

        Sanctum::actingAs($mhs);
        $this->postJson("/api/events/{$event->id}/register", [])->assertCreated();

        $this->assertSame(['tiket_aktif'], $this->jenis($mhs));
        $this->assertSame(['pendaftar_baru'], $this->jenis($eo));
    }

    public function test_daftar_event_berbayar_menunggu_pembayaran(): void
    {
        $this->mock(\App\Services\PayKitaService::class, function ($m) {
            $m->shouldReceive('buatOrder')->andReturn(['id' => 'ORD-1', 'pay_amount' => 50001]);
            $m->shouldReceive('ambilOrder')->andReturn(['status' => 'paid']);
        });
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $mhs = $this->akun('mhs@tes.test');
        $event = $this->buatEvent($eo);

        Sanctum::actingAs($mhs);
        $this->postJson("/api/events/{$event->id}/register", ['metode' => 'qris'])->assertCreated();

        $this->assertSame(['menunggu_pembayaran'], $this->jenis($mhs));
        $this->assertSame(['pendaftar_baru'], $this->jenis($eo));
    }

    public function test_penyelenggara_mengubah_status_tiket_memberi_tahu_peserta(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $mhs = $this->akun('mhs@tes.test');
        $event = $this->buatEvent($eo);
        $reg = $this->daftar($mhs, $event, 'lunas');
        $event->forceFill(['tanggal' => \App\Support\Waktu::hariIni()->toDateString()])->save();

        Sanctum::actingAs($eo);
        $this->putJson("/api/tickets/{$reg->id}/status", ['status' => 'hadir'])->assertOk();

        $this->assertSame(['hadir'], $this->jenis($mhs));
    }

    public function test_peserta_membatalkan_tiket_memberi_tahu_penyelenggara(): void
    {
        $eo = $this->akun('eo@tes.test', ['user', 'event_organizer']);
        $mhs = $this->akun('mhs@tes.test');
        $event = $this->buatEvent($eo);
        $reg = $this->daftar($mhs, $event, 'menunggu_pembayaran');

        Sanctum::actingAs($mhs);
        $this->postJson("/api/tickets/{$reg->id}/cancel")->assertOk();

        $this->assertSame(['pendaftaran_batal'], $this->jenis($eo));
    }

    public function test_pengajuan_penyelenggara_alurnya_memberi_tahu_semua_pihak(): void
    {
        $admin = $this->akun('admin@tes.test', ['user'], true);
        $mhs = $this->akun('mhs@tes.test');

        Sanctum::actingAs($mhs);
        $id = $this->postJson('/api/pengajuan-penyelenggara', ['organisasi' => 'BEM Polibatam', 'jabatan' => 'Ketua', 'bukti_url' => 'http://x.test/b.png'])
            ->assertCreated()->json('data.id');
        $this->assertSame(['pengajuan_baru'], $this->jenis($admin));

        Sanctum::actingAs($admin);
        $this->putJson("/api/pengajuan-penyelenggara/{$id}/setujui")->assertOk();
        $this->assertSame(['pengajuan_disetujui'], $this->jenis($mhs));

        $this->putJson("/api/pengajuan-penyelenggara/{$id}/cabut", ['alasan' => 'Organisasi bubar'])->assertOk();
        $this->assertEqualsCanonicalizing(['pengajuan_disetujui', 'akses_dicabut'], $this->jenis($mhs));
    }

    public function test_pengajuan_ditolak_memberi_tahu_pemohon_beserta_alasan(): void
    {
        $admin = $this->akun('admin@tes.test', ['user'], true);
        $mhs = $this->akun('mhs@tes.test');

        Sanctum::actingAs($mhs);
        $id = $this->postJson('/api/pengajuan-penyelenggara', ['organisasi' => 'UKM Fiktif', 'jabatan' => 'Anggota', 'bukti_url' => 'http://x.test/b.png'])
            ->assertCreated()->json('data.id');

        Sanctum::actingAs($admin);
        $this->putJson("/api/pengajuan-penyelenggara/{$id}/tolak", ['alasan' => 'Bukti tidak jelas'])->assertOk();

        $this->assertStringContainsString('Bukti tidak jelas', Notifikasi::where('jenis', 'pengajuan_ditolak')->first()->pesan);
    }

    public function test_notifikasi_ikut_terhapus_saat_akun_dihapus(): void
    {
        $a = $this->akun('a@tes.test');
        Notifikasi::kirim($a, 'x', 'Satu', 'Pesan');

        $a->delete();

        $this->assertDatabaseCount('notifikasi', 0);
    }
}
