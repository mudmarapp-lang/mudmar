<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Carbon\CarbonImmutable;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;

class AssistantWorkspaceController extends Controller
{
    private function owned(Request $request, string $table): Builder
    {
        return DB::table($table)->where('user_id', $request->user()->id);
    }

    private function page(Request $request, Builder $query): LengthAwarePaginator
    {
        $data = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|between:1,20']);

        return $query->orderByDesc('id')->paginate($data['per_page'] ?? 10)->withQueryString();
    }

    public function chats(Request $request): LengthAwarePaginator
    {
        return $this->page($request, $this->owned($request, 'assistant_chats')->orderByDesc('updated_at'))
            ->through(fn ($row) => ['thread' => $row->thread, 'title' => mb_substr(Crypt::decrypt($row->snapshot)['history'][0]['content'], 0, 90), 'updated_at' => $row->updated_at]);
    }

    public function chat(Request $request, string $thread): array
    {
        $snapshot = $this->owned($request, 'assistant_chats')->where('thread', $thread)->value('snapshot');
        abort_unless($snapshot, 404);

        return Crypt::decrypt($snapshot);
    }

    public function save(Request $request, string $thread): array
    {
        $data = $request->validate([
            'history' => 'required|array|list|min:1|max:100',
            'history.*' => 'required|array:role,content',
            'history.*.role' => 'required|in:user,assistant',
            'history.*.content' => 'required|string|max:2000',
            'preferences' => 'present|array:search,category,location,booking_type,date,time,sort,use_location,section,amenities,radius_km,slot_budget,duration_minutes,duration_days,max_price',
            'preferences.search' => 'nullable|string|max:100',
            'preferences.location' => 'nullable|string|max:100',
            'preferences.category' => 'nullable|string|max:100',
            'preferences.booking_type' => 'nullable|in:slots,packages',
            'preferences.sort' => 'sometimes|in:rating,price,distance,best,earliest',
            'preferences.use_location' => 'sometimes|boolean',
            'preferences.section' => 'nullable|in:both,men,women',
            'preferences.amenities' => 'sometimes|array|list|max:12',
            'preferences.amenities.*' => 'required|string|max:80',
            'preferences.radius_km' => 'sometimes|numeric|between:0.1,15',
            'preferences.slot_budget' => 'nullable|integer|between:0,1000000',
            'preferences.duration_minutes' => 'nullable|integer|between:1,1440',
            'preferences.max_price' => 'nullable|integer|between:0,1000000',
            'preferences.duration_days' => 'nullable|integer|in:1,7,30,90,365',
            'preferences.date' => 'nullable|date_format:Y-m-d',
            'preferences.time' => 'nullable|date_format:H:i',
            'pending_question' => 'nullable|array:field,text',
            'pending_question.field' => 'required_with:pending_question|string|max:50',
            'pending_question.text' => 'required_with:pending_question|string|max:2000',
        ]);

        DB::table('assistant_chats')->upsert([['user_id' => $request->user()->id, 'thread' => $thread, 'snapshot' => Crypt::encrypt($data), 'created_at' => now(), 'updated_at' => now()]], ['user_id', 'thread'], ['snapshot', 'updated_at']);

        return ['thread' => $thread];
    }

    public function forget(Request $request, string $thread): array
    {
        $this->owned($request, 'assistant_chats')->where('thread', $thread)->delete();

        return ['deleted' => true];
    }

    public function memory(Request $request): array
    {
        $value = $this->owned($request, 'assistant_memory')->value('preferences');

        return ['preferences' => $value ? Crypt::decryptString($value) : null];
    }

    public function remember(Request $request): array
    {
        $value = $request->validate(['preferences' => 'present|nullable|string|max:500'])['preferences'];
        $query = $this->owned($request, 'assistant_memory');
        if (blank($value)) {
            $query->delete();
        } else {
            DB::table('assistant_memory')->upsert([['user_id' => $request->user()->id, 'preferences' => Crypt::encryptString($value)]], ['user_id'], ['preferences']);
        }

        return $this->memory($request);
    }

    public function alerts(Request $request): LengthAwarePaginator
    {
        return $this->page($request, $this->owned($request, 'assistant_alerts')->where('expires_at', '>', now()))
            ->through(fn ($row) => ['id' => $row->id, 'booking_id' => $row->booking_id, 'due_at' => CarbonImmutable::parse($row->due_at)->toIso8601String(), 'expires_at' => CarbonImmutable::parse($row->expires_at)->toIso8601String()]);
    }

    public function subscribe(Request $request): array
    {
        $data = $request->validate([
            'booking_id' => 'required_without:watch|prohibits:watch|integer',
            'minutes' => 'required_with:booking_id|integer|between:1,10080',
            'watch' => 'required_without:booking_id|string|max:24000',
        ]);
        $user = $request->user();
        abort_unless($user->app_notifications, 422, app()->isLocale('en') ? 'Enable app notifications in your profile first.' : 'فعّل إشعارات التطبيق من حسابك أولاً.');
        $filters = null;
        if (isset($data['booking_id'])) {
            $booking = $user->bookings()->where('status', 'confirmed')->whereHas('slotBooking')->findOrFail($data['booking_id']);
            $expires = $booking->slotBooking->starts_at->toImmutable();
            $due = $expires->subMinutes((int) $data['minutes']);
            abort_if($due->isPast(), 422, app()->isLocale('en') ? 'Choose a shorter reminder interval.' : 'اختر مدة تذكير أقصر.');
            $key = 'booking:'.$booking->id;
        } else {
            try {
                $watch = Crypt::decrypt($data['watch']);
            } catch (DecryptException) {
                abort(422);
            }
            abort_unless(($watch['user'] ?? null) === $user->id && ($watch['expires'] ?? 0) > now()->timestamp, 422);
            $filters = $watch['filters'];
            unset($filters['page'],$filters['per_page'],$filters['sort']);
            $expires = CarbonImmutable::parse($filters['slot_date'].' '.($filters['slot_time'] ?? '23:59'), 'Asia/Riyadh');
            abort_if($expires->isPast(), 422);
            $due = now();
            $key = hash('sha256', json_encode($filters));
        }
        $values = ['user_id' => $user->id, 'fingerprint' => $key, 'booking_id' => $data['booking_id'] ?? null, 'filters' => $filters ? Crypt::encrypt($filters) : null, 'locale' => app()->getLocale(), 'due_at' => $due, 'expires_at' => $expires];
        DB::transaction(function () use ($user, $values, $request) {
            DB::table('users')->where('id', $user->id)->lockForUpdate()->first();
            abort_if($this->owned($request, 'assistant_alerts')->where('expires_at', '>', now())->where('fingerprint', '!=', $values['fingerprint'])->count() >= 20, 422);
            DB::table('assistant_alerts')->upsert([$values], ['user_id', 'fingerprint'], ['locale', 'due_at', 'expires_at', 'filters']);
        });

        return ['scheduled' => true];
    }

    public function unsubscribe(Request $request, int $id): array
    {
        $this->owned($request, 'assistant_alerts')->where('id', $id)->delete();

        return ['deleted' => true];
    }
}
