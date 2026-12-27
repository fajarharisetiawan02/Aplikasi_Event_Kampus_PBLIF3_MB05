<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('penarikan', function (Blueprint $table) {
            // Nomor referensi atau kode transaksi dari bukti transfer yang diisi admin saat mencairkan.
            $table->string('referensi_transfer', 60)->nullable()->after('catatan_admin');
        });
    }

    public function down(): void
    {
        Schema::table('penarikan', function (Blueprint $table) {
            $table->dropColumn('referensi_transfer');
        });
    }
};
