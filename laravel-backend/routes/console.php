<?php

use App\Jobs\ExpireReservationHolds;
use App\Jobs\SyncWalletPass;
use App\Models\Payment;
use App\Models\User;
use App\Models\WalletPass;
use App\Services\BookingService;
use App\Services\PaymentService;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Cache;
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
    $pending = Payment::whereNotNull('gateway_mode')->where('status', 'pending')->where('created_at', '<=', now()->subSeconds(30))->lazyById(100);
    foreach ($pending as $payment) {
        try {
            $service->check($payment);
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

Artisan::command('mudmar:sync-wallets', function () {
    WalletPass::query()->select('id')->chunkById(100, function ($passes) {
        foreach ($passes as $pass) {
            SyncWalletPass::dispatch($pass->id);
        }
    });
    $this->info('Wallet reconciliation queued.');
});
Schedule::command('mudmar:sync-wallets')->everyFiveMinutes()->withoutOverlapping()->onOneServer();
