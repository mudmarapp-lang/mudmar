# Mudmar Laravel backend

The current Mudmar API, Filament administration panel, and public landing page. Built with Laravel 13, PostgreSQL, Redis, Filament 5, and Laravel Sanctum, this backend serves the Flutter customer app in [`../mudmar_app`](../mudmar_app). The previous Express/MongoDB backend is archived under `OldApp/`.

See the [root setup guide](../SETUP.md) for database creation, environment configuration, Flutter device networking, and troubleshooting.

## Domain conventions

- All monetary columns end in `_riyal` and contain **integer Saudi riyals**. `120` means SAR 120, not SAR 1.20. Fractional or negative inputs are rejected by the model cast and admin validation. Prices and totals are never multiplied/divided by 100 inside this app.
- Currency is SAR. Listed prices are treated as final prices; the current offline flow records `tax_riyal = 0`. A VAT calculation/rounding policy must be agreed before enabling tax calculations or a gateway that uses minor units.
- Application, database connections, availability rules, admin date controls, and domain JSON timestamps use **Asia/Riyadh**. Domain timestamps include `+03:00` in JSON. PostgreSQL stores absolute instants using `timestamptz`; recurring hours are local Riyadh times.
- Every physical branch is a `place`. Organizations group branches and have owner/manager/staff memberships. Every category uses the same place detail data.
- Booking configuration (`packages`, `slots`, `both`) is independent of category.
- Resources represent independently bookable courts/pitches. Availability requires both place opening hours and resource availability. Define same-day windows; overnight hours need separate windows on each calendar day.

## Local setup

Requirements: PHP 8.4.1+, Composer 2, PostgreSQL 16+ with permission to create `btree_gist`, and Redis. The runtime uses the Predis client; the PHP Redis extension is optional.

Run commands in this document from `laravel-backend/`. Copy `.env.example` only on first setup.

```sh
composer install
cp .env.example .env
php artisan key:generate
```

The host connection defaults to PostgreSQL `127.0.0.1:5433`. Set the database name, username, password, and Redis connection values in `.env`, then:

```sh
php artisan migrate
php artisan db:seed
php artisan storage:link
php artisan mudmar:create-admin admin@example.com --name="Administrator"
php artisan filament:assets
php artisan serve
```

The server defaults to `http://127.0.0.1:8000`; visit `/admin` for administration, `/` for the landing page, and `/up` for health. The admin command prompts for a password of at least 12 characters. The default seeder creates categories and amenities only, without a login-ready administrator. For the Figma-based sample catalog with venues, packages, resources, and example bookings:

```sh
php artisan db:seed --class=DemoSeeder
```

Run workers and the scheduler in separate processes:

```sh
php artisan queue:work redis --tries=3 --timeout=60
php artisan schedule:work
```

The scheduler expires abandoned reservations every minute. Creation also releases expired holds on the requested resource. Pending holds reserve a slot for ten minutes; expired holds cannot be confirmed.

## Admin panel

The Filament panel has resources for all 31 domain/user models, with relationship selectors and whole-riyal fields. Catalog and availability records are editable. Bookings, purchases, entitlements, payments, refunds, access credentials, and history are inspected through read-only records, with booking confirmation/cancellation actions routed through the booking service. Hard-delete actions are disabled. Prices and important domain edits are audit logged.

Only active users explicitly granted `is_admin` can access the panel in every environment. Customer registration cannot set that flag. Organization membership does not grant administrator access. A separate tenant-scoped owner panel is not implemented.

## API

Prefix: `/api/v1`. Customer authentication uses Sanctum bearer tokens. Login/registration and API traffic are rate limited. Inactive accounts cannot use protected endpoints.

| Method | Route | Purpose |
| --- | --- | --- |
| POST | `/register`, `/login` | Register or sign in; may return a verification challenge |
| POST | `/verify-email`, `/resend-verification` | Complete or resend email verification |
| GET | `/categories`, `/amenities` | Paginated catalog taxonomy |
| GET | `/places` | Paginated published places with server-side filters and sorting |
| GET | `/places/{id}` | Details with bounded previews of related records |
| GET | `/places/{id}/{collection}` | Paginated packages, images, resources, reviews, or branches |
| GET | `/places/{id}/reviews` | Published reviews and rating summary |
| POST | `/places/{id}/visits` | Record a place visit for visit ranking |
| GET | `/resources/{id}/availability?date=YYYY-MM-DD&duration_minutes=60` | Paginated local-time slots with integer `price_riyal` |
| GET | `/me`, `/profile` | Current customer; profile includes favorite/booking counts |
| PATCH | `/profile` | Update name and Saudi mobile number |
| PUT | `/profile/preferences`, `/profile/password` | Save notification preferences or change password |
| GET, PUT, DELETE | `/favorites/{place}` | Read, add, or remove a favorite |
| GET | `/places/{id}/review-bookings` | Customer's completed bookings eligible for review |
| POST | `/bookings/{id}/review`, `/reviews/{id}/reports` | Submit a review or report a published review |
| GET | `/bookings`, `/bookings/{id}` | Customer's own bookings and package memberships |
| POST | `/bookings` | Create a slot hold or pending package purchase |
| POST | `/bookings/{id}/confirm`, `/bookings/{id}/cancel` | Confirm pay on arrival or cancel under snapshotted policy |
| GET | `/bookings/{id}/access` | Access code for an active package membership |
| POST | `/ai/assistant` | Authenticated AI discovery conversation |
| POST | `/logout` | Revoke the current token |

Routes from `/me` onward in this table require an active authenticated customer. Send `Accept: application/json`, `Accept-Language: ar` or `en`, and `Authorization: Bearer <token>` on protected requests. Changing a password revokes all customer tokens.

Registration returns a verification challenge. Login returns a session for verified customers or a challenge otherwise. Complete challenges with `/verify-email`; the local environment uses code `111111` without sending email. Outside `APP_ENV=local`, configure mail delivery; `MAIL_MAILER=log` logs messages instead of delivering them.

### Catalog pagination and filtering

Collection endpoints validate `page >= 1` and bounded `per_page`, returning pagination metadata. Places default to 10 items with a maximum of 50; categories and amenities default to and allow up to 100. Preserve query parameters on later pages.

`GET /places` supports category, text search, booking type, amenities, section (`men`, `women`, `both`), stored minimum rating, whole-riyal price bounds, package duration, open-now/24-hour status, recommended status, favorites-only, and coordinate/radius filters. Sorting supports `distance`, `rating`, `price`, and `visits`, with an ID tie-breaker. Favorites-only requires an active customer token.

Apply filters and deterministic sorting before pagination. Customer catalog lists load later pages on scroll. Place rating totals are stored and updated when reviews change; catalog requests do not aggregate reviews per place. The dedicated reviews endpoint also provides a rating distribution.

### Booking requests

Example slot request (prices always come from the server):

```json
{
  "type": "slot",
  "resource_id": 1,
  "starts_at": "2026-12-09T18:00:00+03:00",
  "duration_minutes": 60,
  "idempotency_key": "customer-checkout-unique-123"
}
```

Package request:

```json
{
  "type": "package",
  "package_id": 1,
  "idempotency_key": "customer-package-unique-123"
}
```

Package requests may also select `confirmation_method` as `pay_on_arrival` or `whatsapp`; WhatsApp records the chosen contact flow and does not send a backend provider message.

Confirmation creates an unpaid pay-on-arrival payment record. **It does not simulate a charge or mark a payment paid.** Package confirmation activates one customer entitlement and preserves the originally purchased terms. An activated package does not reserve any court automatically.

## Schema and integrity

See [SCHEMA.md](SCHEMA.md) for the table relationships.

- PostgreSQL exclusion constraints reject overlapping blocking reservations for the same resource. Adjacent reservations are allowed (`[start, end)`).
- Composite foreign keys prevent cross-place resource/package bookings. Deferred triggers require exactly one detail record matching the booking type, so a booking and its detail must be created in a transaction.
- Reservation blocking follows booking status at database level, including cancellation and expiration.
- Package names/benefits/prices and cancellation terms are snapshotted at purchase, independently of later catalog edits.
- Unique customer idempotency keys prevent duplicate submissions; reusing a key for different inputs returns a conflict.
- Payment attempts, refunds, and provider event IDs have independent records. Financial records cannot be edited through generic admin CRUD.
- Cancelled records retain history. Paid bookings require explicit payment/refund resolution before cancellation.

## Verification

Tests require a **dedicated disposable PostgreSQL database**, because they rebuild its tables. Configure `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD`, and `DB_DATABASE` in the test environment. The checked-in `phpunit.xml` forces `mudmar_test`; copy `.env.testing.example` to `.env.testing` and configure its separate connection for your machine. Cache/session/queue are isolated array/sync stores in tests; PostgreSQL constraints are tested on PostgreSQL, not emulated in SQLite.

```sh
php artisan config:clear
composer test
vendor/bin/pint --test
```

## Containers and deployment

The Dockerfile provides PHP-FPM (`app` target) and Nginx (`web` target). Compose uses your existing PostgreSQL server on host port 5433, and includes Redis persistence, a queue worker, and a scheduler. Containers reach the host through `host.docker.internal` (override with `DOCKER_DB_HOST` on other hosts). Set a strong `DB_PASSWORD` and generated `APP_KEY` in `.env` first:

```sh
docker compose up -d --build
docker compose exec app php artisan migrate --force
docker compose exec app php artisan db:seed --force
docker compose exec app php artisan mudmar:create-admin admin@example.com
```

Open `http://localhost:8080/admin`; the API is under `/api/v1`. Compose runs in production mode and does not include PostgreSQL or the Flutter app. The current file persists Redis but has no shared upload volume between PHP and Nginx; configure shared or object storage before relying on uploaded media. PHP-FPM and Redis are not exposed on host ports. For public hosting configure HTTPS/trusted proxies, an S3-compatible upload disk, email delivery, encrypted backups with restore testing, monitoring, and secret management. Restart workers on deploy. Never run migrations automatically in every web replica.

## Customer workflows and integration boundaries

The Flutter app uses this backend for discovery, favorites, profiles, verification, reviews, bookings, and memberships. Reviews require an owned completed booking, permit one review per booking, and enter moderation as `pending`. Published reviews and replies are readable through the API; review reports are stored for moderation.

Active confirmed package memberships can receive an access code through `/bookings/{id}/access`. That code is displayed by the client as a QR code; a complete venue scanning/check-in and session-credit redemption workflow is not implemented. Notification preferences are stored, without a push delivery integration.

There is no live payment gateway, payment webhook verification, or automated refund integration. Pay-on-arrival confirmation leaves payment unpaid. WhatsApp contact is launched by the client rather than sent by the server. Non-local verification uses Laravel mail and needs a configured transport.

### AI assistant

The authenticated, rate-limited `/ai/assistant` endpoint uses Laravel AI with OpenRouter. Set `OPENROUTER_API_KEY` and `OPENROUTER_MODEL` in the server environment, choosing a model supporting structured output. No provider key belongs in Flutter. The endpoint validates conversation context and structured filter/action output; the customer app uses these results for catalog discovery. Missing configuration or a provider failure returns an unavailable response.

After environment changes, run `php artisan config:clear` and restart long-running processes. For Laravel web assets, run `npm install --ignore-scripts` and `npm run build`, or `npm run dev` during development; Node is an asset build tool, not the API runtime.

## Arabic and Figma test catalog

Arabic (`ar`) is the default application and Filament locale. Filament renders RTL automatically. Resource names, navigation groups, field labels, booking statuses, weekdays, amounts, validation, and booking messages are localized. `?lang=en` provides an English/LTR panel override; `?lang=ar` switches back. API requests may use `Accept-Language: ar` or `en`.

`DemoSeeder` delegates to `FigmaDemoSeeder`. The seeder preserves existing records on repeat runs. Figma supplies the ten gym names and monthly prices, the SAR 299/799/2499 membership examples, and the padel SAR 420/780 session packages and SAR 120/150 booking prices. Football, tennis, swimming, and other-sport venues extend those examples as clearly marked test data. Coordinates and operating hours are illustrative; these are not live venue listings.

The sample catalog includes 60/90-minute options, daily availability, and daytime/evening prices. Tomorrow's padel bookings at 17:00 and 18:00 demonstrate occupied slots. A monthly gym subscription is active; an eight-session padel purchase is pending so its confirmation action can be tested in the admin panel. Demo payments are unpaid, pay-on-arrival records; no external payment is made.

The two gym images are reused from the repository's existing Figma exports (`dummy-backend/public/figma/gym-1.png` and `gym-2.png`), copied to the public storage disk when those source files are available. They are only used for gym examples. No new venue photography is invented.

## Place workspace and simplified admin navigation

The sidebar exposes day-to-day tasks (places, bookings, customers, payments, reviews) and a collapsed settings group. Every item has an icon. Internal ledger/configuration resources keep their admin-only routes for compatibility but are not separate sidebar tasks.

Open a place and choose its tabs: details/facilities, photos, packages, courts and availability, opening hours, bookings, or reviews. Package-only places hide court configuration; slot-only places hide packages. New places use a three-step form and then redirect to this workspace. Slugs and the Riyadh timezone are assigned automatically.

In **الملاعب والإتاحة**, choose **الإتاحة والأسعار** for a court to set its weekdays, hours, 60/90-minute options, and regular/evening prices together. Saving replaces that court's weekly rules atomically; existing bookings and their purchased prices remain unchanged. Date exceptions are available under **تفاصيل الملعب**. Opening hours for the overall place remain under **أوقات العمل** and bound the court's availability.

The dashboard summarizes today's bookings, requests awaiting confirmation, published places, and customers, with quick actions and recent bookings. Booking summaries show the package or appointment fields relevant to the booking type.
