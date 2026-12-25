<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:0 0 22px;border-top:1px solid #EEF0F3;">
  @foreach ($baris as $b)
    <tr>
      <td style="font-size:13px;color:#6B7280;padding:10px 12px 10px 0;border-bottom:1px solid #EEF0F3;vertical-align:top;width:36%;">{{ $b[0] }}</td>
      <td style="font-size:15px;color:#111827;padding:10px 0;border-bottom:1px solid #EEF0F3;vertical-align:top;{{ ($b[2] ?? false) ? "font-family:'Courier New',monospace;font-weight:700;letter-spacing:0.5px;" : '' }}">{{ $b[1] }}</td>
    </tr>
  @endforeach
</table>
