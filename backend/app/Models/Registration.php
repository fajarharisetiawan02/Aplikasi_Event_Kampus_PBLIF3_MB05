<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Registration extends Model
{
    public const AKTIF = ['menunggu_pembayaran', 'lunas', 'hadir'];

    protected $fillable = [
        'user_id', 'event_id', 'ticket_type_id', 'kode', 'nama_jenis', 'jumlah', 'total_harga', 'metode', 'status',
        'paykita_order_id', 'pay_amount', 'qris', 'checkout_url', 'expires_at',
        'nama_tim', 'anggota',
    ];

    protected function casts(): array
    {
        return [
            'pay_amount' => 'integer',
            'expires_at' => 'datetime',
            'anggota' => 'array',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function event(): BelongsTo
    {
        return $this->belongsTo(Event::class);
    }

    public function ticketType(): BelongsTo
    {
        return $this->belongsTo(TicketType::class);
    }

    public function refund(): HasOne
    {
        return $this->hasOne(Refund::class);
    }

    // Refund hanya untuk tiket QRIS yang sudah dibayar dari event yang dibatalkan.
    // Refund hanya untuk uang QRIS yang masuk ke platform.
    public function bisaRefund(): bool
    {
        return $this->relationLoaded('event')
            && $this->event->status === 'cancelled'
            && $this->metode === 'qris'
            && $this->status === 'lunas'
            && $this->total_harga > 0
            && $this->refund === null;
    }

    public function nominalRefund(): int
    {
        return (int) ($this->pay_amount ?: $this->total_harga);
    }

    public function isAktif(): bool
    {
        return in_array($this->status, self::AKTIF, true);
    }

    public function toApiArray(): array
    {
        $data = [
            'id' => $this->id,
            'kode' => $this->kode,
            'jumlah' => $this->jumlah,
            'total_harga' => $this->total_harga,
            'metode' => $this->metode,
            'status' => $this->status,
            'dibuat' => $this->created_at?->toIso8601String(),
        ];

        // Nama jenis tiket (Reguler, VIP, ...). Tidak ada untuk event tanpa jenis tiket.
        if ($this->nama_jenis !== null) {
            $data['jenis'] = $this->nama_jenis;
        }

        if ($this->nama_tim !== null) {
            $data['nama_tim'] = $this->nama_tim;
            $data['anggota'] = $this->anggota ?? [];
        }

        if ($this->relationLoaded('event')) {
            $data['event'] = $this->event->toApiArray();
            $data['bisa_refund'] = $this->bisaRefund();
            $data['refund'] = $this->refund?->toApiArray();

            // Data QRIS hanya untuk pemilik tiket (relasi event dimuat saat tiket sendiri ditampilkan).
            if ($this->metode === 'qris' && $this->paykita_order_id) {
                $data['pembayaran'] = [
                    'pay_amount' => $this->pay_amount,
                    'qris' => $this->qris,
                    'checkout_url' => $this->checkout_url,
                    'expires_at' => $this->expires_at?->toIso8601String(),
                ];
            }
        }

        if ($this->relationLoaded('user')) {
            $data['peserta'] = [
                'id' => $this->user->id,
                'nama' => $this->user->nama,
                'email' => $this->user->email,
                'nim' => $this->user->nim,
                'no_hp' => $this->user->no_hp,
            ];
        }

        return $data;
    }
}
