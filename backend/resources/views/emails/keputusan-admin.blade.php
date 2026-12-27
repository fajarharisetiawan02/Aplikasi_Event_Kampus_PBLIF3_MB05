@extends('emails._layout', ['namaPenerima' => $nama])
@section('judul', \Illuminate\Support\Str::before($subjek, ':'))
@section('isi')
  <p style="font-size:15px;line-height:1.65;margin:0 0 6px;">
    <b>{{ $judul }}</b>
    <span style="color:{{ $disetujui ? '#15803D' : '#B91C1C' }};font-weight:700;"> &nbsp;{{ $label ?? ($disetujui ? 'Disetujui' : 'Ditolak') }}</span>
  </p>
  <p style="font-size:15px;line-height:1.65;margin:0 0 18px;">{{ $isi }}</p>
  @if ($rincian)
    @include('emails._rincian', ['baris' => $rincian])
  @endif
  @if ($alasan)
    <div style="border-left:3px solid #D1D5DB;padding:2px 0 2px 14px;margin:0 0 20px;">
      <div style="font-size:13px;color:#6B7280;margin-bottom:2px;">Alasan dari admin</div>
      <div style="font-size:15px;line-height:1.65;">{{ $alasan }}</div>
    </div>
  @endif
  <p style="font-size:14px;line-height:1.65;color:#6B7280;margin:0;">Buka aplikasi EventIn untuk melihat detailnya.</p>
@endsection
