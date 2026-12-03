<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// NIM/NIP boleh kosong: pendaftar dari luar kampus tidak punya NIM.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('nim', 20)->nullable()->change();
        });
    }

    public function down(): void
    {
        // Sengaja kosong: mengembalikan ke NOT NULL akan gagal kalau sudah ada akun tanpa NIM.
    }
};
