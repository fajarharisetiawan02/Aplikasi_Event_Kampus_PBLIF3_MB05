<?php

namespace Tests\Feature;

use App\Mail\KehadiranTercatat;
use App\Mail\TiketTerdaftar;
use App\Models\Event;
use App\Models\Panitia;
use App\Models\Registration;
use App\Models\User;
use App\Support\KodeQr;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class ScanHariEventDanEmailTiketTest extends TestCase
{
    use RefreshDatabase;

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

    private function event(User $eo, array $extra = []): Event
    {
        $e = new Event(array_merge([
            'judul' => 'Seminar Contoh',
            'deskripsi' => 'Deskripsi.',
            'kategori' => 'Seminar',
            'banner_url' => 'https://contoh.test/banner.jpg',
            'tanggal' => '2026-12-20',
            'waktu' => '09.00 WIB',
            'lokasi' => 'Aula',
            'harga' => 0,
            'kuota' => 50,
            'status' => 'published',
        ], $extra));
        $e->organizer_id = $eo->id;
        $e->save();

        return $e;
    }

    private function eo(): User
    {
        return $this->user('eo@tes.test', ['roles' => ['user', 'event_organizer']]);
    }

    private function tiket(Event $event, string $status = 'lunas'): Registration
    {
        $peserta = $this->user('peserta@tes.test');

        return Registration::create([
            'user_id' => $peserta->id, 'event_id' => $event->id, 'kode' => 'EVT-HARI0001',
            'jumlah' => 1, 'total_harga' => 0, 'metode' => 'gratis', 'status' => $status,
        ]);
    }

    private function panitia(Event $event): User
    {
        $akun = $this->user('panitia@tes.test', ['roles' => ['user', 'panitia']]);
        Panitia::unguarded(fn () => Panitia::create([
            'user_id' => $akun->id, 'event_id' => $event->id, 'dibuat_oleh' => $event->organizer_id, 'aktif_at' => now(),
        ]));

        return $akun;
    }

    private function scan(User $panitia, string $kode = 'EVT-HARI0001')
    {
        return $this->actingAs($panitia, 'sanctum')->postJson('/api/panitia/scan', ['kode' => $kode]);
    }

    public function test_tiket_tidak_bisa_dipindai_sebelum_hari_event(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-18 10:00:00', 'Asia/Jakarta'));
        $event = $this->event($this->eo());
        $tiket = $this->tiket($event);

        $this->scan($this->panitia($event))
            ->assertOk()
            ->assertJsonPath('hasil', 'bukan_hari_event');

        $this->assertSame('lunas', $tiket->fresh()->status);
    }

    public function test_tiket_tidak_bisa_dipindai_setelah_hari_event(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-21 08:00:00', 'Asia/Jakarta'));
        $event = $this->event($this->eo());
        $this->tiket($event);

        $this->scan($this->panitia($event))->assertJsonPath('hasil', 'bukan_hari_event');
    }

    public function test_tiket_bisa_dipindai_pada_hari_event_menurut_wib(): void
    {
        // 19 Desember 17.30 UTC sudah 20 Desember 00.30 WIB.
        Carbon::setTestNow(Carbon::parse('2026-12-19 17:30:00', 'UTC'));
        $event = $this->event($this->eo());
        $tiket = $this->tiket($event);

        $this->scan($this->panitia($event))->assertJsonPath('hasil', 'berhasil');
        $this->assertSame('hadir', $tiket->fresh()->status);
    }

    public function test_pukul_nol_nol_wib_hari_berikutnya_sudah_lewat(): void
    {
        // 20 Desember 17.30 UTC sudah 21 Desember 00.30 WIB.
        Carbon::setTestNow(Carbon::parse('2026-12-20 17:30:00', 'UTC'));
        $event = $this->event($this->eo());
        $this->tiket($event);

        $this->scan($this->panitia($event))->assertJsonPath('hasil', 'bukan_hari_event');
    }

    public function test_tiket_yang_sudah_hadir_tetap_ditolak_pada_scan_kedua(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-20 10:00:00', 'Asia/Jakarta'));
        $event = $this->event($this->eo());
        $this->tiket($event);
        $panitia = $this->panitia($event);

        $this->scan($panitia)->assertJsonPath('hasil', 'berhasil');
        $this->scan($panitia)->assertJsonPath('hasil', 'sudah_dipakai');
    }

    public function test_pendaftaran_event_gratis_mengirim_email_qr_tiket(): void
    {
        Mail::fake();
        Carbon::setTestNow(Carbon::parse('2026-12-15 10:00:00', 'Asia/Jakarta'));
        $event = $this->event($this->eo());
        $mhs = $this->user('mhs@tes.test');

        $this->actingAs($mhs, 'sanctum')->postJson("/api/events/{$event->id}/register", [])->assertCreated();

        Mail::assertSent(TiketTerdaftar::class, fn ($m) => $m->hasTo('mhs@tes.test'));
        Mail::assertNotSent(KehadiranTercatat::class);
    }

    public function test_event_berbayar_baru_mengirim_email_setelah_lunas(): void
    {
        Mail::fake();
        Carbon::setTestNow(Carbon::parse('2026-12-15 10:00:00', 'Asia/Jakarta'));
        $eo = $this->eo();
        $event = $this->event($eo, ['harga' => 50000]);
        $mhs = $this->user('mhs@tes.test');

        $this->mock(\App\Services\PayKitaService::class, function ($m) {
            $m->shouldReceive('buatOrder')->andReturn(['id' => 'ORD-1', 'pay_amount' => 50001]);
            $m->shouldReceive('ambilOrder')->andReturn(['status' => 'paid']);
        });

        $res = $this->actingAs($mhs, 'sanctum')->postJson("/api/events/{$event->id}/register", ['metode' => 'qris'])->assertCreated();
        Mail::assertNotSent(TiketTerdaftar::class);

        $this->getJson('/api/tickets/' . $res->json('data.id') . '/status')->assertOk();
        Mail::assertSent(TiketTerdaftar::class, fn ($m) => $m->hasTo('mhs@tes.test'));
    }

    public function test_check_in_berhasil_mengirim_email_kehadiran(): void
    {
        Mail::fake();
        Carbon::setTestNow(Carbon::parse('2026-12-20 10:00:00', 'Asia/Jakarta'));
        $event = $this->event($this->eo());
        $this->tiket($event);

        $this->scan($this->panitia($event))->assertJsonPath('hasil', 'berhasil');

        Mail::assertSent(KehadiranTercatat::class, fn ($m) => $m->hasTo('peserta@tes.test'));
    }

    public function test_email_tiket_berisi_gambar_qr_dan_kode(): void
    {
        $event = $this->event($this->eo());
        $tiket = $this->tiket($event)->load('event', 'user');

        $html = (new TiketTerdaftar($tiket))->render();

        $this->assertStringContainsString('<img src="', $html);
        $this->assertStringContainsString('EVT-HARI0001', $html);
        $this->assertStringContainsString('Seminar Contoh', $html);
    }

    public function test_email_yang_terkirim_menyertakan_gambar_qr_sebagai_lampiran_inline(): void
    {
        $event = $this->event($this->eo());
        $tiket = $this->tiket($event);

        \Illuminate\Support\Facades\Mail::to('peserta@tes.test')->send(new TiketTerdaftar($tiket->load('event', 'user')));

        $terkirim = app('mail.manager')->mailer('array')->getSymfonyTransport()->messages();
        $mentah = $terkirim->last()->getOriginalMessage()->toString();

        $this->assertStringContainsString('image/png', $mentah);
        $this->assertStringContainsString('cid:', $mentah);
    }

    public function test_gagal_kirim_email_tidak_membatalkan_pendaftaran(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-15 10:00:00', 'Asia/Jakarta'));
        config(['mail.default' => 'smtp', 'mail.mailers.smtp.host' => '127.0.0.1', 'mail.mailers.smtp.port' => 1]);
        $event = $this->event($this->eo());
        $mhs = $this->user('mhs@tes.test');

        $this->actingAs($mhs, 'sanctum')->postJson("/api/events/{$event->id}/register", [])->assertCreated();

        $this->assertDatabaseHas('registrations', ['user_id' => $mhs->id, 'status' => 'lunas']);
    }

    public function test_pembuat_qr_menghasilkan_png_yang_sah(): void
    {
        $png = KodeQr::png('EVT-ABCD1234');

        $this->assertStringStartsWith("\x89PNG\r\n\x1a\n", $png);
        $this->assertCount(21, KodeQr::matriks('EVT-ABCD1234'));
        $this->assertCount(25, KodeQr::matriks(str_repeat('Halo EventIn ', 2)));

        // QR berlogo memakai versi 4 (41 kotak beserta tepi) dan berwarna (RGB).
        $logo = KodeQr::png('EVT-ABCD1234', logo: true);
        $this->assertSame(328, unpack('N', substr($logo, 16, 4))[1]);
        $this->assertSame(2, ord($logo[25]));
    }
}
