@extends('emails.layouts.brand')

@section('title', 'رمز تسجيل الدخول | Mudmar')
@section('preheader', 'رمز تسجيل الدخول إلى مضمار صالح لمدة 10 دقائق. Your Mudmar sign-in code is valid for 10 minutes.')

@section('content')
    <h1 class="email-heading" style="margin:0 0 16px; color:#163C35; font-size:30px;">رمز تسجيل الدخول إلى مضمار</h1>
    <p>أدخل هذا الرمز في تطبيق مضمار خلال 10 دقائق لإتمام تسجيل الدخول.</p>
    <p class="email-code" dir="ltr" style="padding:24px 8px; background:#EAF1E7; border-radius:16px; color:#163C35; font:bold 40px monospace; letter-spacing:8px; text-align:center;">{{ $code }}</p>
    <p>لا تشارك الرمز مع أي شخص. إذا لم تطلب تسجيل الدخول، تجاهل هذه الرسالة.</p>
    <div lang="en" dir="ltr" style="text-align:left; border-top:1px solid #E3E9DF;">
        <h2 style="font-size:20px;">Your Mudmar sign-in code</h2>
        <p>Enter the code above in the Mudmar app within 10 minutes to sign in.</p>
        <p>Never share this code. If you didn’t request it, ignore this email.</p>
    </div>
@endsection
