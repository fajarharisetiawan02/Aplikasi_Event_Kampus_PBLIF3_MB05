<?php

namespace App\Support;

use Carbon\CarbonInterface;
use Carbon\CarbonImmutable;

// Hitungan hari kerja (Senin sampai Jumat). Hari libur nasional tidak dihitung.
class HariKerja
{
    // Tanggal setelah $jumlah hari kerja dari $dari. Sabtu dan Minggu dilewati.
    public static function tambah(CarbonInterface $dari, int $jumlah): CarbonImmutable
    {
        $tanggal = CarbonImmutable::instance($dari)->startOfDay();
        $sisa = max(0, $jumlah);

        while ($sisa > 0) {
            $tanggal = $tanggal->addDay();
            if (! $tanggal->isWeekend()) {
                $sisa--;
            }
        }

        return $tanggal;
    }
}
