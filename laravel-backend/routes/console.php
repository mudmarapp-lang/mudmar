<?php

use App\Jobs\CheckAssistantAlert;
use App\Jobs\ExpireReservationHolds;
use App\Jobs\SendReminder;
use App\Jobs\SyncWalletPass;
use App\Models\Payment;
use App\Models\User;
use App\Models\WalletPass;
use App\Services\AppleWalletService;
use App\Services\BookingService;
use App\Services\FirebasePush;
use App\Services\GoogleWalletService;
use App\Services\NotificationDelivery;
use App\Services\PaymentService;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

Artisan::command('mudmar:create-admin {email} {--name=Administrator}', function () {
    $email = $this->argument('email');
    $password = $this->secret('Password (at least 12 characters)');
    Validator::make(['email' => $email, 'password' => $password], ['email' => 'required|email|unique:users,email', 'password' => 'required|string|min:12'])->validate();
    $user = User::create(['name' => $this->option('name'), 'email' => $email, 'password' => $password]);
    $user->forceFill(['is_admin' => true, 'is_active' => true, 'email_verified_at' => now()])->save();
    $this->info('Administrator created. Sign in at /admin.');
})->purpose('Create an administrator without hard-coded or seeded credentials');

Artisan::command('mudmar:expire-holds', function (BookingService $service) {
    $this->info('Expired '.$service->expireHolds().' reservations.');
});

Artisan::command('mudmar:reconcile-payments', function (PaymentService $service) {
    $pending = Payment::whereNotNull('gateway_mode')->where('created_at', '<=', now()->subSeconds(30))
        ->where(function ($query) {
            $query->where('status', 'pending')
                ->orWhereHas('webhookEvents', fn ($events) => $events->whereNull('processed_at')
                    ->where('created_at', '>=', now()->subDay())->where('created_at', '<=', now()->subMinute()))
                ->orWhere(fn ($q) => $q->where('status', 'failed')->whereNull('provider_reference')
                    ->where('checkout_expires_at', '>=', now()->subMinutes(3)));
        })->lazyById(100);
    foreach ($pending as $payment) {
        try {
            $service->check($payment, recheck: true);
        } catch (Throwable $error) {
            report($error);
        }
    }
});
Schedule::command('mudmar:reconcile-payments')->everyMinute()->withoutOverlapping()->onOneServer();

Schedule::command('mudmar:expire-holds')->everyMinute()->withoutOverlapping()->onOneServer();

Artisan::command('mudmar:check-redis', function () {
    $key = 'mudmar:probe:'.Str::uuid();
    $cache = Cache::store('redis');
    $cache->put($key, ['price_riyal' => 120], 30);
    if ($cache->pull($key) !== ['price_riyal' => 120]) {
        throw new RuntimeException('Redis cache round trip failed.');
    }
    $queueName = 'probe-'.Str::uuid();
    $queue = Queue::connection('redis');
    $queue->push(new ExpireReservationHolds, '', $queueName);
    $job = $queue->pop($queueName);
    if (! $job) {
        throw new RuntimeException('Redis queue round trip failed.');
    }
    $job->delete();
    $this->info('Redis cache and queue round trips passed; probe job was removed without execution.');
});

Artisan::command('mudmar:sync-wallets {--recover}', function (AppleWalletService $apple, GoogleWalletService $google) {
    $recover = $this->option('recover');
    $passes = WalletPass::query()
        ->where(fn ($q) => $q->where('apple_issued', true)->orWhere('google_issued', true))
        ->where(function ($q) use ($recover, $apple, $google): void {
            $q->where('next_refresh_at', '<=', now());
            if ($recover) {
                $q->orWhereNotNull('next_refresh_at')
                    ->orWhereHas('booking', fn ($b) => $b->where('status', 'confirmed'));
            }
            if ($apple->available()) {
                $q->orWhereRaw('(apple_issued AND apple_synced_hash IS DISTINCT FROM snapshot_hash)');
            }
            if ($google->available()) {
                $q->orWhereRaw('(google_issued AND google_synced_hash IS DISTINCT FROM snapshot_hash)');
            }
        });
    foreach ($passes->select('id')->lazyById(100) as $pass) {
        SyncWalletPass::dispatch($pass->id);
    }
    $this->info('Wallet reconciliation queued.');
});
Schedule::command('mudmar:sync-wallets')->everyFiveMinutes()->withoutOverlapping()->onOneServer();
Schedule::command('mudmar:sync-wallets --recover')->dailyAt('03:00')->timezone('Asia/Riyadh')->withoutOverlapping()->onOneServer();

Artisan::command('mudmar:push-check', function (FirebasePush $push) {
    if (! $push->validateConnection()) {
        $this->error('FCM validation failed.');

        return 1;
    }
    $this->info('FCM validated without delivery.');
});

Artisan::command('mudmar:push {user} {title} {body} {--title-en=} {--body-en=}', function (FirebasePush $push, NotificationDelivery $delivery) {
    $data = Validator::make([...$this->arguments(), 'title_en' => $this->option('title-en'), 'body_en' => $this->option('body-en')], [
        'user' => 'required|integer|min:1',
        'title' => ['required', 'string', 'max:120', 'regex:/^[^\r\n]+$/D'],
        'body' => 'required|string|max:500',
        'title_en' => ['nullable', 'required_with:body_en', 'string', 'max:120', 'regex:/^[^\r\n]+$/D'],
        'body_en' => 'nullable|required_with:title_en|string|max:500',
    ])->validate();
    $user = User::findOrFail($data['user']);
    $language = $user->notification_locale ?? 'ar';
    $title = $language === 'en' ? ($data['title_en'] ?? $data['title']) : $data['title'];
    $body = $language === 'en' ? ($data['body_en'] ?? $data['body']) : $data['body'];
    $delivery->email($user, $title, $body, $language);
    $sent = $push->send($user, $title, $body);
    $this->info("FCM accepted {$sent} device messages.");
})->purpose('Send push and email to one customer, with optional English copy');

Schedule::call(function (): void {
    $alerts = DB::table('assistant_alerts');
    (clone $alerts)->where('expires_at', '<=', now())->delete();
    $alerts->whereNotNull('booking_id')->where('due_at', '<=', now())->select('id')->chunkById(100, function ($rows): void {
        foreach ($rows as $row) {
            CheckAssistantAlert::dispatch($row->id);
        }
    });
})->name('mudmar:assistant-alerts')->everyMinute()->withoutOverlapping()->onOneServer();

Schedule::call(fn () => SendReminder::due())->name('mudmar:reminders')->everyMinute()->withoutOverlapping()->onOneServer();
