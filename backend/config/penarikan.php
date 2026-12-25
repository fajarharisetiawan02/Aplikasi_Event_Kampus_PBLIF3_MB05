<?php

return [
    // Nominal penarikan paling kecil (rupiah).
    'minimum' => (int) env('PENARIKAN_MINIMUM', 10000),

    // Potongan biaya layanan dari hasil penjualan, dalam persen (0 sampai 50). Bawaan: tanpa potongan.
    'biaya_persen' => (float) env('PENARIKAN_BIAYA_PERSEN', 0),

    // Batas pencairan: paling lambat sekian hari kerja sejak pengajuan dibuat.
    'hari_kerja_cair' => (int) env('PENARIKAN_HARI_KERJA', 7),
];
