<?php

namespace App\Console\Commands;

use App\Models\Panitia;
use Illuminate\Console\Command;

// Menampilkan semua akun panitia beserta event yang dijaganya. Hanya membaca, tidak mengubah data.
class DaftarPanitia extends Command
{
    protected $signature = 'panitia:daftar';

    protected $description = 'Tampilkan akun panitia dan event yang dijaganya';

    public function handle(): int
    {
        $baris = Panitia::with('user', 'event')->orderBy('event_id')->get();

        if ($baris->isEmpty()) {
            $this->info('Belum ada akun panitia.');

            return self::SUCCESS;
        }

        $this->table(
            ['ID event', 'Event', 'Tanggal', 'Email panitia', 'Status'],
            $baris->map(fn (Panitia $p) => [
                $p->event_id,
                $p->event?->judul ?? '-',
                $p->event?->tanggal?->toDateString() ?? '-',
                $p->user?->email ?? '-',
                $p->nonaktif_at ? 'nonaktif' : 'aktif',
            ])->all(),
        );

        return self::SUCCESS;
    }
}
