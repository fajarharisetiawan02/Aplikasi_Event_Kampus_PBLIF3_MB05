<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    // Hanya akun admin bawaan untuk lokal dan pengujian. Akun lain dibuat lewat register.
    // Di server produksi seeder tidak membuat apa-apa: akun admin dibuat lewat
    // php artisan admin:atur email@anda.id
    // Akun yang sudah ada tidak diubah, jadi menjalankan seeder ulang tidak mengembalikan kata sandi lama.
    public function run(): void
    {
        if (! app()->environment('local', 'testing')) {
            $this->command?->warn('Akun admin tidak dibuat otomatis di sini. Buat dengan: php artisan admin:atur email@anda.id');

            return;
        }

        User::unguarded(fn () => User::firstOrCreate(
            ['email' => 'admin@kampus.ac.id'],
            [
                'nama' => 'Admin Kampus',
                'nim' => null,
                'no_hp' => null,
                'password' => 'admin123',
                'roles' => ['user'],
                'is_admin' => true,
            ],
        ));
    }
}
