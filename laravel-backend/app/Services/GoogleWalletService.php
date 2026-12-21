<?php

namespace App\Services;

use App\Models\WalletPass;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;

class GoogleWalletService
{
    public function available(): bool
    {
        return (bool) config('wallet.google.enabled') && filled(config('wallet.google.issuer_id'))
            && is_file((string) config('wallet.google.service_account'))
            && str_starts_with((string) config('wallet.google.logo_url'), 'https://');
    }

    public function object(WalletPass $pass): array
    {
        $data = $pass->snapshot;
        $object = [
            'id' => $this->objectId($pass), 'classId' => $this->classId($data['type']),
            'state' => $data['valid'] ? 'ACTIVE' : ($data['state'] === 'expired' ? 'EXPIRED' : 'INACTIVE'),
            'cardTitle' => $this->localized($data['type'] === 'slot' ? 'مضمار · حجز موعد' : 'مضمار · اشتراك'),
            'header' => $this->localized($data['place']),
            'subheader' => $this->localized($data['detail']), 'hexBackgroundColor' => '#165D4B',
            'logo' => ['sourceUri' => ['uri' => config('wallet.google.logo_url')], 'contentDescription' => $this->localized('مضمار')],
            'textModulesData' => [
                ['id' => 'status', 'header' => 'الحالة', 'body' => $data['status']],
                ['id' => 'validity', 'header' => $data['type'] === 'slot' ? 'موعد الحجز' : 'انتهاء الاشتراك', 'body' => $data['window']],
                ['id' => 'timezone', 'header' => 'التوقيت', 'body' => 'جميع الأوقات بتوقيت السعودية'],
                ['id' => 'address', 'header' => 'الموقع', 'body' => $data['address']],
                ['id' => 'reference', 'header' => 'رقم الحجز', 'body' => $data['reference']],
            ],
            'linksModuleData' => ['uris' => [['id' => 'directions', 'uri' => $data['directions'], 'description' => 'الاتجاهات إلى المكان']]],
        ];
        if ($data['remaining_sessions'] !== null) {
            $object['textModulesData'][] = ['id' => 'sessions', 'header' => 'الجلسات المتبقية', 'body' => (string) $data['remaining_sessions']];
        }
        if ($data['from'] && $data['until']) {
            $object['validTimeInterval'] = ['start' => ['date' => $data['from']], 'end' => ['date' => $data['until']]];
        }
        $object['barcode'] = $data['code'] ? ['type' => 'QR_CODE', 'value' => $data['code'], 'alternateText' => $data['code']] : ['type' => 'QR_CODE', 'value' => 'VOID:'.$pass->serial, 'alternateText' => $data['status']];

        return $object;
    }

    public function sync(WalletPass $pass): void
    {
        abort_unless($this->available(), 503, 'Google Wallet is not configured.');
        $client = Http::withToken($this->accessToken())->acceptJson()->timeout(10)->connectTimeout(5);
        $class = $client->post('https://walletobjects.googleapis.com/walletobjects/v1/genericClass', ['id' => $this->classId($pass->snapshot['type'])]);
        if ($class->status() !== 409) {
            $class->throw();
        }
        $object = $this->object($pass);
        $response = $client->patch('https://walletobjects.googleapis.com/walletobjects/v1/genericObject/'.$this->objectId($pass), $object);
        if ($response->status() === 404) {
            $response = $client->post('https://walletobjects.googleapis.com/walletobjects/v1/genericObject', $object);
            if ($response->status() === 409) {
                $response = $client->patch('https://walletobjects.googleapis.com/walletobjects/v1/genericObject/'.$this->objectId($pass), $object);
            }
        }
        $response->throw();
        $pass->update(['google_synced_hash' => $pass->snapshot_hash, 'last_synced_at' => now()]);
    }

    public function saveUrl(WalletPass $pass): string
    {
        $account = $this->account();
        $jwt = $this->jwt(['iss' => $account['client_email'], 'aud' => 'google', 'typ' => 'savetowallet', 'iat' => time(), 'exp' => time() + 600,
            'payload' => ['genericObjects' => [['id' => $this->objectId($pass), 'classId' => $this->classId($pass->snapshot['type'])]]]], $account['private_key']);

        return 'https://pay.google.com/gp/v/save/'.$jwt;
    }

    private function classId(string $type): string
    {
        return config('wallet.google.issuer_id').'.mudmar_'.$type.'_ar_v1';
    }

    private function objectId(WalletPass $pass): string
    {
        return config('wallet.google.issuer_id').'.'.$pass->serial;
    }

    private function localized(string $value): array
    {
        return ['defaultValue' => ['language' => 'ar', 'value' => $value]];
    }

    private function account(): array
    {
        return json_decode(file_get_contents(config('wallet.google.service_account')), true, 512, JSON_THROW_ON_ERROR);
    }

    private function accessToken(): string
    {
        $account = $this->account();

        return Cache::remember('wallet:google:oauth:'.hash('sha256', $account['client_email']), 3000, function () use ($account) {
            $jwt = $this->jwt(['iss' => $account['client_email'], 'scope' => 'https://www.googleapis.com/auth/wallet_object.issuer', 'aud' => 'https://oauth2.googleapis.com/token', 'iat' => time(), 'exp' => time() + 3600], $account['private_key']);
            $response = Http::asForm()->timeout(10)->post('https://oauth2.googleapis.com/token', ['grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer', 'assertion' => $jwt])->throw();

            return $response->json('access_token');
        });
    }

    private function jwt(array $claims, string $key): string
    {
        $encode = fn (string $value): string => rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
        $data = $encode(json_encode(['alg' => 'RS256', 'typ' => 'JWT'], JSON_THROW_ON_ERROR)).'.'.$encode(json_encode($claims, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE));
        if (! openssl_sign($data, $signature, $key, OPENSSL_ALGO_SHA256)) {
            throw new RuntimeException('Wallet signing failed.');
        }

        return $data.'.'.$encode($signature);
    }
}
