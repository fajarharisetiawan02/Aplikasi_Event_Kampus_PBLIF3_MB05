<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Permintaan penyelenggara untuk kembali menjadi mahasiswa biasa. Admin yang memutuskan.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('permintaan_kembali', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->text('alasan');
            $table->string('status', 20)->default('menunggu'); // menunggu, disetujui, ditolak
            $table->text('alasan_admin')->nullable();
            $table->foreignId('diputuskan_oleh')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('diputuskan_at')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('permintaan_kembali');
    }
};
