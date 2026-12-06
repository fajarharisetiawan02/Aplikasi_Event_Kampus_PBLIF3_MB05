<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    // Hanya akun admin. Akun lain dibuat lewat register dan event lewat aplikasi.
    public function run(): void
    {
        User::unguarded(fn () => User::updateOrCreate(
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
