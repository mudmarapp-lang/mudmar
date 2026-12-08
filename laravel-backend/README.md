# Mudmar Laravel backend

Laravel 13, PostgreSQL, Redis, and Filament 5. This is the new backend for the shared sports-place design. It lives alongside the existing Node application; no existing application has been replaced or connected automatically.

## Domain conventions

- All monetary columns end in `_riyal` and contain **integer Saudi riyals**. `120` means SAR 120, not SAR 1.20. Fractional or negative inputs are rejected by the model cast and admin validation. Prices and totals are never multiplied/divided by 100 inside this app.
- Currency is SAR. Listed prices are treated as final prices; the current offline flow records `tax_riyal = 0`. A VAT calculation/rounding policy must be agreed before enabling tax calculations or a gateway that uses minor units.
- Application, database connections, availability rules, admin date controls, and domain JSON timestamps use **Asia/Riyadh**. Domain timestamps include `+03:00` in JSON. PostgreSQL stores absolute instants using `timestamptz`; recurring hours are local Riyadh times.
- Every physical branch is a `place`. Organizations group branches and have owner/manager/staff memberships. Every category uses the same place detail data.
- Booking configuration (`packages`, `slots`, `both`) is independent of category.
- Resources represent independently bookable courts/pitches. Availability requires both place opening hours and resource availability. Define same-day windows; overnight hours need separate windows on each calendar day.

## Local setup

Requirements: PHP 8.4+, Composer, PostgreSQL 16+ with permission to create `btree_gist`, and Redis. The runtime uses the Predis client; the PHP Redis extension is optional.

```sh
composer install
cp .env.example .env
php artisan key:generate
```

The host connection defaults to PostgreSQL `127.0.0.1:5433`. Set the database name, username, password, and Redis connection values in `.env`, then:

```sh
php artisan migrate
php artisan db:seed
php artisan mudmar:create-admin admin@example.com --name="Administrator"
php artisan filament:assets
php artisan serve
```

Visit `/admin`. The admin command prompts for a password; no default password or administrator is seeded. The default seeder creates categories and amenities only. For the Figma-based sample catalog (15 places across all six categories, 17 packages, 6 bookable resources, and example bookings):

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
| POST | `/register`, `/login` | Create account / obtain bearer token |
| GET | `/categories` | Active categories |
| GET | `/places` | Published places; `category_id`, `search`, `booking_type` filters |
| GET | `/places/{id}` | Shared details: gallery, amenities, hours, active packages/resources, published reviews |
| GET | `/resources/{id}/availability?date=2026-12-09&duration_minutes=60` | Local-time slots with integer `price_riyal` |
| GET | `/me` | Current customer |
| POST | `/logout` | Revoke current token |
| GET | `/bookings`, `/bookings/{id}` | Customer's own bookings |
| POST | `/bookings` | Create slot hold or pending package purchase |
| POST | `/bookings/{id}/confirm` | Confirm using **pay on arrival** |
| POST | `/bookings/{id}/cancel` | Cancel subject to snapshotted policy |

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
vendor/bin/phpunit
vendor/bin/pint --test
php artisan config:cache
php artisan route:cache
```

## Containers and deployment

The Dockerfile provides PHP-FPM (`app` target) and Nginx (`web` target). Compose uses your existing PostgreSQL server on host port 5433, and includes Redis persistence, a queue worker, and a scheduler. Containers reach the host through `host.docker.internal` (override with `DOCKER_DB_HOST` on other hosts). Set a strong `DB_PASSWORD` and generated `APP_KEY` in `.env` first:

```sh
docker compose up -d --build
docker compose exec app php artisan migrate --force
docker compose exec app php artisan db:seed --force
docker compose exec app php artisan mudmar:create-admin admin@example.com
```

Open `http://localhost:8080/admin`. PHP-FPM and Redis are not exposed on host ports. For public hosting configure HTTPS/trusted proxies, an S3-compatible upload disk, email delivery, encrypted backups with restore testing, monitoring, and secret management. Restart workers on deploy. Never run migrations automatically in every web replica.

## Integration boundaries

This implementation provides the schema, Eloquent relationships, Filament admin resources, catalog/auth API, and the pay-on-arrival booking lifecycle. The following have storage models but require their own application workflows before use: payment gateway/webhook signature verification and refunds, session-credit redemption, check-in/pass issuance, review submission/moderation, and customer favorites. No external payment, SMS, WhatsApp, or email provider is called. Flutter is not switched to this API yet.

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
