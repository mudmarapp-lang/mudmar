<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;

class AppNotice extends Mailable
{
    public function __construct(public string $heading, public string $contentText, public string $noticeLanguage) {}

    public function build(): static
    {
        return $this->subject(($this->noticeLanguage === 'en' ? 'Mudmar' : 'مضمار').' — '.$this->heading)
            ->view('emails.notice')->text('emails.text.notice');
    }
}
