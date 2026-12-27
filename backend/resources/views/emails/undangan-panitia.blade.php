@extends('emails._layout', ['namaPenerima' => $panitia->user->nama])
@section('judul', 'Undangan panitia')
@section('isi')
  <p style="font-size:15px;line-height:1.65;margin:0 0 20px;">
    Anda diundang menjadi panitia untuk event <b>{{ $panitia->event->judul }}</b>.
    Tugas Anda memindai QR tiket peserta di aplikasi EventIn.
  </p>
  @include('emails._rincian', ['baris' => [
    ['Event', $panitia->event->judul],
    ['Tanggal', \App\Support\Waktu::jadwal($panitia->event)],
    ['Lokasi', $panitia->event->lokasi],
  ]])
  <p style="font-size:15px;line-height:1.65;margin:0 0 10px;">Masuk ke aplikasi memakai akun berikut:</p>
  @include('emails._rincian', ['baris' => [
    ['Email', $panitia->user->email],
    ['Password awal', $password, true],
  ]])
  <p style="font-size:14px;line-height:1.65;margin:0 0 8px;">Akun ini hanya bisa dipakai untuk memindai tiket event tersebut.</p>
  <p style="font-size:14px;line-height:1.65;color:#6B7280;margin:0;">Jangan bagikan email ini ke orang lain. Abaikan jika Anda tidak merasa diundang.</p>
@endsection
