<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>@yield('judul')</title>
</head>
<body style="margin:0;padding:0;background:#F3F4F6;font-family:'Segoe UI',Helvetica,Arial,sans-serif;color:#1F2937;">
  <div style="max-width:560px;margin:0 auto;padding:24px 12px;">
    <div style="background:#ffffff;border:1px solid #E5E7EB;border-radius:8px;overflow:hidden;">
      <div style="padding:30px 32px 32px;">
        @include('emails._logo')
        <div style="border-top:1px solid #E5E7EB;margin:20px 0 26px;font-size:0;line-height:0;">&nbsp;</div>
        <h1 style="font-size:20px;line-height:1.35;font-weight:700;margin:0 0 18px;color:#111827;">@yield('judul')</h1>
        <p style="font-size:15px;line-height:1.65;margin:0 0 14px;">Halo {{ $namaPenerima }},</p>
        @yield('isi')
      </div>
      <div style="background:#F9FAFB;border-top:1px solid #E5E7EB;padding:20px 32px 22px;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
          <tr>
            <td width="50%" valign="top" style="padding:0 14px 0 0;">
              <div style="font-size:13px;font-weight:700;color:#374151;margin-bottom:4px;">EventIn</div>
              <div style="font-size:13px;line-height:1.6;color:#6B7280;">Aplikasi informasi dan pendaftaran event kampus.</div>
            </td>
            <td width="50%" valign="top" style="padding:0 0 0 14px;border-left:1px solid #E5E7EB;">
              <div style="font-size:13px;font-weight:700;color:#374151;margin-bottom:4px;">Butuh bantuan?</div>
              <div style="font-size:13px;line-height:1.6;color:#6B7280;">Buka menu Bantuan di aplikasi EventIn untuk panduan dan pertanyaan umum.</div>
            </td>
          </tr>
        </table>
        <div style="border-top:1px solid #E5E7EB;margin-top:16px;padding-top:12px;font-size:12px;line-height:1.7;color:#9CA3AF;">
          Email ini dikirim otomatis oleh aplikasi EventIn. Mohon tidak membalas email ini.
        </div>
      </div>
    </div>
  </div>
</body>
</html>
