<?php

namespace Tests\Feature;

use App\Mail\KeputusanAdmin;
use App\Models\Event;
use App\Models\PengajuanPenyelenggara;
use App\Models\Refund;
use App\Models\Registration;
use App\Models\User;
use App\Services\EmailKeputusan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class EmailKeputusanTest extends TestCase
{
    use RefreshDatabase;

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
        return $this->user('admin@tes.test', ['is_admin' => true]);
    }

    private function eventMenunggu(User $eo): Event
    {
        $e = new Event([
            'judul' => 'Seminar Contoh',
            'deskripsi' => 'Deskripsi.',
            'kategori' => 'Seminar',
            'tanggal' => now()->addDays(30)->toDateString(),
            'waktu' => '09.00 WIB',
            'lokasi' => 'Aula',
            'harga' => 0,
            'kuota' => 50,
            'status' => 'pending',
        ]);
        $e->organizer_id = $eo->id;
        $e->save();

        return $e;
    }

    private function pengajuan(User $mhs): PengajuanPenyelenggara
    {
        $this->actingAs($mhs, 'sanctum')->postJson('/api/pengajuan-penyelenggara', [
            'organisasi' => 'HIMA Informatika', 'jabatan' => 'Ketua', 'bukti_url' => 'http://x.test/b.png',
        ])->assertCreated();

        return PengajuanPenyelenggara::latest('id')->firstOrFail();
    }

    public function test_event_disetujui_mengirim_email_ke_penyelenggara(): void
    {
        Mail::fake();
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);

        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/events/{$event->id}/approve")->assertOk();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('eo@tes.test')
            && $m->disetujui === true
            && $m->judul === 'Seminar Contoh'
            && $m->alasan === null);
        Mail::assertSent(KeputusanAdmin::class, 1);
    }

    public function test_event_ditolak_mengirim_email_berisi_alasan(): void
    {
        Mail::fake();
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/events/{$event->id}/reject", ['alasan' => 'Banner kurang jelas'])->assertOk();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('eo@tes.test')
            && $m->disetujui === false
            && $m->alasan === 'Banner kurang jelas');
    }

    public function test_pengajuan_disetujui_dan_ditolak_mengirim_email_ke_pemohon(): void
    {
        Mail::fake();
        $admin = $this->admin();
        $a = $this->user('a@tes.test');
        $b = $this->user('b@tes.test');
        $pa = $this->pengajuan($a);
        $pb = $this->pengajuan($b);

        $this->actingAs($admin, 'sanctum')->putJson("/api/pengajuan-penyelenggara/{$pa->id}/setujui")->assertOk();
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/pengajuan-penyelenggara/{$pb->id}/tolak", ['alasan' => 'Bukti kurang jelas'])->assertOk();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('a@tes.test') && $m->disetujui === true);
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('b@tes.test')
            && $m->disetujui === false && $m->alasan === 'Bukti kurang jelas');
    }

    public function test_keputusan_yang_gagal_tidak_mengirim_email(): void
    {
        Mail::fake();
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);

        // Tanpa alasan ditolak validasi, jadi tidak ada keputusan dan tidak ada email.
        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/events/{$event->id}/reject", [])->assertUnprocessable();
        // Bukan admin ditolak 403.
        $this->actingAs($eo, 'sanctum')->putJson("/api/events/{$event->id}/approve")->assertForbidden();

        Mail::assertNothingSent();
    }

    public function test_pencabutan_dan_permintaan_kembali_mengirim_email(): void
    {
        Mail::fake();
        $admin = $this->admin();
        $orang = [];

        foreach (['cabut', 'setuju', 'tolak'] as $nama) {
            $u = $this->user("{$nama}@tes.test", ['roles' => ['user', 'event_organizer']]);
            $p = new PengajuanPenyelenggara();
            $p->forceFill(['user_id' => $u->id, 'organisasi' => 'Himpunan', 'jabatan' => 'Ketua']);
            $p->status = 'disetujui';
            $p->save();
            $orang[$nama] = [$u, $p];
        }

        $this->actingAs($admin, 'sanctum')->putJson("/api/pengajuan-penyelenggara/{$orang['cabut'][1]->id}/cabut", ['alasan' => 'Melanggar aturan'])->assertOk();

        foreach (['setuju', 'tolak'] as $nama) {
            $m = \App\Models\PermintaanKembali::create(['user_id' => $orang[$nama][0]->id, 'alasan' => 'Sudah selesai menjabat']);
            $aksi = $nama === 'setuju' ? 'setujui' : 'tolak';
            $this->actingAs($admin, 'sanctum')->putJson("/api/admin/kembali-mahasiswa/{$m->id}/{$aksi}", ['alasan' => 'Masih ada tugas'])->assertOk();
        }

        app()->terminate();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('cabut@tes.test') && $m->label === 'Dicabut' && $m->alasan === 'Melanggar aturan');
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('setuju@tes.test') && $m->disetujui);
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('tolak@tes.test') && ! $m->disetujui && $m->alasan === 'Masih ada tugas');
        Mail::assertSent(KeputusanAdmin::class, 3);
    }

    public function test_tiket_dibatalkan_penyelenggara_mengirim_email_kecuali_sudah_bayar_qris(): void
    {
        Mail::fake();
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);
        $tunai = $this->tiket($event, $this->user('tunai@tes.test'));
        $tunai->update(['metode' => 'cash']);
        $qris = $this->tiket($event, $this->user('qris@tes.test'));

        $this->actingAs($eo, 'sanctum')->putJson("/api/tickets/{$tunai->id}/status", ['status' => 'dibatalkan'])->assertOk();
        $this->actingAs($eo, 'sanctum')->putJson("/api/tickets/{$qris->id}/status", ['status' => 'dibatalkan'])->assertUnprocessable();

        app()->terminate();

        $this->assertSame('lunas', $qris->fresh()->status);
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('tunai@tes.test') && $m->label === 'Dibatalkan');
        Mail::assertSent(KeputusanAdmin::class, 1);
    }

    public function test_email_gagal_terkirim_tidak_membatalkan_keputusan(): void
    {
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);

        Mail::shouldReceive('to')->andThrow(new \RuntimeException('SMTP mati'));

        $this->actingAs($this->admin(), 'sanctum')->putJson("/api/events/{$event->id}/approve")
            ->assertOk()->assertJsonPath('data.status', 'published');
        $this->assertSame('published', $event->fresh()->status);
    }

    private function tiket(Event $event, User $peserta, string $status = 'lunas'): Registration
    {
        return Registration::create([
            'user_id' => $peserta->id, 'event_id' => $event->id, 'kode' => 'EVT-' . strtoupper(substr(md5(uniqid()), 0, 8)),
            'jumlah' => 1, 'total_harga' => 50000, 'metode' => 'qris', 'status' => $status, 'pay_amount' => 50123,
        ]);
    }

    public function test_event_dibatalkan_mengirim_email_ke_peserta_aktif_saja(): void
    {
        Mail::fake();
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);
        $event->forceFill(['status' => 'published'])->save();
        $lunas = $this->user('lunas@tes.test');
        $menunggu = $this->user('menunggu@tes.test');
        $batal = $this->user('batal@tes.test');
        $this->tiket($event, $lunas, 'lunas');
        $this->tiket($event, $menunggu, 'menunggu_pembayaran');
        $this->tiket($event, $batal, 'dibatalkan');

        $this->actingAs($this->admin(), 'sanctum')
            ->putJson("/api/events/{$event->id}/cancel", ['alasan' => 'Narasumber berhalangan'])->assertOk();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('lunas@tes.test')
            && $m->label === 'Dibatalkan' && $m->alasan === 'Narasumber berhalangan');
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('menunggu@tes.test'));
        Mail::assertNotSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('batal@tes.test'));
        Mail::assertSent(KeputusanAdmin::class, 2);
    }

    public function test_refund_selesai_dan_ditolak_mengirim_email_ke_peserta(): void
    {
        Mail::fake();
        $eo = $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
        $event = $this->eventMenunggu($eo);
        $event->forceFill(['status' => 'cancelled'])->save();
        $a = $this->user('a@tes.test');
        $b = $this->user('b@tes.test');
        $ta = $this->tiket($event, $a);
        $tb = $this->tiket($event, $b);
        $rekening = ['bank' => 'GoPay', 'nomor_rekening' => '081234567890', 'atas_nama' => 'Budi'];
        $this->actingAs($a, 'sanctum')->postJson("/api/tickets/{$ta->id}/refund", $rekening)->assertCreated();
        $this->actingAs($b, 'sanctum')->postJson("/api/tickets/{$tb->id}/refund", $rekening)->assertCreated();
        $refundA = Refund::where('user_id', $a->id)->firstOrFail();
        $refundB = Refund::where('user_id', $b->id)->firstOrFail();
        $admin = $this->admin();

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/refund/{$refundA->id}/selesai", ['referensi_transfer' => 'TRX-0012345'])->assertOk();
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/admin/refund/{$refundB->id}/tolak", ['alasan' => 'Rekening tidak valid'])->assertOk();

        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('a@tes.test')
            && $m->label === 'Refund selesai' && str_contains($m->isi, '50.123'));
        Mail::assertSent(KeputusanAdmin::class, fn ($m) => $m->hasTo('b@tes.test')
            && $m->disetujui === false && $m->alasan === 'Rekening tidak valid');
    }

    public function test_semua_email_memakai_logo_eventin_yang_ditanam(): void
    {
        $user = $this->user('a@tes.test');
        $event = $this->eventMenunggu($user);
        $reg = $this->tiket($event, $user);
        $panitia = new \App\Models\Panitia();
        $panitia->event_id = $event->id;
        $panitia->user_id = $user->id;

        $surat = [
            new KeputusanAdmin('x', 'Budi', 'Judul', true, 'Isi.'),
            new \App\Mail\OtpVerifikasi('Budi', '123456', 10),
            new \App\Mail\OtpResetSandi('Budi', '123456', 10),
            new \App\Mail\TiketTerdaftar($reg),
            new \App\Mail\KehadiranTercatat($reg),
            new \App\Mail\PanitiaUndangan($panitia, 'rahasia123'),
        ];

        foreach ($surat as $s) {
            $html = $s->render();
            $this->assertStringContainsString('alt="EventIn"', $html, get_class($s));
            $this->assertStringContainsString('data:image/png;base64', $html, get_class($s));
        }
    }

    public function test_email_terkirim_menyertakan_logo_sebagai_lampiran_inline(): void
    {
        Mail::to('budi@tes.test')->send(new KeputusanAdmin('x', 'Budi', 'Judul', true, 'Isi.'));

        $terkirim = app('mail.manager')->mailer('array')->getSymfonyTransport()->messages();
        $mentah = $terkirim->last()->getOriginalMessage()->toString();

        $this->assertStringContainsString('image/png', $mentah);
        $this->assertStringContainsString('cid:', $mentah);
    }

    public function test_tanggal_di_email_memakai_nama_bulan(): void
    {
        $user = $this->user('a@tes.test');
        $event = $this->eventMenunggu($user);
        $event->forceFill(['tanggal' => '2026-12-21'])->save();
        $reg = $this->tiket($event, $user)->load('event', 'user');
        $panitia = new \App\Models\Panitia();
        $panitia->event_id = $event->id;
        $panitia->user_id = $user->id;

        foreach ([new \App\Mail\TiketTerdaftar($reg), new \App\Mail\KehadiranTercatat($reg), new \App\Mail\PanitiaUndangan($panitia, 'rahasia123')] as $surat) {
            $html = $surat->render();
            $this->assertStringContainsString('21 Desember 2026', $html, get_class($surat));
            $this->assertStringNotContainsString('21-12-2026', $html, get_class($surat));
        }
    }

    public function test_email_dikirim_setelah_balasan_dan_hanya_sekali(): void
    {
        Mail::fake();

        \App\Support\KirimEmail::nanti('budi@tes.test', new KeputusanAdmin('x', 'Budi', 'Judul', true, 'Isi.'));

        // Belum terkirim selama permintaan berjalan.
        Mail::assertNothingSent();

        // Terkirim saat aplikasi menutup permintaan, dan tidak terkirim lagi pada penutupan berikutnya.
        app()->terminate();
        app()->terminate();

        Mail::assertSent(KeputusanAdmin::class, 1);
    }

    public function test_isi_email_memuat_alasan_dan_status(): void
    {
        $html = (new KeputusanAdmin('Judul', 'Budi', 'Seminar Contoh', false, 'Belum bisa tayang.', 'Banner kurang jelas'))->render();

        $this->assertStringContainsString('Halo Budi', $html);
        $this->assertStringContainsString('Ditolak', $html);
        $this->assertStringContainsString('Banner kurang jelas', $html);

        $setuju = (new KeputusanAdmin('Judul', 'Budi', 'Seminar Contoh', true, 'Sudah tayang.'))->render();
        $this->assertStringContainsString('Disetujui', $setuju);
        $this->assertStringNotContainsString('Alasan dari admin', $setuju);
    }
}
