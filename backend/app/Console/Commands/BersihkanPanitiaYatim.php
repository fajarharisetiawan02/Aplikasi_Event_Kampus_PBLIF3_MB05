<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Command;

// Mencari akun panitia yang tidak lagi terikat ke event (misalnya event-nya sudah dihapus) dan masih menghuni
// emailnya. Tanpa --hapus hanya menampilkan daftarnya, jadi aman dijalankan untuk memeriksa dulu.
class BersihkanPanitiaYatim extends Command
{
    protected $signature = 'panitia:bersihkan {--hapus : Hapus akun yang ditemukan}';

    protected $description = 'Tampilkan atau hapus akun panitia yang event-nya sudah tidak ada';

    public function handle(): int
    {
        $yatim = User::whereDoesntHave('panitia')->get()
            ->filter(fn (User $u) => $u->isPanitia() && ! $u->is_admin)
            ->values();

        if ($yatim->isEmpty()) {
            $this->info('Tidak ada akun panitia yatim.');

            return self::SUCCESS;
        }

        $this->table(['ID', 'Nama', 'Email'], $yatim->map(fn (User $u) => [$u->id, $u->nama, $u->email])->all());

        if (! $this->option('hapus')) {
            $this->warn($yatim->count().' akun ditemukan. Jalankan dengan --hapus untuk menghapusnya.');

            return self::SUCCESS;
        }

        foreach ($yatim as $akun) {
            $akun->tokens()->delete();
            $akun->delete();
        }

        $this->info($yatim->count().' akun panitia yatim dihapus.');

        return self::SUCCESS;
    }
}
