@extends('emails.layouts.brand')

@section('title', 'تأكيد بريدك الإلكتروني | Mudmar')
@section('preheader', 'أكّد بريدك الإلكتروني في مضمار. رمز التحقق صالح لمدة 10 دقائق. Verify your email with Mudmar.')

@section('content')
    <p style="margin:0 0 12px; color:#165D4B; font-size:12px; font-weight:bold;">حسابك في مضمار</p>
    <h1 class="email-heading" style="margin:0 0 16px; color:#163C35; font-size:30px; line-height:1.6; font-weight:bold;">خطوة أخيرة لتأكيد بريدك.</h1>
    <p style="margin:0 0 28px; color:#65766F;">أدخل الرمز التالي في تطبيق مضمار لتأكيد بريدك الإلكتروني الجديد وإضافته إلى حسابك.</p>

    <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
        <tr>
            <td align="center" bgcolor="#EAF1E7" style="padding:24px 16px; border:1px solid #E3E9DF; border-radius:16px;">
                <p style="margin:0 0 12px; color:#165D4B; font-size:13px; line-height:1.8;">رمز التحقق <span lang="en" dir="ltr">&middot; Verification code</span></p>
                <p class="email-code" dir="ltr" style="margin:0; color:#163C35; font-family:'Courier New',monospace; font-size:40px; font-weight:bold; line-height:1.4; letter-spacing:10px; text-align:center;">{{ $code }}</p>
                <p style="margin:14px 0 0; color:#65766F; font-size:12px; line-height:1.8;">صالح لمدة 10 دقائق <span lang="en" dir="ltr">&middot; Valid for 10 minutes</span></p>
            </td>
        </tr>
    </table>

    <p style="margin:24px 0 0; color:#163C35; font-size:14px;">لا تشارك هذا الرمز مع أي شخص. لن يطلب منك فريق مضمار مشاركته.</p>
    <p style="margin:8px 0 0; color:#65766F; font-size:13px;">إذا لم تطلب تغيير بريدك الإلكتروني، تجاهل هذه الرسالة. سيبقى بريدك الحالي كما هو.</p>

    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:28px;">
        <tr>
            <td align="left" lang="en" dir="ltr" style="padding-top:24px; border-top:1px solid #E3E9DF;">
                <h2 style="margin:0 0 12px; color:#163C35; font-family:Arial,sans-serif; font-size:20px; line-height:1.5;">One last step to verify your email.</h2>
                <p style="margin:0 0 12px; color:#65766F; font-size:14px; line-height:1.8;">Enter the code above in the Mudmar app to confirm your new email address. It expires in 10 minutes.</p>
                <p style="margin:0 0 8px; color:#163C35; font-size:13px; line-height:1.8;">Keep this code private. The Mudmar team will never ask you to share it.</p>
                <p style="margin:0; color:#65766F; font-size:13px; line-height:1.8;">If you didn’t request this change, you can ignore this email. Your current email address will stay unchanged.</p>
            </td>
        </tr>
    </table>
@endsection
