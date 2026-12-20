<?php

namespace App\Contracts;

use App\Models\Payment;

interface PaymentGateway
{
    public function checkout(Payment $payment, string $language): string;

    public function verifyCallback(Payment $payment, array $payload): void;

    /** @return array{status:string,order_id:string}|null */
    public function lookup(Payment $payment): ?array;
}
