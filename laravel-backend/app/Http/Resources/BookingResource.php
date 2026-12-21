<?php

namespace App\Http\Resources;

use App\Services\BookingLifecycle;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $data = parent::toArray($request);
        unset($data['payments']);
        $state = app(BookingLifecycle::class)->snapshot($this->resource);

        return array_merge($data, $state, ['status' => $state['booking_status']]);
    }
}
