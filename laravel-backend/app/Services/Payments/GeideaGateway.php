<?php

namespace App\Services\Payments;

use App\Contracts\PaymentGateway;
use App\Models\Payment;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class GeideaGateway implements PaymentGateway
{
    public function __construct(private string $key, private string $password) {}

    private function client(): PendingRequest
    {
        return Http::baseUrl('https://api.ksamerchant.geidea.net')->withBasicAuth($this->key, $this->password)->acceptJson()->connectTimeout(5)->timeout(10)->withoutRedirecting();
    }

    private function sign(Payment $payment, string $timestamp, string $orderFields = ''): string
    {
        $data = $this->key.$payment->amount_riyal.'.00'.$payment->currency.$orderFields.$payment->idempotency_key.$timestamp;

        return base64_encode(hash_hmac('sha256', $data, $this->password, true));
    }

    public function checkout(Payment $payment, string $language): string
    {
        $time = gmdate('n/d/Y g:i:s A');
        $response = $this->client()->post('/payment-intent/api/v2/direct/session', [
            'amount' => $payment->amount_riyal.'.00',
            'currency' => $payment->currency,
            'timestamp' => $time,
            'merchantReferenceId' => $payment->idempotency_key,
            'signature' => $this->sign($payment, $time),
            'paymentOperation' => 'Pay',
            'language' => $language,
            'callbackUrl' => rtrim(config('payments.url') ?: config('app.url'), '/').route('payments.callback', $payment->idempotency_key, false),
            'returnUrl' => rtrim(config('payments.url') ?: config('app.url'), '/').route('payments.return', $payment->idempotency_key, false),
        ]);
        $id = $response->json('session.id');
        abort_unless($response->successful() && is_string($id) && Str::isUuid($id), 502);

        return 'https://www.ksamerchant.geidea.net/hpp/checkout/?'.$id;
    }

    private function matches(Payment $payment, array $order): bool
    {
        return ($order['merchantReferenceId'] ?? null) === $payment->idempotency_key
            && ($order['currency'] ?? null) === $payment->currency
            && is_numeric($order['amount'] ?? null)
            && preg_match('/^'.$payment->amount_riyal.'(?:\.0{1,2})?$/D', (string) $order['amount'])
            && is_string($order['orderId'] ?? null) && Str::isUuid($order['orderId'])
            && (! $payment->provider_reference || $payment->provider_reference === $order['orderId']);
    }

    public function verifyCallback(Payment $payment, array $payload): void
    {
        $order = $payload['order'] ?? null;
        $timestamp = $payload['timeStamp'] ?? $payload['timestamp'] ?? null;
        abort_unless(is_array($order) && $this->matches($payment, $order) && is_string($order['status'] ?? null) && is_string($timestamp) && is_string($payload['signature'] ?? null), 400);
        abort_unless(hash_equals($this->sign($payment, $timestamp, $order['orderId'].$order['status']), $payload['signature']), 403);
    }

    public function lookup(Payment $payment): ?array
    {
        $response = $this->client()->get('/pgw/api/v1/direct/order', ['MerchantReferenceId' => $payment->idempotency_key]);
        if (in_array($response->status(), [408, 429, 500, 502, 503, 504], true)) {
            throw new ConnectionException('Temporary order lookup failure.');
        }
        if ($response->status() === 404) {
            return null;
        }
        abort_unless($response->successful(), 502);
        $orders = $response->json('orders');
        if ($orders === []) {
            return null;
        }
        abort_unless(is_array($orders) && count($orders) === 1 && is_array($orders[0] ?? null) && $this->matches($payment, $orders[0]), 502);
        $order = $orders[0];
        $status = strtolower($order['status'] ?? '');
        $detail = strtolower($order['detailedStatus'] ?? '');
        $result = match (true) {
            $status === 'success' && $detail === 'paid' => 'paid',
            in_array($status, ['failed', 'cancelled', 'canceled'], true) => 'failed',
            default => 'pending',
        };

        return ['status' => $result, 'order_id' => $order['orderId']];
    }
}
