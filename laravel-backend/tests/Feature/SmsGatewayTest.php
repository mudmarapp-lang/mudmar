<?php

namespace Tests\Feature;

use App\Contracts\SmsGateway;
use App\Services\SmsOtpSender;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Tests\TestCase;

class SmsGatewayTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        config([
            'sms.default' => '4jawaly',
            'sms.gateways.4jawaly.username' => 'test-key',
            'sms.gateways.4jawaly.password' => 'test-secret',
            'sms.gateways.4jawaly.sender' => 'MUDMAR',
        ]);
    }

    public function test_four_jawaly_sends_the_otp_with_international_recipient_and_authentication(): void
    {
        Http::fake(['api-sms.4jawaly.com/*' => Http::response(['code' => 200])]);
        app(SmsOtpSender::class)->send('0512345678', '123456');
        Http::assertSent(fn (Request $request): bool => $request->url() === 'https://api-sms.4jawaly.com/api/v1/account/area/sms/send'
            && $request->hasHeader('Authorization', 'Basic '.base64_encode('test-key:test-secret'))
            && $request['messages'][0]['numbers'] === ['966512345678']
            && $request['messages'][0]['sender'] === 'MUDMAR'
            && str_contains($request['messages'][0]['text'], '123456')
        );
    }

    public function test_provider_rejections_and_timeouts_return_a_service_error(): void
    {
        foreach ([Http::response(['code' => 400]), Http::response([], 500), Http::failedConnection()] as $response) {
            Http::fake(['api-sms.4jawaly.com/*' => $response]);
            try {
                app(SmsOtpSender::class)->send('0512345678', '123456');
                $this->fail('Delivery failures must not be accepted.');
            } catch (HttpException $error) {
                $this->assertSame(503, $error->getStatusCode());
            }
        }
    }

    public function test_missing_credentials_and_unknown_gateway_do_not_send(): void
    {
        Http::fake();
        foreach (['4jawaly', 'unknown'] as $gateway) {
            config(['sms.default' => $gateway, 'sms.gateways.4jawaly.password' => null]);
            try {
                app(SmsOtpSender::class)->send('0512345678', '123456');
                $this->fail('Unconfigured gateways must be rejected.');
            } catch (HttpException $error) {
                $this->assertSame(503, $error->getStatusCode());
            }
        }
        Http::assertNothingSent();
    }

    public function test_another_registered_gateway_can_be_selected_without_changing_the_sender(): void
    {
        config(['sms.default' => 'alternative', 'sms.gateways.alternative.driver' => AlternativeTestSmsGateway::class]);
        $gateway = new AlternativeTestSmsGateway;
        $this->app->instance(AlternativeTestSmsGateway::class, $gateway);
        app(SmsOtpSender::class)->send('0512345678', '123456');
        $this->assertSame('0512345678', $gateway->phone);
        $this->assertStringContainsString('123456', $gateway->message);
    }
}

class AlternativeTestSmsGateway implements SmsGateway
{
    public string $phone = '';

    public string $message = '';

    public function send(string $phone, string $message): void
    {
        $this->phone = $phone;
        $this->message = $message;
    }
}
