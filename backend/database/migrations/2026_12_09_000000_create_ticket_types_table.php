<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Jenis tiket per event (Reguler, VIP, VVIP, dan seterusnya) dengan harga dan kuota sendiri.
        Schema::create('ticket_types', function (Blueprint $table) {
            $table->id();
            $table->foreignId('event_id')->constrained()->cascadeOnDelete();
            $table->string('nama', 40);
            $table->unsignedInteger('harga')->default(0);
            $table->unsignedInteger('kuota');
            $table->unsignedInteger('terjual')->default(0);
            $table->string('keterangan', 150)->nullable();
            $table->unsignedTinyInteger('urutan')->default(0);
            $table->timestamps();

            $table->unique(['event_id', 'nama']);
        });

        // Pendaftaran mencatat jenis tiket yang dipilih. Namanya disalin supaya tetap terbaca
        // walaupun jenis tiketnya nanti dihapus penyelenggara.
        Schema::table('registrations', function (Blueprint $table) {
            $table->foreignId('ticket_type_id')->nullable()->after('event_id')
                ->constrained('ticket_types')->nullOnDelete();
            $table->string('nama_jenis', 40)->nullable()->after('kode');
        });
    }

    public function down(): void
    {
        Schema::table('registrations', function (Blueprint $table) {
            $table->dropConstrainedForeignId('ticket_type_id');
            $table->dropColumn('nama_jenis');
        });

        Schema::dropIfExists('ticket_types');
    }
};
