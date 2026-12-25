<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Pengajuan penarikan hasil penjualan tiket oleh penyelenggara.
        // Alur status: menunggu -> disetujui -> dicairkan, atau menunggu -> ditolak / dibatalkan.
        Schema::create('penarikan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->unsignedBigInteger('nominal');
            $table->string('bank', 40);
            $table->string('nomor_rekening', 30);
            $table->string('atas_nama', 80);
            $table->string('status', 20)->default('menunggu');
            $table->string('catatan_admin', 200)->nullable();
            $table->foreignId('diproses_oleh')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('diproses_at')->nullable();
            $table->timestamp('dicairkan_at')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'status']);
            $table->index(['status', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('penarikan');
    }
};
