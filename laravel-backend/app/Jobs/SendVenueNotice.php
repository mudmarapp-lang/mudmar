<?php

namespace App\Jobs;

use App\Models\Booking;
use App\Models\OwnerBookingRequest;
use App\Models\User;
use App\Services\NotificationDelivery;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendVenueNotice implements ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public function __construct(public int $bookingId, public bool $requestOnly = false) {}

    public function handle(NotificationDelivery $delivery): void
    {
        $model = $this->requestOnly ? OwnerBookingRequest::class : Booking::class;
        $booking = $model::with('place.organization', 'user')->find($this->bookingId);
        if (! $booking?->place || ($this->requestOnly && $booking->expires_at->isPast()) || ! in_array($booking->status, ['pending', 'confirmed'], true)) {
            return;
        }
        $kind = $this->requestOnly ? 'request' : 'booking';
        if (! NotificationDelivery::claim("venue:$kind:$this->bookingId")) {
            return;
        }
        $values = ['venue' => $booking->place->name, 'number' => $booking->id];
        if ($booking->status === 'pending' && $booking->user) {
            rescue(fn () => $delivery->event($booking->user, 'pending', $values, $this->requestOnly ? null : $booking->id));
        }
        if (! $booking->place->organization?->is_active) {
            return;
        }
        $owners = User::whereHas('organizations', fn ($q) => $q->where('organizations.id', $booking->place->organization_id)
            ->where('organization_users.role', 'owner')->where('organization_users.is_active', true));
        foreach ($owners->lazyById(50) as $owner) {
            rescue(fn () => $delivery->event($owner, $this->requestOnly ? 'owner_request' : 'owner', $values));
        }
    }
}
