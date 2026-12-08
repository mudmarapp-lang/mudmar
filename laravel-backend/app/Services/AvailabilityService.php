<?php

namespace App\Services;

use App\Models\Resource;
use Carbon\CarbonImmutable;
use Illuminate\Validation\ValidationException;

class AvailabilityService
{
    public function quote(Resource $resource, CarbonImmutable $start, int $duration): int
    {
        $start = $start->setTimezone('Asia/Riyadh');
        $end = $start->addMinutes($duration);
        $place = $resource->place;
        $this->require($resource->is_active && $place && $place->status === 'published' && $place->organization->is_active, __('This place is not available.'));
        $this->require(in_array($place->booking_type, ['slots', 'both'], true), __('This place does not offer time slots.'));
        $this->require($start->isFuture() && $start->isSameDay($end) && $start->second === 0, __('Choose a future time within one Riyadh calendar day.'));
        $this->require($resource->bookingOptions()->where('is_active', true)->where('duration_minutes', $duration)->exists(), __('This duration is unavailable.'));
        $s = $start->format('H:i:s');
        $e = $end->format('H:i:s');
        $this->require($place->openingHours()->where('weekday', $start->dayOfWeek)->where('opens_at', '<=', $s)->where('closes_at', '>=', $e)->exists(), __('The place is closed at this time.'));
        $exception = $resource->availabilityExceptions()->whereDate('date', $start->toDateString())->first();
        if ($exception) {
            $this->require(! $exception->is_closed && $exception->starts_at <= $s && $exception->ends_at >= $e, __('The resource is closed at this time.'));
            $windowStart = $exception->starts_at;
        } else {
            $rule = $resource->availabilityRules()->where('weekday', $start->dayOfWeek)->where('starts_at', '<=', $s)->where('ends_at', '>=', $e)->first();
            $this->require($rule !== null, __('This time is outside resource availability.'));
            $windowStart = $rule->starts_at;
        }
        $opening = CarbonImmutable::parse($start->toDateString().' '.$windowStart, 'Asia/Riyadh');
        $this->require(((int) $opening->diffInMinutes($start)) % $resource->slot_interval_minutes === 0, __('This start time is not on a booking interval.'));
        $price = $resource->priceRules()->where('weekday', $start->dayOfWeek)->where('duration_minutes', $duration)->where('starts_at', '<=', $s)->where('ends_at', '>=', $e)->first();
        $this->require($price !== null, __('No price is configured for this period.'));

        return $price->price_riyal;
    }

    public function slots(Resource $resource, string $date, int $duration): array
    {
        $day = CarbonImmutable::parse($date, 'Asia/Riyadh')->startOfDay();
        $this->require($day->betweenIncluded(now()->startOfDay(), now()->addDays(90)->endOfDay()), __('Availability can be checked up to 90 days ahead.'));
        $interval = max(1, (int) $resource->slot_interval_minutes);
        $slots = [];
        for ($start = $day; $start->isSameDay($day); $start = $start->addMinutes($interval)) {
            try {
                $price = $this->quote($resource, $start, $duration);
            } catch (ValidationException) {
                continue;
            }
            $end = $start->addMinutes($duration);
            $busy = $resource->slotBookings()->where('blocks_availability', true)->where('starts_at', '<', $end)->where('ends_at', '>', $start)
                ->whereHas('booking', fn ($q) => $q->where('status', '!=', 'pending')->orWhereHas('slotBooking', fn ($s) => $s->where('hold_expires_at', '>', now())))->exists();
            $slots[] = ['starts_at' => $start->toIso8601String(), 'ends_at' => $end->toIso8601String(), 'price_riyal' => $price, 'available' => ! $busy];
        }

        return $slots;
    }

    private function require(bool $condition, string $message): void
    {
        if (! $condition) {
            throw ValidationException::withMessages(['starts_at' => $message]);
        }
    }
}
