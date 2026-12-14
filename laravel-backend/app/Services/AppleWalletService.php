<?php

namespace App\Services;

use App\Jobs\PushAppleWalletPass;
use App\Models\WalletPass;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use RuntimeException;
use ZipArchive;

class AppleWalletService
{
    public function available(): bool
    {
        if (! config('wallet.apple.enabled') || ! config('wallet.apple.pass_type_id') || ! config('wallet.apple.team_id')) {
            return false;
        }
        foreach (['certificate', 'private_key', 'wwdr_certificate'] as $key) {
            if (! is_file((string) config('wallet.apple.'.$key))) {
                return false;
            }
        }

        return true;
    }

    public function payload(WalletPass $pass): array
    {
        $data = $pass->snapshot;
        $payload = [
            'formatVersion' => 1, 'passTypeIdentifier' => config('wallet.apple.pass_type_id'),
            'teamIdentifier' => config('wallet.apple.team_id'), 'serialNumber' => $pass->serial,
            'organizationName' => 'مضمار', 'description' => $data['type'] === 'slot' ? 'حجز موعد مضمار' : 'اشتراك مضمار',
            'logoText' => 'مضمار', 'foregroundColor' => 'rgb(255,255,255)', 'backgroundColor' => 'rgb(22,93,75)', 'labelColor' => 'rgb(214,242,121)',
            'webServiceURL' => url('/api/wallet/apple'), 'authenticationToken' => $pass->apple_auth_token,
            'voided' => ! $data['valid'],
            'generic' => [
                'headerFields' => [['key' => 'status', 'label' => 'الحالة', 'value' => $data['status'], 'changeMessage' => 'حالة الحجز: %@']],
                'primaryFields' => [['key' => 'place', 'label' => 'المكان', 'value' => $data['place']]],
                'secondaryFields' => [['key' => 'detail', 'label' => $data['type'] === 'slot' ? 'المرفق' : 'الباقة', 'value' => $data['detail']]],
                'auxiliaryFields' => [['key' => 'address_front', 'label' => 'الموقع', 'value' => $data['address']], ['key' => 'window', 'label' => $data['type'] === 'slot' ? 'موعد الحجز' : 'انتهاء الاشتراك', 'value' => $data['window'], 'changeMessage' => 'تم تحديث الموعد: %@']],
                'backFields' => [
                    ['key' => 'timezone', 'label' => 'التوقيت', 'value' => 'جميع الأوقات بتوقيت السعودية'],
                    ['key' => 'address', 'label' => 'الموقع', 'value' => $data['address']],
                    ['key' => 'reference', 'label' => 'رقم الحجز', 'value' => $data['reference']],
                    ['key' => 'directions', 'label' => 'الاتجاهات إلى المكان', 'value' => $data['directions']],
                ],
            ],
        ];
        if ($data['remaining_sessions'] !== null) {
            $payload['generic']['backFields'][] = ['key' => 'sessions', 'label' => 'الجلسات المتبقية', 'value' => (string) $data['remaining_sessions']];
        }
        if ($data['code']) {
            $payload['barcodes'] = [['format' => 'PKBarcodeFormatQR', 'message' => $data['code'], 'messageEncoding' => 'iso-8859-1', 'altText' => $data['code']]];
        }
        if ($data['until']) {
            $payload['expirationDate'] = $data['until'];
        }
        if ($data['type'] === 'slot' && $data['from']) {
            $payload['relevantDate'] = $data['from'];
        }
        if ($data['latitude'] !== null && $data['longitude'] !== null) {
            $payload['locations'] = [['latitude' => (float) $data['latitude'], 'longitude' => (float) $data['longitude'], 'relevantText' => $data['place']]];
        }

        return $payload;
    }

    public function download(WalletPass $pass): string
    {
        abort_unless($this->available(), 503, 'Apple Wallet is not configured.');
        $directory = storage_path('app/private/wallet/'.Str::uuid());
        File::ensureDirectoryExists($directory, 0700);
        try {
            $files = ['pass.json' => json_encode($this->payload($pass), JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE)];
            foreach ([1, 2, 3] as $scale) {
                $image = imagecreatetruecolor(29 * $scale, 29 * $scale);
                imagefill($image, 0, 0, imagecolorallocate($image, 22, 93, 75));
                imagestring($image, 5, 10 * $scale, 6 * $scale, 'M', imagecolorallocate($image, 255, 255, 255));
                ob_start();
                imagepng($image);
                $files['icon'.($scale === 1 ? '' : '@'.$scale.'x').'.png'] = ob_get_clean();
            }
            $manifest = [];
            foreach ($files as $name => $bytes) {
                $manifest[$name] = sha1($bytes);
            }
            file_put_contents($directory.'/manifest.json', json_encode($manifest, JSON_THROW_ON_ERROR));
            $signed = openssl_cms_sign($directory.'/manifest.json', $directory.'/signature', file_get_contents(config('wallet.apple.certificate')),
                [file_get_contents(config('wallet.apple.private_key')), config('wallet.apple.key_password')], [],
                OPENSSL_CMS_BINARY | OPENSSL_CMS_DETACHED, OPENSSL_ENCODING_DER, config('wallet.apple.wwdr_certificate'));
            if (! $signed) {
                throw new RuntimeException('Apple Wallet signing failed.');
            }
            $zip = new ZipArchive;
            if ($zip->open($directory.'/pass.pkpass', ZipArchive::CREATE) !== true) {
                throw new RuntimeException('Wallet archive creation failed.');
            }
            foreach ($files as $name => $bytes) {
                $zip->addFromString($name, $bytes);
            }
            $zip->addFile($directory.'/manifest.json', 'manifest.json');
            $zip->addFile($directory.'/signature', 'signature');
            $zip->close();

            return file_get_contents($directory.'/pass.pkpass');
        } finally {
            File::deleteDirectory($directory);
        }
    }

    public function notify(WalletPass $pass): void
    {
        abort_unless($this->available(), 503, 'Apple Wallet is not configured.');
        DB::table('wallet_registrations')->where('wallet_pass_id', $pass->id)->orderBy('id')->chunkById(100, function ($rows) {
            foreach ($rows as $row) {
                PushAppleWalletPass::dispatch($row->id);
            }
        });
        $pass->update(['apple_synced_hash' => $pass->snapshot_hash, 'last_synced_at' => now()]);
    }

    public function push(int $registrationId): void
    {
        $row = DB::table('wallet_registrations')->find($registrationId);
        if (! $row || ! $this->available()) {
            return;
        }
        $token = Crypt::decryptString($row->push_token);
        $response = Http::withOptions(['cert' => config('wallet.apple.certificate'), 'ssl_key' => [config('wallet.apple.private_key'), config('wallet.apple.key_password')], 'version' => '2.0'])
            ->withHeaders(['apns-topic' => config('wallet.apple.pass_type_id'), 'apns-priority' => '5'])
            ->withBody('{}', 'application/json')->timeout(15)->post('https://api.push.apple.com/3/device/'.$token);
        if ($response->status() === 410 || ($response->status() === 400 && in_array($response->json('reason'), ['BadDeviceToken', 'DeviceTokenNotForTopic'], true))) {
            DB::table('wallet_registrations')->where('id', $row->id)->delete();
        } else {
            $response->throw();
        }
    }
}
