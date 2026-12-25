<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\Notifikasi;
use App\Models\PengajuanPenyelenggara;
use App\Models\PermintaanKembali;
use App\Models\Refund;
use App\Models\Registration;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KembaliMahasiswaDanRefundTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow(Carbon::parse('2026-12-15 10:00:00', 'Asia/Jakarta'));
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function user(string $email, array $extra = []): User
    {
        return User::unguarded(fn () => User::create(array_merge([
            'nama' => 'Tes ' . $email,
            'email' => $email,
            'password' => 'rahasia123',
            'roles' => ['user'],
            'is_admin' => false,
        ], $extra)));
    }

    private function admin(): User
    {
        return User::where('email', 'admin@tes.test')->first() ?? $this->user('admin@tes.test', ['is_admin' => true]);
    }

    // Penyelenggara yang disetujui lewat pengajuan, supaya datanya sama seperti di aplikasi.
    private function penyelenggara(string $email = 'eo@tes.test'): User
    {
        $u = $this->user($email, ['roles' => ['user', 'event_organizer']]);
        $p = new PengajuanPenyelenggara(['organisasi' => 'HIMA', 'jabatan' => 'Ketua']);
        $p->user_id = $u->id;
        $p->forceFill(['status' => 'disetujui'])->save();

        return $u;
    }

    private function event(User $eo, array $extra = []): Event
    {
        $e = new Event(array_merge([
            'judul' => 'Seminar Contoh',
            'deskripsi' => 'Deskripsi.',
            'kategori' => 'Seminar',
            'banner_url' => 'https://contoh.test/banner.jpg',
            'tanggal' => '2026-12-30',
            'waktu' => '09.00 WIB',
            'lokasi' => 'Aula',
            'harga' => 50000,
            'kuota' => 50,
            'status' => 'published',
        ], $extra));
        $e->organizer_id = $eo->id;
        $e->save();

        return $e;
    }

    private function tiket(Event $event, User $peserta, array $extra = []): Registration
    {
        return Registration::create(array_merge([
            'user_id' => $peserta->id, 'event_id' => $event->id, 'kode' => 'EVT-' . strtoupper(substr(md5(uniqid()), 0, 8)),
            'jumlah' => 1, 'total_harga' => 50000, 'metode' => 'qris', 'status' => 'lunas', 'pay_amount' => 50123,
        ], $extra));
    }

    private function rekening(array $extra = []): array
    {
        return array_merge(['bank' => 'GoPay', 'nomor_rekening' => '081234567890', 'atas_nama' => 'Budi Santoso'], $extra);
    }

    // ===== pencabutan oleh admin =====

    public function test_cabut_ditolak_selama_ada_event_berjalan(): void
    {
        $eo = $this->penyelenggara();
        $this->event($eo);
        $p = PengajuanPenyelenggara::firstOrFail();

        $res = $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/pengajuan-penyelenggara/{$p->id}/cabut", ['alasan' => 'Pelanggaran']);

        $res->assertStatus(422);
        $this->assertStringContainsString('1 event yang belum selesai', $res->json('message'));
        $this->assertTrue($eo->fresh()->isPenyelenggara());
    }

    public function test_cabut_ditolak_selama_ada_saldo(): void
    {
        $eo = $this->penyelenggara();
        $selesai = $this->event($eo, ['tanggal' => '2026-12-01']);
        $this->tiket($selesai, $this->user('mhs@tes.test'));
        $p = PengajuanPenyelenggara::firstOrFail();

        $res = $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/pengajuan-penyelenggara/{$p->id}/cabut", ['alasan' => 'Pelanggaran']);

        $res->assertStatus(422);
        $this->assertStringContainsString('saldo Rp50.000', $res->json('message'));
        $this->assertTrue($eo->fresh()->isPenyelenggara());
    }

    public function test_cabut_berhasil_kalau_bersih_dan_sesi_penyelenggara_dihapus(): void
    {
        $eo = $this->penyelenggara();
        $eo->createToken('mobile');
        $this->event($eo, ['tanggal' => '2026-12-01']);
        $p = PengajuanPenyelenggara::firstOrFail();

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/pengajuan-penyelenggara/{$p->id}/cabut", ['alasan' => 'Organisasi bubar'])->assertOk();

        $this->assertFalse($eo->fresh()->isPenyelenggara());
        $this->assertSame(0, $eo->tokens()->count());
        $this->assertSame('dicabut', $p->fresh()->status);
    }

    public function test_daftar_pengajuan_memuat_ringkasan_untuk_admin(): void
    {
        $eo = $this->penyelenggara();
        $this->event($eo);

        $res = $this->actingAs($this->admin(), 'sanctum')->getJson('/api/pengajuan-penyelenggara')->assertOk();

        $res->assertJsonPath('data.0.ringkasan.event_berjalan', 1)
            ->assertJsonPath('data.0.ringkasan.saldo', 0)
            ->assertJsonPath('data.0.ringkasan.bisa_dicabut', false)
            ->assertJsonPath('data.0.permintaan_kembali', null);
    }

    // ===== permintaan kembali menjadi mahasiswa =====

    public function test_penyelenggara_bisa_melihat_ringkasan_dan_mengajukan_kembali(): void
    {
        $this->admin();
        $eo = $this->penyelenggara();
        $this->event($eo, ['tanggal' => '2026-12-01']);

        $this->actingAs($eo, 'sanctum')->getJson('/api/kembali-mahasiswa')
            ->assertOk()
            ->assertJsonPath('data.bisa_diajukan', true)
            ->assertJsonPath('data.event_berjalan', 0)
            ->assertJsonPath('data.permintaan', null);

        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus'])
            ->assertCreated()->assertJsonPath('data.status', 'menunggu');

        $this->assertContains('permintaan_kembali', Notifikasi::where('user_id', $this->admin()->id)->pluck('jenis')->all());
    }

    public function test_permintaan_ditolak_kalau_masih_ada_event_berjalan_atau_saldo(): void
    {
        $eo = $this->penyelenggara();
        $this->event($eo);

        $res = $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus']);
        $res->assertStatus(422);
        $this->assertStringContainsString('Anda masih punya 1 event yang belum selesai', $res->json('message'));

        $this->actingAs($eo, 'sanctum')->getJson('/api/kembali-mahasiswa')->assertJsonPath('data.bisa_diajukan', false);

        Event::query()->update(['tanggal' => '2026-12-01']);
        $this->tiket(Event::first(), $this->user('mhs@tes.test'));
        $res = $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus']);
        $res->assertStatus(422);
        $this->assertStringContainsString('saldo Rp50.000', $res->json('message'));
    }

    public function test_permintaan_ganda_dan_akun_bukan_penyelenggara_ditolak(): void
    {
        $eo = $this->penyelenggara();

        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus'])->assertCreated();
        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sekali lagi'])->assertStatus(422);
        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', [])->assertStatus(422);

        $mhs = $this->user('mhs@tes.test');
        $this->actingAs($mhs, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Tes'])->assertForbidden();
        $this->actingAs($mhs, 'sanctum')->getJson('/api/kembali-mahasiswa')->assertForbidden();
    }

    public function test_admin_menyetujui_permintaan_dan_akun_kembali_menjadi_mahasiswa(): void
    {
        $eo = $this->penyelenggara();
        $eo->createToken('mobile');
        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus'])->assertCreated();
        $permintaan = PermintaanKembali::firstOrFail();

        $lihat = $this->actingAs($this->admin(), 'sanctum')->getJson('/api/pengajuan-penyelenggara')->assertOk();
        $lihat->assertJsonPath('data.0.permintaan_kembali.alasan', 'Sudah lulus');

        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$permintaan->id}/setujui")->assertOk();

        $this->assertFalse($eo->fresh()->isPenyelenggara());
        $this->assertSame(0, $eo->tokens()->count());
        $this->assertSame('disetujui', $permintaan->fresh()->status);
        $this->assertSame('dicabut', PengajuanPenyelenggara::firstOrFail()->status);
        $this->assertContains('kembali_mahasiswa_disetujui', Notifikasi::where('user_id', $eo->id)->pluck('jenis')->all());
    }

    public function test_persetujuan_ditolak_kalau_keadaan_berubah_sejak_permintaan_dikirim(): void
    {
        $eo = $this->penyelenggara();
        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus'])->assertCreated();
        $this->event($eo);
        $permintaan = PermintaanKembali::firstOrFail();

        $res = $this->actingAs($this->admin(), 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$permintaan->id}/setujui");

        $res->assertStatus(422);
        $this->assertTrue($eo->fresh()->isPenyelenggara());
        $this->assertSame('menunggu', $permintaan->fresh()->status);
    }

    public function test_admin_menolak_permintaan_dengan_alasan(): void
    {
        $eo = $this->penyelenggara();
        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus'])->assertCreated();
        $permintaan = PermintaanKembali::firstOrFail();

        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$permintaan->id}/tolak", [])->assertStatus(422);
        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$permintaan->id}/tolak", ['alasan' => 'Masih dibutuhkan'])->assertOk();

        $this->assertSame('ditolak', $permintaan->fresh()->status);
        $this->assertTrue($eo->fresh()->isPenyelenggara());
    }

    public function test_hanya_admin_yang_memutuskan_permintaan(): void
    {
        $eo = $this->penyelenggara();
        $this->actingAs($eo, 'sanctum')->postJson('/api/kembali-mahasiswa', ['alasan' => 'Sudah lulus'])->assertCreated();
        $permintaan = PermintaanKembali::firstOrFail();

        $this->actingAs($eo, 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$permintaan->id}/setujui")->assertForbidden();
        $this->actingAs($eo, 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$permintaan->id}/tolak", ['alasan' => 'x y z'])->assertForbidden();
    }

    // ===== refund =====

    private function eventBatal(): array
    {
        $eo = $this->penyelenggara();
        $event = $this->event($eo, ['status' => 'cancelled']);
        $mhs = $this->user('mhs@tes.test');

        return [$event, $mhs, $this->tiket($event, $mhs)];
    }

    public function test_peserta_mengajukan_refund_tiket_qris_dari_event_batal(): void
    {
        $this->admin();
        [$event, $mhs, $tiket] = $this->eventBatal();

        $this->actingAs($mhs, 'sanctum')->getJson('/api/my-tickets')
            ->assertJsonPath('data.0.bisa_refund', true)->assertJsonPath('data.0.refund', null);

        $res = $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening());

        $res->assertCreated()->assertJsonPath('data.status', 'menunggu')->assertJsonPath('data.nominal', 50123);
        $this->assertDatabaseHas('refund', ['registration_id' => $tiket->id, 'nominal' => 50123, 'status' => 'menunggu']);

        $this->actingAs($mhs, 'sanctum')->getJson('/api/my-tickets')
            ->assertJsonPath('data.0.bisa_refund', false)->assertJsonPath('data.0.refund.status', 'menunggu');
        $this->assertContains('refund_baru', Notifikasi::where('user_id', $this->admin()->id)->pluck('jenis')->all());
    }

    public function test_refund_ditolak_untuk_event_yang_tidak_dibatalkan(): void
    {
        $eo = $this->penyelenggara();
        $event = $this->event($eo);
        $mhs = $this->user('mhs@tes.test');
        $tiket = $this->tiket($event, $mhs);

        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertStatus(422);
        $this->actingAs($mhs, 'sanctum')->getJson('/api/my-tickets')->assertJsonPath('data.0.bisa_refund', false);
    }

    public function test_refund_ditolak_untuk_tiket_tunai_gratis_atau_belum_lunas(): void
    {
        [$event, $mhs] = $this->eventBatal();
        $tunai = $this->tiket($event, $this->user('b@tes.test'), ['metode' => 'cash']);
        $belum = $this->tiket($event, $this->user('c@tes.test'), ['status' => 'menunggu_pembayaran']);
        $gratis = $this->tiket($event, $this->user('d@tes.test'), ['metode' => 'gratis', 'total_harga' => 0, 'pay_amount' => null]);

        foreach ([$tunai, $belum, $gratis] as $tiket) {
            $this->actingAs($tiket->user, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertStatus(422);
        }
        $this->assertDatabaseCount('refund', 0);
    }

    public function test_refund_tidak_bisa_diajukan_dua_kali_atau_oleh_orang_lain(): void
    {
        [$event, $mhs, $tiket] = $this->eventBatal();

        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertCreated();
        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertStatus(422);
        $this->actingAs($this->user('lain@tes.test'), 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertNotFound();
        $this->assertDatabaseCount('refund', 1);
    }

    public function test_data_rekening_refund_divalidasi(): void
    {
        [$event, $mhs, $tiket] = $this->eventBatal();

        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening(['nomor_rekening' => 'abc']))
            ->assertStatus(422)->assertJsonValidationErrors('nomor_rekening');
        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", [])->assertStatus(422);
    }

    public function test_admin_menyelesaikan_refund_dengan_referensi_transfer(): void
    {
        [$event, $mhs, $tiket] = $this->eventBatal();
        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertCreated();
        $refund = Refund::firstOrFail();
        $admin = $this->admin();

        $this->actingAs($admin, 'sanctum')->getJson('/api/admin/refund')
            ->assertOk()->assertJsonPath('data.0.peserta.nama', $mhs->nama)->assertJsonPath('data.0.event.judul', 'Seminar Contoh');

        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/refund/{$refund->id}/selesai", [])->assertStatus(422);
        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/refund/{$refund->id}/selesai", ['referensi_transfer' => 'TRX-0012345'])
            ->assertOk()->assertJsonPath('data.status', 'selesai')->assertJsonPath('data.referensi_transfer', 'TRX-0012345');

        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/refund/{$refund->id}/selesai", ['referensi_transfer' => 'TRX-0012345'])->assertStatus(422);
        $this->assertContains('refund_selesai', Notifikasi::where('user_id', $mhs->id)->pluck('jenis')->all());
        $this->actingAs($mhs, 'sanctum')->getJson('/api/my-tickets')->assertJsonPath('data.0.refund.status', 'selesai');
    }

    public function test_admin_menolak_refund_dengan_alasan(): void
    {
        [$event, $mhs, $tiket] = $this->eventBatal();
        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertCreated();
        $refund = Refund::firstOrFail();

        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/admin/refund/{$refund->id}/tolak", [])->assertStatus(422);
        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/admin/refund/{$refund->id}/tolak", ['alasan' => 'Data rekening tidak cocok'])
            ->assertOk()->assertJsonPath('data.status', 'ditolak');
        $this->assertContains('refund_ditolak', Notifikasi::where('user_id', $mhs->id)->pluck('jenis')->all());
    }

    public function test_hanya_admin_yang_melihat_dan_memproses_refund(): void
    {
        [$event, $mhs, $tiket] = $this->eventBatal();
        $this->actingAs($mhs, 'sanctum')->postJson("/api/tickets/{$tiket->id}/refund", $this->rekening())->assertCreated();
        $refund = Refund::firstOrFail();

        $this->actingAs($mhs, 'sanctum')->getJson('/api/admin/refund')->assertForbidden();
        $this->actingAs($mhs, 'sanctum')->putJson("/api/admin/refund/{$refund->id}/selesai", ['referensi_transfer' => 'TRX-1'])->assertForbidden();
        $this->actingAs($mhs, 'sanctum')->putJson("/api/admin/refund/{$refund->id}/tolak", ['alasan' => 'tes tes'])->assertForbidden();
    }
}
