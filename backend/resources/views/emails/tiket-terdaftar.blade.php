@extends('emails._layout', ['namaPenerima' => $registration->user->nama])
@section('judul', $registration->nama_tim !== null ? 'Tim terdaftar' : 'Tiket aktif')
@section('isi')
  <p style="font-size:15px;line-height:1.65;margin:0 0 20px;">
    @if ($registration->nama_tim !== null)
      Tim Anda sudah terdaftar di <b>{{ $registration->event->judul }}</b>.
    @else
      Tiket Anda untuk <b>{{ $registration->event->judul }}</b> sudah aktif.
    @endif
    Tunjukkan QR di bawah ini kepada panitia saat masuk. Anda tidak perlu membuka aplikasi.
  </p>
  <div style="text-align:center;border:1px solid #D1D5DB;border-radius:6px;padding:22px 12px 16px;margin:0 0 22px;">
    <img src="{{ $message->embedData(\App\Support\KodeQr::png($registration->kode, logo: true), 'tiket-' . $registration->kode . '.png', 'image/png') }}"
         alt="QR tiket {{ $registration->kode }}" width="200" height="200" style="display:inline-block;">
    <div style="font-size:16px;font-weight:700;letter-spacing:1px;font-family:'Courier New',monospace;margin-top:10px;color:#111827;">{{ $registration->kode }}</div>
  </div>
  @php
    $rincian = [
      ['Event', $registration->event->judul],
      ['Tanggal', \App\Support\Waktu::jadwal($registration->event)],
      ['Lokasi', $registration->event->lokasi],
    ];
    if ($registration->nama_jenis) { $rincian[] = ['Jenis tiket', $registration->nama_jenis]; }
    if ($registration->nama_tim !== null) { $rincian[] = ['Tim', $registration->nama_tim]; }
  @endphp
  @include('emails._rincian', ['baris' => $rincian])
  <p style="font-size:14px;line-height:1.65;margin:0 0 8px;">Tiket hanya dapat dipindai pada hari event dan hanya satu kali.</p>
  <p style="font-size:14px;line-height:1.65;color:#6B7280;margin:0;">Jangan bagikan email ini kepada siapa pun, karena QR di dalamnya adalah tiket Anda.</p>
@endsection
