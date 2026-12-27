<?php

namespace App\Mail;

use App\Models\Registration;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

// Email konfirmasi setelah check-in berhasil.
class KehadiranTercatat extends Mailable
{
    public function __construct(public Registration $registration)
    {
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: 'Kehadiran tercatat: ' . $this->registration->event->judul);
    }

    public function content(): Content
    {
        return new Content(view: 'emails.kehadiran-tercatat');
    }
}
