<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;

class LoginCode extends Mailable
{
    public function __construct(public string $code) {}

    public function build(): static
    {
        return $this->subject('مضمار — رمز تسجيل الدخول')
            ->view('emails.login-code')
            ->text('emails.text.login-code');
    }
}
