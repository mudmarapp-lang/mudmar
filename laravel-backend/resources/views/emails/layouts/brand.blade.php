<!DOCTYPE html>
<html lang="{{ $noticeLanguage ?? 'ar' }}" dir="{{ ($noticeLanguage ?? 'ar') === 'en' ? 'ltr' : 'rtl' }}">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="color-scheme" content="light">
    <meta name="supported-color-schemes" content="light">
    <title>@yield('title', 'مضمار | Mudmar')</title>
    <style>
        body, table, td { margin: 0; padding: 0; }
        table { border-collapse: collapse; mso-table-lspace: 0; mso-table-rspace: 0; }
        body { -webkit-text-size-adjust: 100%; -ms-text-size-adjust: 100%; }
        @media only screen and (max-width: 620px) {
            .email-shell { padding: 20px 12px !important; }
            .email-header { padding: 28px 24px !important; }
            .email-content { padding: 32px 24px !important; }
            .email-heading { font-size: 26px !important; }
            .email-code { font-size: 34px !important; letter-spacing: 8px !important; }
        }
    </style>
</head>
<body style="margin:0; padding:0; width:100%; background-color:#F7F8F2; color:#163C35; font-family:Tahoma,Arial,sans-serif;">
    <div style="display:none; font-size:1px; line-height:1px; color:#F7F8F2; max-height:0; max-width:0; opacity:0; overflow:hidden; mso-hide:all;">@yield('preheader')</div>
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" bgcolor="#F7F8F2">
        <tr>
            <td class="email-shell" align="center" style="padding:40px 20px;">
                <!--[if mso]><table role="presentation" width="600" align="center"><tr><td><![endif]-->
                <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;">
                    <tr>
                        <td class="email-header" bgcolor="#165D4B" style="padding:32px 40px; border-radius:24px 24px 0 0;">
                            <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                                <tr>
                                    <td align="right" dir="rtl" style="color:#F7F8F2; font-size:40px; line-height:1.4; font-weight:bold;">مضمار</td>
                                    <td align="left" lang="en" dir="ltr" style="color:#D6F279; font-family:Arial,sans-serif; font-size:12px; letter-spacing:3px; font-weight:bold;">MUDMAR</td>
                                </tr>
                                <tr>
                                    <td colspan="2" align="right" dir="rtl" style="padding-top:8px; color:#EAF1E7; font-size:13px; line-height:1.8;">كل رياضة، ولها مضمار.</td>
                                </tr>
                            </table>
                        </td>
                    </tr>
                    <tr>
                        <td height="4" bgcolor="#D6F279" style="height:4px; font-size:0; line-height:0;">&nbsp;</td>
                    </tr>
                    <tr>
                        <td class="email-content" align="{{ ($noticeLanguage ?? 'ar') === 'en' ? 'left' : 'right' }}" dir="{{ ($noticeLanguage ?? 'ar') === 'en' ? 'ltr' : 'rtl' }}" bgcolor="#FFFFFF" style="padding:40px; border:1px solid #E3E9DF; border-top:0; border-radius:0 0 24px 24px; font-size:16px; line-height:1.9;">
                            @yield('content')
                        </td>
                    </tr>
                    <tr>
                        <td align="center" style="padding:24px 16px 0; color:#65766F; font-size:12px; line-height:1.9;">
                            @if (($noticeLanguage ?? null) !== 'en')
                            <p dir="rtl" style="margin:0 0 4px;">رسالة آلية من مضمار، لا تحتاج إلى الرد عليها.</p>
                            @endif
                            @if (($noticeLanguage ?? null) !== 'ar')
                            <p lang="en" dir="ltr" style="margin:0 0 12px;">This is an automated email. Please do not reply.</p>
                            @endif
                            <p dir="ltr" style="margin:0;">&copy; {{ now()->year }} <span lang="ar">مضمار</span> &middot; Mudmar</p>
                        </td>
                    </tr>
                </table>
                <!--[if mso]></td></tr></table><![endif]-->
            </td>
        </tr>
    </table>
</body>
</html>
