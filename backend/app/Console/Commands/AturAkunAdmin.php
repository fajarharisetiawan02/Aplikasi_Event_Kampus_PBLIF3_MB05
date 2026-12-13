<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;

// Membuat atau mengganti akun admin. Kata sandi diketik di terminal (tidak tampil dan tidak
// tersimpan di riwayat perintah), jadi tidak perlu ditulis di kode atau di .env.
class AturAkunAdmin extends Command
{
    protected $signature = 'admin:atur
        {email : Email admin yang baru}
        {--nama= : Nama tampilan admin}
        {--lama= : Email admin yang diganti (wajib kalau ada lebih dari satu admin)}';

    protected $description = 'Buat atau ganti email dan kata sandi akun admin';

    public function handle(): int
    {
        $email = strtolower(trim((string) $this->argument('email')));

        if (Validator::make(['email' => $email], ['email' => ['required', 'email:rfc', 'max:255']])->fails()) {
            $this->error('Format email tidak valid.');

            return self::FAILURE;
        }

        $admins = User::where('is_admin', true)->get();
        $lama = $this->option('lama');

        if ($lama) {
            $admin = $admins->firstWhere('email', strtolower(trim($lama)));

            if (! $admin) {
                $this->error("Admin dengan email {$lama} tidak ditemukan.");

                return self::FAILURE;
            }
        } elseif ($admins->count() > 1) {
            $this->error('Ada lebih dari satu admin. Tambahkan --lama=email-admin-yang-diganti.');

            return self::FAILURE;
        } else {
            $admin = $admins->first();
        }

        $dipakai = User::where('email', $email)
            ->when($admin, fn ($q) => $q->whereKeyNot($admin->id))
            ->exists();

        if ($dipakai) {
            $this->error('Email itu sudah dipakai akun lain.');

            return self::FAILURE;
        }

        $password = (string) $this->secret('Kata sandi baru (minimal 8 karakter)');
        $ulang = (string) $this->secret('Ulangi kata sandi');

        if (mb_strlen($password) < 8) {
            $this->error('Kata sandi minimal 8 karakter.');

            return self::FAILURE;
        }

        if ($password !== $ulang) {
            $this->error('Kata sandi dan pengulangannya tidak sama.');

            return self::FAILURE;
        }

        if ($admin) {
            $admin->forceFill(['email' => $email, 'password' => $password]);

            if ($this->option('nama')) {
                $admin->nama = $this->option('nama');
            }

            $admin->save();
            $admin->tokens()->delete();

            $this->info("Akun admin diperbarui: {$email}. Semua sesi login lama dicabut.");

            return self::SUCCESS;
        }

        $baru = new User();
        $baru->forceFill([
            'nama' => $this->option('nama') ?: 'Admin Kampus',
            'email' => $email,
            'nim' => null,
            'no_hp' => null,
            'password' => $password,
            'roles' => ['user'],
            'is_admin' => true,
        ])->save();

        $this->info("Akun admin dibuat: {$email}.");

        return self::SUCCESS;
    }
}
