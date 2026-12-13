<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Daftar kategori event yang dikelola admin. Event menyimpan nama kategorinya,
        // jadi mengganti nama kategori ikut memperbarui event yang memakainya.
        Schema::create('kategori_event', function (Blueprint $table) {
            $table->id();
            $table->string('nama', 40)->unique();
            $table->string('ikon', 30)->default('category');
            $table->unsignedSmallInteger('urutan')->default(0);
            $table->timestamps();
        });

        // Lima kategori awal, sama seperti yang selama ini tertulis di aplikasi.
        $sekarang = now();
        $awal = [
            ['Musik', 'music_note'],
            ['Olahraga', 'sports_soccer'],
            ['Seminar', 'school'],
            ['Seni', 'palette'],
            ['Teknologi', 'computer'],
        ];

        foreach ($awal as $i => [$nama, $ikon]) {
            DB::table('kategori_event')->insert([
                'nama' => $nama,
                'ikon' => $ikon,
                'urutan' => $i + 1,
                'created_at' => $sekarang,
                'updated_at' => $sekarang,
            ]);
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('kategori_event');
    }
};
