<?php

namespace App\Mail;

use App\Models\Registration;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

// Email berisi QR tiket, dikirim setelah pendaftaran aktif (gratis, atau pembayaran terkonfirmasi).
class TiketTerdaftar extends Mailable
{
    public function __construct(public Registration $registration)
    {
    }

    public function envelope(): Envelope
    {
        $awalan = $this->registration->nama_tim !== null ? 'Tim terdaftar: ' : 'Tiket aktif: ';

        return new Envelope(subject: $awalan . $this->registration->event->judul);
    }

    public function content(): Content
    {
        return new Content(view: 'emails.tiket-terdaftar');
    }
}
