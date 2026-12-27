@extends('emails._layout', ['namaPenerima' => $nama])
@section('judul', 'Kode atur ulang password')
@section('isi')
  <p style="font-size:15px;line-height:1.65;margin:0 0 18px;">Masukkan kode berikut di aplikasi EventIn untuk mengatur ulang password Anda.</p>
  @include('emails._kode', ['label' => 'Kode atur ulang password', 'kode' => $kode])
  <p style="font-size:14px;line-height:1.65;margin:0 0 8px;">Kode berlaku {{ $menit }} menit. Jangan berikan kode ini kepada siapa pun.</p>
  <p style="font-size:14px;line-height:1.65;color:#6B7280;margin:0;">Jika Anda tidak meminta ini, abaikan email ini. Password Anda tidak berubah.</p>
@endsection
