<?php

namespace App\Support;

use App\Models\Event;
use Carbon\Carbon;
use Carbon\CarbonInterface;

// Tanggal hari ini menurut waktu Indonesia Barat (WIB). Server hosting memakai UTC, jadi
// "hari ini" di server terlambat 7 jam dan event baru dianggap selesai pukul 07.00 WIB.
// Tanggal event disimpan tanpa jam, jadi hasilnya berupa tanggal pada pukul 00.00.
class Waktu
{
    public const ZONA = 'Asia/Jakarta';

    public static function hariIni(): Carbon
    {
        return Carbon::parse(now(self::ZONA)->toDateString());
    }

    // "12 Desember 2026" untuk tanggal tanpa jam, misalnya tanggal event.
    public static function tanggal(?CarbonInterface $tanggal): string
    {
        return $tanggal?->copy()->locale('id')->translatedFormat('j F Y') ?? '-';
    }

    // Sama, untuk catatan waktu (tersimpan UTC) yang harus dibaca menurut WIB.
    public static function tanggalWib(?CarbonInterface $waktu): string
    {
        return self::tanggal($waktu?->copy()->setTimezone(self::ZONA));
    }

    // Tanggal event beserta jamnya bila diisi.
    public static function jadwal(Event $event): string
    {
        return self::tanggal($event->tanggal) . ($event->waktu ? ', ' . $event->waktu : '');
    }
}
