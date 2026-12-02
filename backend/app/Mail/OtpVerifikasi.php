<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

class OtpVerifikasi extends Mailable
{
    public function __construct(
        public string $nama,
        public string $kode,
        public int $menit = 10,
    ) {
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: 'Kode verifikasi EventIn');
    }

    public function content(): Content
    {
        return new Content(view: 'emails.otp');
    }
}
