<?php

namespace App\Services;

use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;

class CourtSearch
{
    /** Match the booking quote rules and active holds before counting or paging venues. */
    public function apply(Builder $places, array $filters): void
    {
        $day = CarbonImmutable::parse($filters['slot_date'], 'Asia/Riyadh');
        $duration = $filters['duration_minutes'] ?? 60;
        $priceFirst = ($filters['sort'] ?? null) === 'price';
        $order = $priceFirst ? 'price_riyal, starts_at, resource_id' : 'starts_at, price_riyal, resource_id';

        $windows = DB::table('resources as r')
            ->join('resource_booking_options as o', 'o.resource_id', '=', 'r.id')
            ->leftJoin('resource_availability_exceptions as e', fn ($join) => $join->on('e.resource_id', '=', 'r.id')->where('e.date', $day->toDateString()))
            ->leftJoin('resource_availability_rules as a', fn ($join) => $join->on('a.resource_id', '=', 'r.id')->where('a.weekday', $day->dayOfWeek)->whereNull('e.id'))
            ->whereColumn('r.place_id', 'places.id')->whereNull('r.deleted_at')->where('r.is_active', true)
            ->where('o.is_active', true)->where('o.duration_minutes', $duration)
            ->whereRaw('NOT COALESCE(e.is_closed, false)')
            ->selectRaw('r.id as resource_id, r.name as resource_name, r.place_id, o.duration_minutes,
                make_interval(mins => greatest(1,r.slot_interval_minutes)) as step,
                ?::date + coalesce(e.starts_at,a.starts_at) as first_start,
                ?::date + coalesce(e.ends_at,a.ends_at) - make_interval(mins => o.duration_minutes) as last_start', [$day->toDateString(), $day->toDateString()]);

        $times = DB::query()->fromSub($windows, 'w')
            ->crossJoin(DB::raw('lateral generate_series(w.first_start, w.last_start, w.step) as t(local_start)'))
            ->selectRaw("w.*, local_start, local_start + make_interval(mins => duration_minutes) as local_end,
                local_start at time zone 'Asia/Riyadh' as starts_at");
        if (isset($filters['slot_time'])) {
            $times->whereRaw('local_start::time = ?::time', [$filters['slot_time']]);
        }

        $slots = DB::query()->fromSub($times, 's')
            ->join('resource_price_rules as p', fn ($join) => $join->on('p.resource_id', '=', 's.resource_id')
                ->on('p.duration_minutes', '=', 's.duration_minutes')->where('p.weekday', $day->dayOfWeek))
            ->whereRaw('p.starts_at <= local_start::time and p.ends_at >= local_end::time')
            ->whereRaw('s.starts_at > ?::timestamptz', [now()->toIso8601String()])
            ->whereExists(fn ($q) => $q->from('place_opening_hours as h')->whereColumn('h.place_id', 's.place_id')
                ->where('h.weekday', $day->dayOfWeek)->whereRaw('h.opens_at <= local_start::time and h.closes_at >= local_end::time'))
            ->whereNotExists(fn ($q) => $q->from('slot_bookings as b')->join('bookings as k', 'k.id', '=', 'b.booking_id')
                ->whereColumn('b.resource_id', 's.resource_id')->where('b.blocks_availability', true)
                ->whereRaw("b.starts_at < (s.local_end at time zone 'Asia/Riyadh') and b.ends_at > s.starts_at")
                ->where(fn ($q) => $q->where('k.status', '!=', 'pending')->orWhere('b.hold_expires_at', '>', now())))
            ->when(isset($filters['slot_budget']), fn ($q) => $q->where('p.price_riyal', '<=', $filters['slot_budget']))
            ->selectRaw("distinct on (s.starts_at) s.resource_id, s.resource_name, s.starts_at,
                s.local_end at time zone 'Asia/Riyadh' as ends_at, p.price_riyal")
            ->orderByRaw('s.starts_at, p.price_riyal, s.resource_id');
        $preview = DB::query()->fromSub($slots, 'quotes')->orderByRaw($order)->limit(3);
        $summary = DB::query()->fromSub($preview, 'matches')
            ->selectRaw("json_agg(matches order by $order) as slot_preview, min(price_riyal) as slot_price, min(starts_at) as first_slot")
            ->havingRaw('count(*) > 0');
        $places->joinLateral($summary, 'live')->addSelect(['live.slot_preview', 'live.slot_price', 'live.first_slot'])
            ->withCasts(['slot_preview' => 'array']);
    }
}
