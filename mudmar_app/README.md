# Mudmar customer app

The current Flutter customer app for Mudmar, connected to the Laravel API in [`../laravel-backend`](../laravel-backend). The previous Flutter application is archived under `OldApp/`.

The app includes sports venue discovery, map search, place details, comparison, authentication, favorites, reviews, profile settings, package memberships, court booking, and an AI discovery assistant. It supports Arabic and English, including Arabic RTL layouts.

See the [root setup guide](../SETUP.md) for backend installation and complete environment instructions, and the [Figma customer experience](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=85-3106) for the design reference.

## Run locally

Use Flutter with Dart 3.12+ (`pubspec.yaml` requires `^3.12.0`). From the repository root:

```sh
cd mudmar_app
flutter pub get
flutter devices
```

Start Laravel separately on port 8000. `API_BASE_URL` is a compile-time setting, including the `/api/v1` suffix; its default is `http://127.0.0.1:8000/api/v1`.

For an Android emulator:

```sh
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

For a USB Android device:

```sh
adb reverse tcp:8000 tcp:8000
flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Restore port forwarding after reconnecting USB. An iOS simulator can use the default loopback URL. Physical devices over LAN need a reachable host address, Laravel bound to `0.0.0.0`, and appropriate transport permissions or HTTPS. Restart with the new Dart define when changing API environments.

Android debug builds allow HTTP only for `localhost`, `127.0.0.1`, and `10.0.2.2`. Release builds retain platform HTTPS defaults. Relative image paths from the API resolve against its origin's `/storage/` directory.

## Routes and workflows

Routes are defined in [lib/app/app.dart](lib/app/app.dart). Authentication is presented through the shared auth sheet rather than a separate login route.

| Route | Purpose |
| --- | --- |
| `/` | Discovery home with categories and venue sections |
| `/search` | Search, filters, sorting, and paginated results |
| `/nearby`, `/categories`, `/sort` | Nearby venues, category browsing, and sort selection |
| `/map` | Google map, Saudi Google Places search, venue markers, and radius controls |
| `/filters`, `/location-permission` | Full-page filters and location permission recovery |
| `/places/:id` | Place details, opening hours, packages, resources, and booking entry points |
| `/places/:id/packages`, `/gallery`, `/branches`, `/facilities` | Detail sections; each suffix is relative to `/places/:id` |
| `/places/:id/reviews`, `/places/:id/reviews/write` | Published reviews, rating summary, review submission and reporting |
| `/compare` | Venue comparison |
| `/checkout`, `/slot-checkout` | Package purchase or court slot checkout |
| `/memberships/:id`, `/memberships/:id/submitted`, `/memberships/:id/access` | Membership details, submission state, and access QR/code |
| `/profile` | Account overview and authentication entry |
| `/profile/favorites`, `/profile/bookings` | Saved venues and customer bookings/memberships |
| `/profile/personal`, `/profile/security`, `/profile/notifications`, `/profile/language` | Personal details, password, notification preferences, and language |
| `/ai` | AI discovery conversation and recommendations |

Checkout routes require selection objects passed by the app; opening them without a selection falls back to bookings. Search preview URLs `?state=loading`, `?state=empty`, and `?state=error` remain available for reviewing those states.

### Catalog data and pagination

Venue names, photos, packages, prices, amenities, coordinates, opening hours, and ratings come from Laravel. The app does not fall back to bundled demo venues when the API fails. Seeded backend records are illustrative; missing photos/prices show unavailable states.

Catalog lists request bounded pages and load more on scroll, retaining active filters. Search, category, open-now, radius, amenities, section, rating, price, duration, and sorting are applied by the backend before pagination. Later-page failures preserve loaded results and expose retry. Changed queries and refresh restart at page one. Favorites use authenticated backend storage and a paginated saved-places screen. Visit ranking is supported by the catalog's `visits` sort.

Prices are integer Saudi riyals. Opening status uses `Asia/Riyadh`; ratings and distances are mapped from API data rather than invented by the client.

Pull-to-refresh is available on discovery, search, nearby, and categories, including short, empty, and error lists. Refresh preserves search/filter state and invalidates relevant caches. Shimmer and assistant sparkle motion respect reduced-motion settings.

### Map and location

The map uses its own center, initially based on GPS, with a default 5 km radius adjustable from 1–10 km. Moving the map or selecting a Google Places result updates the center and reloads matching venues. Google suggestions and resolved destinations are restricted to Saudi Arabia; the map search field queries Google Places rather than the venue catalog.

Tapping a marker opens a place preview; tapping the map dismisses it. Filters remain drafts until applied, and closing discards changes. Radius dragging updates the circle and reloads on release. Partial map load failures preserve retrieved markers and offer retry.

The current marker loader retrieves all matches inside the selected radius through sequential API pages of at most 50 records. This differs from the scroll-driven catalog lists; the source behavior is documented here rather than changed by this documentation update.

Android reads `MAPS_API_KEY` from `android/local.properties`, falling back to the environment variable of the same name:

```properties
MAPS_API_KEY=your-android-google-maps-key
```

Enable the Google APIs required by Maps SDK for Android and the Places SDK, restrict the key to the app/signing configuration, and rebuild after changing it. Keep local key files out of version control. Allow device location permission for GPS-based results.

For iOS, enable Maps SDK for iOS and restrict the key to the bundle ID `com.mudmar.app`. Create the ignored file `ios/Flutter/Maps.xcconfig` before building with the following setting.

```xcconfig
IOS_MAPS_API_KEY = your-ios-google-maps-key
```

Rebuild after changing the key. Both debug and release builds read this file. Missing map configuration displays an unavailable state. iOS search uses the same key and requires Places API (New) for autocomplete and place details.

### Accounts, reviews, and bookings

Authentication uses Laravel Sanctum bearer tokens and email verification challenges. With backend `APP_ENV=local`, the verification code is `111111`; non-local environments require configured email delivery. Updating a password revokes tokens and requires signing in again.

Favorites and profile preferences are persisted on the backend. Notification switches store preferences; push notification delivery is not integrated. The language setting selects Arabic or English.

Reviews require an owned completed booking, accept overall and experience ratings, and enter moderation as pending. Published reviews show summaries and replies, and can be reported.

Package and slot checkout submit server-priced bookings with idempotency keys. Package checkout supports pay-on-arrival or WhatsApp contact selection. WhatsApp opens an external client; the backend does not send provider messages. Confirmation records unpaid pay-on-arrival payments and does not charge a card. Active package memberships can display a backend-issued access code as a QR code; venue scanning/check-in and session redemption are separate, unfinished workflows.

### AI assistant

The assistant calls the authenticated Laravel `/ai/assistant` endpoint and uses validated structured responses to guide discovery. Configure `OPENROUTER_API_KEY` and `OPENROUTER_MODEL` on the backend only, with a model supporting structured output. Without configuration, or on provider failure, the assistant shows an unavailable/retry state. Direct catalog search remains available.

## Source layout

```text
lib/app/                    App configuration, routing, lifecycle location refresh
lib/core/design/            Theme, typography, semantic tokens, SVGs, shimmer
lib/core/network/           API URL and native map configuration checks
lib/core/location/          GPS, address lookup, Places search, location caching
lib/features/discovery/     Domain models, HTTP repository, paginated feeds, map and details
lib/features/auth/          Login, registration, verification and auth state
lib/features/favorites/     Favorite state and mutations
lib/features/profile/       Profile settings and saved-places feed
lib/features/memberships/   Package/slot checkout, bookings, memberships and access display
lib/features/reviews/       Review API and screens
lib/features/compare/       Comparison state and screen
lib/features/ai/            Conversation, preferences, location selection and result feedback
lib/l10n/                   Arabic/English ARB resources and generated localization
assets/                     Figma exports and Thmanyah fonts
test/                       Unit/widget tests and fixtures
integration_test/           Device map scenarios
```

Riverpod manages state and resource lifecycles; GoRouter handles navigation. The HTTP repository serves Laravel `/api/v1`; demo repository fixtures live in test support. Localization is configured by `l10n.yaml`, with Flutter generation enabled in `pubspec.yaml`.

## Verification

Run from `mudmar_app/`:

```sh
flutter analyze
flutter test
flutter build web
```

Optional screenshot capture and local API smoke test:

```sh
flutter test --dart-define=CAPTURE_SCREENS=true
flutter test --dart-define=LIVE_API_TEST=true
```

Captures are written under `artifacts/screenshots/`. The smoke test requires Laravel to be running. Tests cover discovery and API mapping, pagination/recovery, location and maps, refresh, localization/RTL, authentication, favorites, profile, comparison, reviews, memberships, and assistant behavior. Native map scenarios are under `integration_test/` and require a configured device environment.

## Builds and release configuration

```sh
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
flutter build web --dart-define=API_BASE_URL=https://your-api-host/api/v1
flutter build apk --dart-define=API_BASE_URL=https://your-api-host/api/v1
flutter build ios --dart-define=API_BASE_URL=https://your-api-host/api/v1
```

Browser use requires backend CORS for the web origin and compatible HTTPS configuration. Verify native integrations separately for each target. Android release builds use the upload key configured in `android/key.properties`. Keep that file and `android/upload-keystore.jks` private and backed up; both are excluded from Git. The application ID is `com.mudmar.app`. Build the Play bundle with `flutter build appbundle --release --dart-define=API_BASE_URL=https://api.mudmar.com/api/v1`; the output is `build/app/outputs/bundle/release/app-release.aab`. Store configuration, final launcher artwork, and production Maps restrictions remain release work.

## Manual signed APK builds

In GitHub, open **Actions → Build release APK → Run workflow** and select the branch to build. Optionally enter a version name (for example, `0.1.1`) and Android version code. The defaults are the version name from `pubspec.yaml` and the workflow run number. Use a version code greater than the last distributed release when upgrading installed copies.

The workflow runs Flutter tests, builds a universal signed release APK, verifies its signature, and uploads the APK and SHA-256 checksum under the run's **Artifacts** section for 30 days. It does not publish to Google Play or create a public GitHub Release.

Repository **Settings → Secrets and variables → Actions** must contain:

| Kind | Name | Value |
| --- | --- | --- |
| Secret | `ANDROID_KEYSTORE_BASE64` | Base64 encoding of the existing private upload keystore. |
| Secret | `ANDROID_KEY_PROPERTIES` | The existing private `key.properties` contents (store password, key password, alias, and file path). The workflow normalizes the file path on the runner. |
| Secret | `ANDROID_MAPS_API_KEY` | Android Maps/Places API key, restricted for `com.mudmar.app` and the release signing certificate. |
| Variable | `API_BASE_URL` | `https://api.mudmar.com/api/v1` |
| Variable | `FLUTTER_VERSION` | `3.44.0` (the tested Flutter/Dart toolchain) |

Keep the original signing key backed up privately. It is needed to build updates compatible with existing APK installations. Neither the key nor `key.properties` is tracked in Git; the workflow restores them only after tests and removes them before uploading APK artifacts. Apple/Google Wallet provider credentials remain exclusively on the backend.
