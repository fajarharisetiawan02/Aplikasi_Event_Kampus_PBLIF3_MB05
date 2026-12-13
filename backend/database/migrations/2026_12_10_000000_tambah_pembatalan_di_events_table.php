<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Alasan dan waktu saat admin membatalkan event yang sudah terbit.
        Schema::table('events', function (Blueprint $table) {
            $table->text('alasan_pembatalan')->nullable()->after('alasan_penolakan');
            $table->timestamp('dibatalkan_at')->nullable()->after('alasan_pembatalan');
        });
    }

    public function down(): void
    {
        Schema::table('events', function (Blueprint $table) {
            $table->dropColumn(['alasan_pembatalan', 'dibatalkan_at']);
        });
    }
};
