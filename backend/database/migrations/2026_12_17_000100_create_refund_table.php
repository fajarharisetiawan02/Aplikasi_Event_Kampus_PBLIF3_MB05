<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Pengajuan refund tiket QRIS dari event yang dibatalkan. Satu tiket hanya boleh punya satu pengajuan.
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('refund', function (Blueprint $table) {
            $table->id();
            $table->foreignId('registration_id')->unique()->constrained('registrations')->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('event_id')->constrained()->cascadeOnDelete();
            $table->unsignedBigInteger('nominal');
            $table->string('bank', 40);
            $table->string('nomor_rekening', 25);
            $table->string('atas_nama', 80);
            $table->string('status', 20)->default('menunggu'); // menunggu, selesai, ditolak
            $table->text('catatan_admin')->nullable();
            $table->string('referensi_transfer', 60)->nullable();
            $table->foreignId('diproses_oleh')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('diproses_at')->nullable();
            $table->timestamps();

            $table->index(['status', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('refund');
    }
};
