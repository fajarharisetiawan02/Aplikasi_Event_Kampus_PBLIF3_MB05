<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

// Email hasil keputusan admin: disetujui, ditolak, event dibatalkan, atau refund selesai.
// Label lencana bisa diganti lewat $label, warnanya mengikuti $disetujui (hijau atau merah).
class KeputusanAdmin extends Mailable
{
    public function __construct(
        public string $subjek,
        public string $nama,
        public string $judul,
        public bool $disetujui,
        public string $isi,
        public ?string $alasan = null,
        public ?string $label = null,
        public array $rincian = [],
    ) {
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: $this->subjek);
    }

    public function content(): Content
    {
        return new Content(view: 'emails.keputusan-admin');
    }
}
