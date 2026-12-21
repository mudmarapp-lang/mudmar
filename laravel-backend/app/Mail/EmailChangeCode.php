<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;

class EmailChangeCode extends Mailable
{
    public function __construct(public string $code) {}

    public function build(): static
    {
        return $this->subject('مضمار — رمز التحقق من البريد الإلكتروني')
            ->view('emails.email-change-code')
            ->text('emails.text.email-change-code');
    }
}
