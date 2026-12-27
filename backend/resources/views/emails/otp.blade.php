@extends('emails._layout', ['namaPenerima' => $nama])
@section('judul', 'Kode verifikasi')
@section('isi')
  <p style="font-size:15px;line-height:1.65;margin:0 0 18px;">Masukkan kode berikut di aplikasi EventIn untuk memverifikasi email Anda.</p>
  @include('emails._kode', ['label' => 'Kode verifikasi', 'kode' => $kode])
  <p style="font-size:14px;line-height:1.65;margin:0 0 8px;">Kode berlaku {{ $menit }} menit. Jangan berikan kode ini kepada siapa pun.</p>
  <p style="font-size:14px;line-height:1.65;color:#6B7280;margin:0;">Jika Anda tidak mendaftar di EventIn, abaikan email ini.</p>
@endsection
