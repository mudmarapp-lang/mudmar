# Mudmar setup guide

This guide covers the current `laravel-backend/` and `mudmar_app/`. The applications under `OldApp/` are archived and are not required for this setup.

## Prerequisites

- PHP 8.4.1+ and Composer 2 (the installed dependency platform check requires at least 8.4.1). Let Composer validate the locked packages and required PHP extensions. The backend Dockerfile lists its runtime extensions, including `pdo_pgsql`, `intl`, `mbstring`, `zip`, `bcmath`, and `gd`.
- PostgreSQL 16+ and permission to install the `btree_gist` extension in the application and test databases.
- Redis. The backend uses Predis, so the PHP Redis extension is optional.
- Flutter with Dart 3.12+ (`pubspec.yaml` requires `^3.12.0`).
- Android SDK/emulator and Java 17 for Android development, or macOS with Xcode and the Flutter iOS toolchain for iOS.
- Node.js and npm when building Laravel's Vite assets. Use a Node release supported by the Vite 8 dependency in `laravel-backend/package.json`; Node does not run the API.
- Docker with Compose if using the optional container setup.

Check the local toolchain:

```sh
php --version
composer --version
psql --version
redis-cli ping
flutter doctor
flutter devices
```

## Backend setup

Run these commands from the repository root:

```sh
cd laravel-backend
composer install
cp .env.example .env
php artisan key:generate
```

Copy the environment file only on first setup; preserve an existing `.env` and application key.

### PostgreSQL and Redis

The example environment expects PostgreSQL on `127.0.0.1:5433`, database `mudmar`, and user `mudmar_app`. If your server uses port 5432, change `DB_PORT` accordingly.

Using an administrative PostgreSQL connection, create a login and databases. The password command prompts rather than embedding a password in SQL:

```sql
CREATE ROLE mudmar_app LOGIN;
\password mudmar_app
CREATE DATABASE mudmar OWNER mudmar_app;
CREATE DATABASE mudmar_test OWNER mudmar_app;
\connect mudmar
CREATE EXTENSION IF NOT EXISTS btree_gist;
\connect mudmar_test
CREATE EXTENSION IF NOT EXISTS btree_gist;
```

Skip objects that already exist. The test database must be separate from development data.

Set the corresponding values in `laravel-backend/.env`:

```dotenv
APP_ENV=local
APP_DEBUG=true
APP_URL=http://localhost:8000
APP_LOCALE=ar
APP_FALLBACK_LOCALE=en

DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5433
DB_DATABASE=mudmar
DB_USERNAME=mudmar_app
DB_PASSWORD=your-local-database-password

REDIS_CLIENT=predis
REDIS_HOST=127.0.0.1
REDIS_PORT=6379
REDIS_PASSWORD=null
CACHE_STORE=redis
QUEUE_CONNECTION=redis
SESSION_DRIVER=database
MAIL_MAILER=log
```

Start PostgreSQL and Redis using your local service manager. Redis is needed for cache-backed verification challenges and queue processing. Application timezone is configured as `Asia/Riyadh` in the backend configuration.

### Migrate, seed, and create an administrator

From `laravel-backend/`:

```sh
php artisan migrate
php artisan db:seed
php artisan storage:link
php artisan filament:assets
php artisan mudmar:create-admin admin@example.com --name="Administrator"
```

The default seeder creates categories and amenities. It does not create a login-ready administrator. The admin command prompts for a password of at least 12 characters. Sign in at `/admin` with that account; customer registration does not grant admin access.

For an optional sample catalog with packages, resources, availability, and example bookings:

```sh
php artisan db:seed --class=DemoSeeder
```

Demo records are illustrative. The seeder copies gym photos only if its source files exist at `dummy-backend/public/figma/`; missing source photos are skipped. Add venue images through the admin panel as needed. Relative image URLs in the Flutter client resolve against the API origin's `/storage/` directory.

### Start backend processes

Use separate terminals, each in `laravel-backend/`:

```sh
# API, admin panel, and landing page
php artisan serve --host=127.0.0.1 --port=8000
```

```sh
# Queue worker
php artisan queue:work redis --tries=3 --timeout=60
```

```sh
# Development scheduler
php artisan schedule:work
```

The scheduler runs reservation expiration every minute. Pay-on-arrival slot requests hold the slot for up to 24 hours or until the slot starts, whichever comes first. Venue staff confirm pending requests from the owner app. Confirmation leaves payment unpaid.

Useful checks:

```sh
php artisan migrate:status
php artisan mudmar:check-redis
php artisan route:list --path=api --except-vendor
curl -f http://127.0.0.1:8000/up
curl -H 'Accept: application/json' http://127.0.0.1:8000/api/v1/categories
```

### Laravel web assets

For changes to the Laravel web assets, install and build from `laravel-backend/`:

```sh
npm install --ignore-scripts
npm run build
```

Use `npm run dev` for Vite development. Filament assets are published separately with `php artisan filament:assets`. The Flutter app has its own build process.

## Flutter setup

From the repository root:

```sh
cd mudmar_app
flutter pub get
flutter devices
```

Choose a device ID from `flutter devices`. The API URL is a compile-time setting in `lib/core/network/api_config.dart`; include the `/api/v1` suffix. Its default is `http://127.0.0.1:8000/api/v1`.

| Target | API URL / connection |
| --- | --- |
| iOS simulator | `http://127.0.0.1:8000/api/v1` |
| Android emulator | `http://10.0.2.2:8000/api/v1` |
| USB Android device | Run `adb reverse tcp:8000 tcp:8000`, then use `http://127.0.0.1:8000/api/v1` |
| Physical device over LAN | Host's reachable LAN address; serve Laravel on `0.0.0.0` and configure transport permissions or HTTPS |
| Hosted API | Pass the environment's HTTPS URL ending in `/api/v1` |

For an Android emulator:

```sh
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

For an Android device over USB:

```sh
adb reverse tcp:8000 tcp:8000
flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Restore the reverse mapping after reconnecting USB. Restart the app with the new `--dart-define` when changing API environments.

Android debug builds permit HTTP only for `localhost`, `127.0.0.1`, and `10.0.2.2`. A LAN IP requires an intentional debug networking change or HTTPS. Release builds use platform HTTPS defaults. iOS networking must also comply with its transport policy.

### Google Maps and location

Android reads `MAPS_API_KEY` from `mudmar_app/android/local.properties`, falling back to the build environment variable of the same name. Add it alongside the existing SDK settings:

```properties
MAPS_API_KEY=your-android-google-maps-key
```

Configure the Google project for Maps SDK for Android and the Places SDK used by the app. Restrict the key to the Android application/signing configuration and required APIs. Keep local key files out of version control and rebuild after changing the key.

The current native Maps/Places method channels are implemented on Android. The iOS app delegate and web entry point do not provide equivalent Google Maps setup; those targets require additional integration for the full map/search experience. When native map configuration is unavailable, the app shows an unavailable state. Allow device location permission to use GPS-based nearby results.

### Authentication and optional AI

The Flutter app uses Laravel Sanctum bearer tokens. Registration/login may return an email-verification challenge; complete it through `/verify-email`, with `/resend-verification` available for resend requests.

With `APP_ENV=local`, the verification code is `111111` and is not emailed. Outside local mode, configure a working mail transport; the default log mailer writes messages to the Laravel log instead of delivering them.

The assistant calls the authenticated backend endpoint `/api/v1/ai/assistant`. To enable it, set these server-side values in `laravel-backend/.env`:

```dotenv
OPENROUTER_API_KEY=your-server-key
OPENROUTER_MODEL=your-structured-output-capable-model
```

Keep the provider key on the backend. After changing backend environment settings, clear cached configuration with `php artisan config:clear` and restart long-running processes.

### Web and release builds

From `mudmar_app/`:

```sh
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
flutter build web --dart-define=API_BASE_URL=https://your-api-host/api/v1
flutter build apk --dart-define=API_BASE_URL=https://your-api-host/api/v1
flutter build ios --dart-define=API_BASE_URL=https://your-api-host/api/v1
```

For browser development, configure backend CORS for the Flutter web origin and avoid HTTPS-to-HTTP mixed content. Native location/maps features need target-specific verification. The Android release configuration currently uses debug signing; configure production signing and platform release settings before distribution.

## API conventions

Routes live in [laravel-backend/routes/api.php](laravel-backend/routes/api.php), under `/api/v1`.

| Area | Examples |
| --- | --- |
| Authentication | `POST /register`, `/login`, `/verify-email`, `/resend-verification`; authenticated `POST /logout` |
| Catalog | `GET /categories`, `/amenities`, `/places`, `/places/{id}` |
| Place collections | `GET /places/{id}/packages`, `/images`, `/resources`, `/reviews`, `/branches` |
| Availability | `GET /resources/{id}/availability?date=YYYY-MM-DD&duration_minutes=60` |
| Bookings | Authenticated `GET/POST /bookings`; detail, confirm, cancel, and access routes |
| Customer | Authenticated profile, preferences, password, and per-place favorite routes |
| Reviews | Public place reviews; authenticated eligible bookings, review submission, and reporting |
| Assistant | Authenticated `POST /ai/assistant` |

Send `Accept: application/json`, `Accept-Language: ar` or `en`, and `Authorization: Bearer <token>` for authenticated requests.

Collection requests use `page` and bounded `per_page`, returning pagination metadata. For example, `/places?page=1&per_page=10` defaults to ten items and allows at most 50 per page; categories and amenities allow at most 100. Follow pagination while retaining active filters. Filtering and deterministic sorting happen on the server before pagination. Catalog screens request later pages on scroll, and ratings use stored totals.

All prices ending in `_riyal` are integer SAR amounts. Dates, opening hours, and availability use `Asia/Riyadh`; domain timestamps include the timezone offset. Resource bookings and package purchases use server-calculated prices and customer idempotency keys.

## Verification

Backend tests rebuild database tables. Use only a dedicated disposable PostgreSQL database named `mudmar_test`, separate from development or production.

From `laravel-backend/`:

```sh
cp .env.testing.example .env.testing
# Set the test host, port, username, and password for your machine.
# The template username differs from .env.example; align it with your test role.
php artisan config:clear
composer test
vendor/bin/pint --test
```

`phpunit.xml` selects PostgreSQL and the `mudmar_test` database, with array cache/session and synchronous queues. Ensure the test role owns its tables and can use `btree_gist`. SQLite cannot substitute for the PostgreSQL booking constraints.

From `mudmar_app/`:

```sh
flutter analyze
flutter test
flutter build web
```

Optional Flutter checks:

```sh
# Capture review screenshots under artifacts/screenshots/.
flutter test --dart-define=CAPTURE_SCREENS=true

# Exercise a running local API.
flutter test --dart-define=LIVE_API_TEST=true
```

## Optional Docker setup

Run Compose from `laravel-backend/`. It builds PHP-FPM and Nginx and starts Redis, a queue worker, and a scheduler. It does not start PostgreSQL or build the Flutter app.

Configure `.env` first, including a generated `APP_KEY` and a nonempty `DB_PASSWORD`. PostgreSQL must be reachable from containers; Compose defaults to `host.docker.internal:5433`. Override `DOCKER_DB_HOST` where that hostname is unavailable and ensure PostgreSQL accepts the container connection.

```sh
cd laravel-backend
docker compose up -d --build
docker compose exec app php artisan migrate --force
docker compose exec app php artisan db:seed --force
docker compose exec app php artisan mudmar:create-admin admin@example.com
```

Open `http://localhost:8080/admin`; use `http://localhost:8080/api/v1` for the API from the host. Compose sets production mode, so verification requires the configured mail flow. Set externally visible URLs and HTTPS for a hosted environment.

The current Compose file persists Redis data but defines no shared upload volume between PHP and Nginx. Configure shared or object storage and serving of uploads before relying on containerized media uploads. For deployment, also configure production signing, mail delivery, secrets, backups, worker restarts, and a production scheduler.

## Wallet passes

Wallet issuance is disabled by default. The customer app uses Apple's native Add to Wallet control on iOS and Google's official localized SVG button on Android. Pass content uses Arabic labels and Riyadh time. Active package subscriptions and confirmed, unexpired appointments are eligible; pending requests cannot be added.

The backend needs `openssl`, `zip`, and `gd` PHP extensions (already present in the Dockerfile). Configure the settings in `laravel-backend/config/wallet.php` and `.env.example`:

- Apple: a Pass Type ID, Team ID, the matching PEM signing certificate and private key, its password if applicable, and the Apple WWDR intermediate certificate in PEM format.
- Google: a Wallet issuer ID, an authorized service-account JSON file, Wallet API access and publishing approval, and a publicly accessible HTTPS logo URL. Demo accounts can issue only to configured testers.

Keep credential files outside the checkout and mount them read-only at private paths such as `/run/secrets/wallet/`. Set the matching environment paths for the app and worker; never package credentials in Flutter. Enable each provider only after configuring and testing it. `APP_URL` must be the public HTTPS API origin so signed download URLs and Apple's update callbacks are reachable.

Run the database migration before serving the updated app. Keep the queue worker and scheduler running. Booking, subscription, access revocation, resource and place edits enqueue synchronization after commit. `php artisan mudmar:sync-wallets` queues reconciliation manually; the scheduler runs it every five minutes to handle time-based expiry and missed model events. Direct SQL/bulk updates are recovered by reconciliation. Failed provider jobs use bounded retries and appear in Laravel's failed-job monitoring.

Apple passes register devices at `/api/wallet/apple/v1`; allow public HTTPS access to these protocol endpoints. They use pass-specific authentication, not a customer's login token. Google updates the existing pass object. Device connectivity and provider delivery govern when updated details appear; online entry validation always checks current booking state, dates and revocation. Check-in creation also rejects invalid access passes.

Use real devices to validate adding passes, QR scanning, status changes with Mudmar closed, rescheduling, expiry, removal/re-adding, and offline recovery. An unsigned simulator build validates native compilation but cannot prove live Wallet issuance or APNs delivery. Before production configuration changes, follow the project's Termius connection and private backup instructions, recreate affected containers, refresh configuration cache and restart workers.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Database connection refused | PostgreSQL is running; `DB_HOST` and `DB_PORT` match the server (example uses 5433). |
| Migration cannot create `btree_gist` | Install the extension with an administrative connection in the target database. |
| Redis connection error | Redis is running and the host, port, and password match `.env`; run `php artisan mudmar:check-redis`. |
| Empty venue catalog | The default seeder creates taxonomy only; run `DemoSeeder` or publish places through `/admin`. |
| Flutter cannot reach API | Use the URL appropriate for the target; check USB forwarding, HTTP policy, firewall, and the `/api/v1` suffix. |
| Maps unavailable | Configure the Android key, enabled Google APIs and key restrictions, then rebuild; other targets need native integration. |
| Verification email missing | Local mode uses `111111`; non-local delivery depends on mail configuration. Check `storage/logs/laravel.log` when using the log mailer. |
| Place photos missing | Run `php artisan storage:link`, check public disk files and API origin, and verify sample image sources or upload images. |
| Environment changes ignored | Run `php artisan config:clear`, restart workers, and restart Flutter for changed Dart defines. |
| Vite manifest missing | Run `npm install --ignore-scripts` and `npm run build` in `laravel-backend/`. |
| Admin access denied | Use an active account explicitly granted `is_admin`, created with `mudmar:create-admin`. |
| Expired holds remain | Keep the scheduler running; `php artisan mudmar:expire-holds` runs expiration manually. |

See the [database schema](laravel-backend/SCHEMA.md), [API routes](laravel-backend/routes/api.php), and [Flutter source](mudmar_app/lib) for implementation details.
