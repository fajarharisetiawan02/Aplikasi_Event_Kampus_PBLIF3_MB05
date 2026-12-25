<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

class OtpResetSandi extends Mailable
{
    public function __construct(
        public string $nama,
        public string $kode,
        public int $menit = 15,
    ) {
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: 'Kode atur ulang password');
    }

    public function content(): Content
    {
        return new Content(view: 'emails.reset-sandi');
    }
}
