<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;

class EmailChangeCode extends Mailable
{
    public function __construct(public string $code) {}

    public function build(): static
    {
        return $this->subject('Mudmar — رمز التحقق من البريد الإلكتروني')
            ->html('<p>رمز التحقق من بريدك الإلكتروني في مضمار / Your Mudmar email verification code:</p><p><strong>'.$this->code.'</strong></p><p>صالح لمدة 10 دقائق. لا تشارك الرمز مع أي شخص. / Valid for 10 minutes. Do not share this code.</p>');
    }
}
