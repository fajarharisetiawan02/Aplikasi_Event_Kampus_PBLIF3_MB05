<?php

namespace App\Support;

use InvalidArgumentException;

// Pembuat kode QR sederhana (mode byte, koreksi kesalahan level M, versi 1 sampai 6).
// QR berlogo memakai level H versi 4, sama seperti QR tiket di aplikasi.
// Cukup untuk kode tiket EventIn yang pendek, dan tidak butuh paket tambahan di hosting.
// Hasilnya berupa gambar PNG yang ditulis langsung, tanpa ekstensi GD.
class KodeQr
{
    // Per versi: [jumlah kata kode data per blok, jumlah blok, kata kode koreksi per blok].
    private const BLOK = [
        1 => [16, 1, 10],
        2 => [28, 1, 16],
        3 => [44, 1, 26],
        4 => [32, 2, 18],
        5 => [43, 2, 24],
        6 => [27, 4, 16],
    ];

    // Level H (tahan rusak sekitar 30%), dipakai saat tengah QR ditutup logo.
    private const BLOK_H = [
        4 => [9, 4, 16],
    ];

    private int $versi;

    private int $ukuran;

    /** @var array<int, array<int, bool>> */
    private array $modul = [];

    /** @var array<int, array<int, bool>> */
    private array $fungsi = [];

    private function __construct(string $isi, private bool $tinggi = false)
    {
        $panjang = strlen($isi);
        $this->versi = 0;

        foreach ($this->tabel() as $v => [$data, $blok]) {
            if ($panjang + 2 <= $data * $blok) {
                $this->versi = $v;
                break;
            }
        }

        if ($this->versi === 0) {
            throw new InvalidArgumentException('Isi kode QR terlalu panjang.');
        }

        $this->ukuran = 17 + 4 * $this->versi;
        $this->susun($isi);
    }

    // Gambar PNG dari teks. $skala = lebar satu kotak dalam piksel.
    // $logo = true menempelkan logo EventIn di tengah (isi paling panjang 34 karakter).
    public static function png(string $isi, int $skala = 8, bool $logo = false): string
    {
        return (new self($isi, $logo && strlen($isi) <= 34))->keGambar($skala);
    }

    // Matriks gelap-terang, dipakai untuk pengujian.
    public static function matriks(string $isi): array
    {
        return (new self($isi))->modul;
    }

    private function tabel(): array
    {
        return $this->tinggi ? self::BLOK_H : self::BLOK;
    }

    private function susun(string $isi): void
    {
        $kata = $this->kataKode($isi);

        $terbaik = null;
        $skorTerbaik = PHP_INT_MAX;

        for ($mask = 0; $mask < 8; $mask++) {
            $this->kosongkan();
            $this->gambarFungsi();
            $this->isiData($kata);
            $this->terapkanMask($mask);
            $this->gambarFormat($mask);

            $skor = $this->penalti();

            if ($skor < $skorTerbaik) {
                $skorTerbaik = $skor;
                $terbaik = $this->modul;
            }
        }

        $this->modul = $terbaik;
    }

    // ---- data dan koreksi kesalahan ----

    private function kataKode(string $isi): array
    {
        [$dataPerBlok, $jumlahBlok, $ecPerBlok] = $this->tabel()[$this->versi];
        $totalData = $dataPerBlok * $jumlahBlok;

        $bit = [];
        $tambah = function (int $nilai, int $banyak) use (&$bit) {
            for ($i = $banyak - 1; $i >= 0; $i--) {
                $bit[] = ($nilai >> $i) & 1;
            }
        };

        $tambah(0b0100, 4);
        $tambah(strlen($isi), 8);
        foreach (str_split($isi) as $karakter) {
            $tambah(ord($karakter), 8);
        }

        $kapasitas = $totalData * 8;
        $tambah(0, min(4, $kapasitas - count($bit)));
        while (count($bit) % 8 !== 0) {
            $bit[] = 0;
        }

        $data = [];
        foreach (array_chunk($bit, 8) as $delapan) {
            $data[] = bindec(implode('', $delapan));
        }

        $isian = [0xEC, 0x11];
        for ($i = 0; count($data) < $totalData; $i++) {
            $data[] = $isian[$i % 2];
        }

        $blokData = array_chunk($data, $dataPerBlok);
        $generator = $this->generator($ecPerBlok);
        $blokEc = array_map(fn ($b) => $this->sisaBagi($b, $generator), $blokData);

        $hasil = [];
        for ($i = 0; $i < $dataPerBlok; $i++) {
            foreach ($blokData as $b) {
                $hasil[] = $b[$i];
            }
        }
        for ($i = 0; $i < $ecPerBlok; $i++) {
            foreach ($blokEc as $b) {
                $hasil[] = $b[$i];
            }
        }

        return $hasil;
    }

    private function kali(int $a, int $b): int
    {
        $z = 0;
        for ($i = 7; $i >= 0; $i--) {
            $z = ($z << 1) ^ (($z >> 7) * 0x11D);
            $z ^= (($b >> $i) & 1) * $a;
        }

        return $z & 0xFF;
    }

    private function generator(int $derajat): array
    {
        $hasil = array_fill(0, $derajat, 0);
        $hasil[$derajat - 1] = 1;
        $akar = 1;

        for ($i = 0; $i < $derajat; $i++) {
            for ($j = 0; $j < $derajat; $j++) {
                $hasil[$j] = $this->kali($hasil[$j], $akar);
                if ($j + 1 < $derajat) {
                    $hasil[$j] ^= $hasil[$j + 1];
                }
            }
            $akar = $this->kali($akar, 0x02);
        }

        return $hasil;
    }

    private function sisaBagi(array $data, array $generator): array
    {
        $sisa = array_fill(0, count($generator), 0);

        foreach ($data as $b) {
            $faktor = $b ^ array_shift($sisa);
            $sisa[] = 0;
            foreach ($generator as $i => $koef) {
                $sisa[$i] ^= $this->kali($koef, $faktor);
            }
        }

        return $sisa;
    }

    // ---- pola dan penempatan ----

    private function kosongkan(): void
    {
        $this->modul = array_fill(0, $this->ukuran, array_fill(0, $this->ukuran, false));
        $this->fungsi = $this->modul;
    }

    private function setFungsi(int $x, int $y, bool $gelap): void
    {
        $this->modul[$y][$x] = $gelap;
        $this->fungsi[$y][$x] = true;
    }

    private function gambarFungsi(): void
    {
        $n = $this->ukuran;

        for ($i = 0; $i < $n; $i++) {
            $this->setFungsi(6, $i, $i % 2 === 0);
            $this->setFungsi($i, 6, $i % 2 === 0);
        }

        $this->gambarPencari(3, 3);
        $this->gambarPencari($n - 4, 3);
        $this->gambarPencari(3, $n - 4);

        if ($this->versi >= 2) {
            $this->gambarPenyelaras($n - 7, $n - 7);
        }

        // Area format dipesan lebih dulu, nilainya diisi setelah mask dipilih.
        $this->gambarFormat(0);
    }

    private function gambarPencari(int $cx, int $cy): void
    {
        for ($dy = -4; $dy <= 4; $dy++) {
            for ($dx = -4; $dx <= 4; $dx++) {
                $jarak = max(abs($dx), abs($dy));
                $x = $cx + $dx;
                $y = $cy + $dy;

                if ($x >= 0 && $x < $this->ukuran && $y >= 0 && $y < $this->ukuran) {
                    $this->setFungsi($x, $y, $jarak !== 2 && $jarak !== 4);
                }
            }
        }
    }

    private function gambarPenyelaras(int $cx, int $cy): void
    {
        for ($dy = -2; $dy <= 2; $dy++) {
            for ($dx = -2; $dx <= 2; $dx++) {
                $this->setFungsi($cx + $dx, $cy + $dy, max(abs($dx), abs($dy)) !== 1);
            }
        }
    }

    private function gambarFormat(int $mask): void
    {
        $n = $this->ukuran;
        $data = (($this->tinggi ? 2 : 0) << 3) | $mask; // level M = 00, H = 10
        $sisa = $data;
        for ($i = 0; $i < 10; $i++) {
            $sisa = ($sisa << 1) ^ (($sisa >> 9) * 0x537);
        }
        $bit = (($data << 10) | $sisa) ^ 0x5412;
        $ambil = fn (int $i) => (($bit >> $i) & 1) !== 0;

        for ($i = 0; $i <= 5; $i++) {
            $this->setFungsi(8, $i, $ambil($i));
        }
        $this->setFungsi(8, 7, $ambil(6));
        $this->setFungsi(8, 8, $ambil(7));
        $this->setFungsi(7, 8, $ambil(8));
        for ($i = 9; $i < 15; $i++) {
            $this->setFungsi(14 - $i, 8, $ambil($i));
        }

        for ($i = 0; $i < 8; $i++) {
            $this->setFungsi($n - 1 - $i, 8, $ambil($i));
        }
        for ($i = 8; $i < 15; $i++) {
            $this->setFungsi(8, $n - 15 + $i, $ambil($i));
        }
        $this->setFungsi(8, $n - 8, true);
    }

    private function isiData(array $kata): void
    {
        $n = $this->ukuran;
        $i = 0;
        $total = count($kata) * 8;

        for ($kanan = $n - 1; $kanan >= 1; $kanan -= 2) {
            if ($kanan === 6) {
                $kanan = 5;
            }

            for ($vert = 0; $vert < $n; $vert++) {
                for ($j = 0; $j < 2; $j++) {
                    $x = $kanan - $j;
                    $naik = (($kanan + 1) & 2) === 0;
                    $y = $naik ? $n - 1 - $vert : $vert;

                    if (! $this->fungsi[$y][$x] && $i < $total) {
                        $this->modul[$y][$x] = (($kata[$i >> 3] >> (7 - ($i & 7))) & 1) !== 0;
                        $i++;
                    }
                }
            }
        }
    }

    private function terapkanMask(int $mask): void
    {
        for ($y = 0; $y < $this->ukuran; $y++) {
            for ($x = 0; $x < $this->ukuran; $x++) {
                if ($this->fungsi[$y][$x]) {
                    continue;
                }

                $balik = match ($mask) {
                    0 => ($x + $y) % 2 === 0,
                    1 => $y % 2 === 0,
                    2 => $x % 3 === 0,
                    3 => ($x + $y) % 3 === 0,
                    4 => (intdiv($x, 3) + intdiv($y, 2)) % 2 === 0,
                    5 => $x * $y % 2 + $x * $y % 3 === 0,
                    6 => ($x * $y % 2 + $x * $y % 3) % 2 === 0,
                    default => (($x + $y) % 2 + $x * $y % 3) % 2 === 0,
                };

                if ($balik) {
                    $this->modul[$y][$x] = ! $this->modul[$y][$x];
                }
            }
        }
    }

    // Nilai penalti sesuai aturan umum QR; mask dengan nilai terkecil dipakai.
    private function penalti(): int
    {
        $n = $this->ukuran;
        $skor = 0;
        $gelap = 0;

        $garis = [];
        for ($i = 0; $i < $n; $i++) {
            $garis[] = $this->modul[$i];
            $kolom = [];
            for ($j = 0; $j < $n; $j++) {
                $kolom[] = $this->modul[$j][$i];
            }
            $garis[] = $kolom;
        }

        foreach ($garis as $baris) {
            $jalan = 1;
            for ($i = 1; $i < $n; $i++) {
                if ($baris[$i] === $baris[$i - 1]) {
                    $jalan++;
                    if ($jalan === 5) {
                        $skor += 3;
                    } elseif ($jalan > 5) {
                        $skor++;
                    }
                } else {
                    $jalan = 1;
                }
            }

            $teks = implode('', array_map(fn ($b) => $b ? '1' : '0', $baris));
            $skor += 40 * (substr_count($teks, '10111010000') + substr_count($teks, '00001011101'));
        }

        for ($y = 0; $y < $n; $y++) {
            for ($x = 0; $x < $n; $x++) {
                if ($this->modul[$y][$x]) {
                    $gelap++;
                }
                if ($x + 1 < $n && $y + 1 < $n
                    && $this->modul[$y][$x] === $this->modul[$y][$x + 1]
                    && $this->modul[$y][$x] === $this->modul[$y + 1][$x]
                    && $this->modul[$y][$x] === $this->modul[$y + 1][$x + 1]) {
                    $skor += 3;
                }
            }
        }

        $persen = $gelap * 100 / ($n * $n);
        $skor += (int) (abs($persen - 50) / 5) * 10;

        return $skor;
    }

    // ---- gambar PNG ----

    private function keGambar(int $skala): string
    {
        $tepi = 4;
        $sisi = ($this->ukuran + 2 * $tepi) * $skala;

        // Gambar berlogo harus berwarna (RGB), yang polos cukup hitam-putih.
        $logo = $this->tinggi ? LogoQr::rgba() : null;
        $sisiLogo = (int) round(7.5 * $skala);
        $awal = intdiv($sisi - $sisiLogo, 2);

        $mentah = '';
        for ($py = 0; $py < $sisi; $py++) {
            $my = intdiv($py, $skala) - $tepi;
            $baris = '';

            for ($px = 0; $px < $sisi; $px++) {
                $mx = intdiv($px, $skala) - $tepi;
                $gelap = $mx >= 0 && $my >= 0 && $mx < $this->ukuran && $my < $this->ukuran && $this->modul[$my][$mx];
                $warna = $gelap ? "\x00" : "\xFF";

                if ($logo !== null) {
                    $warna = str_repeat($warna, 3);
                    $lx = $px - $awal;
                    $ly = $py - $awal;

                    if ($lx >= 0 && $ly >= 0 && $lx < $sisiLogo && $ly < $sisiLogo) {
                        $warna = $this->campur($logo, intdiv($lx * LogoQr::SISI, $sisiLogo), intdiv($ly * LogoQr::SISI, $sisiLogo), $gelap);
                    }
                }

                $baris .= $warna;
            }

            $mentah .= "\x00" . $baris;
        }

        $potong = fn (string $jenis, string $isi) => pack('N', strlen($isi)) . $jenis . $isi
            . pack('N', crc32($jenis . $isi));

        return "\x89PNG\r\n\x1a\n"
            . $potong('IHDR', pack('NNCCCCC', $sisi, $sisi, 8, $logo === null ? 0 : 2, 0, 0, 0))
            . $potong('IDAT', gzcompress($mentah, 6))
            . $potong('IEND', '');
    }

    // Menimpa satu piksel logo (boleh tembus pandang) di atas kotak QR.
    private function campur(string $logo, int $x, int $y, bool $gelap): string
    {
        $i = ($y * LogoQr::SISI + $x) * 4;
        $a = ord($logo[$i + 3]);
        $dasar = $gelap ? 0 : 255;
        $hasil = '';

        for ($k = 0; $k < 3; $k++) {
            $hasil .= chr(intdiv(ord($logo[$i + $k]) * $a + $dasar * (255 - $a) + 127, 255));
        }

        return $hasil;
    }
}
