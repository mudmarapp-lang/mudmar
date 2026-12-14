# Mudmar | مضمار

Mudmar helps customers discover sports venues, compare places, and book courts or purchase packages. The current application consists of a Laravel API and Filament administration panel in `laravel-backend/`, connected to the Flutter customer app in `mudmar_app/`.

The previous Node.js/Express backend and Flutter application are archived under `OldApp/`. Use the current directories for development.

## Current stack

| Component | Technology |
| --- | --- |
| API | Laravel 13, PHP, Laravel Sanctum bearer tokens |
| Administration | Filament 5 |
| Database | PostgreSQL with `btree_gist` for booking overlap constraints |
| Cache and queues | Redis through Predis |
| Customer app | Flutter, Dart 3.12+, Riverpod, GoRouter, HTTP |
| Maps and location | Google Maps, Google Places, device geolocation |
| AI assistant | Laravel AI with OpenRouter; server-side credentials |

The customer app includes discovery, search, nearby venues, map filters, place details, comparison, favorites, authentication, profile settings, reviews, package checkout, and court booking flows. Arabic and English localization are included, with RTL layouts for Arabic.

Bookings currently use pay on arrival. Confirmation records an unpaid payment; it does not charge a card. Seeded venues are sample data, not a live venue feed. Google Maps and AI require their respective configuration.

## Getting started

See [SETUP.md](SETUP.md) for prerequisites, database creation, environment settings, device networking, and troubleshooting.

With PostgreSQL and Redis running and a database/user already created:

```sh
cd laravel-backend
composer install
cp .env.example .env
# Set DB_* and REDIS_* in .env before continuing.
php artisan key:generate
php artisan migrate
php artisan db:seed
php artisan storage:link
php artisan filament:assets
php artisan mudmar:create-admin admin@example.com --name="Administrator"
php artisan serve
```

The API is available at `http://127.0.0.1:8000/api/v1`, the admin panel at `http://127.0.0.1:8000/admin`, and the health endpoint at `/up`. The admin command prompts for a password. The default seeder creates categories and amenities; load the optional sample catalog with `php artisan db:seed --class=DemoSeeder`.

In another terminal:

```sh
cd mudmar_app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

That address works only when the target can reach the host's loopback interface. For an Android emulator, use `http://10.0.2.2:8000/api/v1`; for an Android device over USB, run `adb reverse tcp:8000 tcp:8000` first. See the setup guide for other targets.

Run the queue worker and scheduler in separate terminals from `laravel-backend/`:

```sh
php artisan queue:work redis --tries=3 --timeout=60
php artisan schedule:work
```

The scheduler expires abandoned booking holds every minute.

## Repository layout

```text
laravel-backend/       Laravel API, Filament admin, landing page, migrations and tests
mudmar_app/            Current Flutter customer app and tests
OldApp/               Archived Express/MongoDB backend and previous Flutter app
README.md             Project overview
SETUP.md              Current development and configuration guide
```

## Domain and development conventions

- Prices use integer Saudi riyals in fields ending in `_riyal`; `120` means SAR 120.
- Opening hours, availability, and domain timestamps use `Asia/Riyadh`.
- A physical branch is a place. Resources are independently bookable courts or pitches; packages and slot bookings have separate purchase rules.
- Collection endpoints use server-side pagination with validated, bounded page sizes and pagination metadata. Apply filters and deterministic sorting before pagination, and preserve filters on subsequent requests.
- Catalog lists load subsequent pages as the user scrolls. Do not download all pages upfront or simulate pagination by hiding downloaded records.
- Place rating totals are stored; catalog requests must not aggregate reviews repeatedly.

## Verification and references

From `laravel-backend/`, run `composer test` after configuring a dedicated disposable PostgreSQL test database. From `mudmar_app/`, run `flutter analyze` and `flutter test`. Database tests rebuild tables; see [test setup](SETUP.md#verification) before running them.

- [Setup guide](SETUP.md)
- [Backend notes](laravel-backend/README.md) and [database schema](laravel-backend/SCHEMA.md)
- [Flutter implementation notes](mudmar_app/README.md)
- [API route definitions](laravel-backend/routes/api.php)
- [Customer experience design in Figma](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=0-1)

The source files define the current routes and behavior; some component documentation still contains earlier implementation boundaries.
