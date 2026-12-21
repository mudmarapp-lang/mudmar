<?php

namespace App\Models;

use App\Casts\WholeRiyal;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Payment extends DomainModel
{
    protected $hidden = ['checkout_url'];

    protected $table = 'payments';

    protected function casts(): array
    {
        return [
            'amount_riyal' => WholeRiyal::class,
            'review_after' => 'datetime',
            'checkout_url' => 'encrypted', 'checkout_expires_at' => 'datetime', 'needs_review' => 'boolean', 'paid_at' => 'datetime',
        ];
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function refunds(): HasMany
    {
        return $this->hasMany(Refund::class);
    }

    public function webhookEvents(): HasMany
    {
        return $this->hasMany(PaymentWebhookEvent::class);
    }
}
