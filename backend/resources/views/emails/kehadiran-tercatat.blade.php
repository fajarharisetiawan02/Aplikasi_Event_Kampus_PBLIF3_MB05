@extends('emails._layout', ['namaPenerima' => $registration->user->nama])
@section('judul', 'Kehadiran tercatat')
@section('isi')
  <p style="font-size:15px;line-height:1.65;margin:0 0 20px;">
    Kehadiran Anda di <b>{{ $registration->event->judul }}</b> sudah tercatat. Terima kasih sudah hadir.
  </p>
  @include('emails._rincian', ['baris' => [
    ['Event', $registration->event->judul],
    ['Kode tiket', $registration->kode, true],
    ['Tanggal', \App\Support\Waktu::jadwal($registration->event)],
    ['Lokasi', $registration->event->lokasi],
  ]])
@endsection
