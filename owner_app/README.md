# Mudmar Owner

Separate Flutter application for Mudmar organization owners and staff. Stages 0–2 provide the Android/iOS project, Arabic/English UI, secure sessions, typed owner API repositories, paginated organization/place selection, guarded navigation, and access refresh. Implementation progress lives in [implementation.md](implementation.md).

## Working product decisions

- Platforms: Android phones/tablets and iPhone/iPad. Android minimum API 24; iOS minimum 15.0 (supported by the installed Xcode SDK). Web and desktop distribution are outside the initial scope.
- Display name: Mudmar Owner / مضمار للأعمال. Android application ID and iOS bundle ID: `com.mudmar.owner`. These are working identifiers; verify store ownership, signing, icons, and final branding during Stage 8.
- Language: Arabic by default, with persisted English selection and RTL/LTR support. Use the customer app's ThmanyahSans fonts and semantic colors, copied locally so builds are independent.
- First delivery: existing owner access, places, resources/packages, and team management (Stages 1–4). Then operational bookings/collection/check-in and reports after the missing backend contracts. All Figma flows remain in the backlog, including provider payments, billing, notifications, support, and exports.
- The Stage 2 backend extensions and migration were deployed to production on 2026-12-16. The app includes organization selection, guarded navigation, place management, organization/billing editors, and a read-only booking list. Booking operations remain Stage 5. Production health, pagination validation, authentication boundaries, deployed checksums and schema were verified.

## Run

Use the project's Flutter installation (Dart 3.12+):

```sh
cd owner_app
flutter pub get
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

For the Android emulator use `http://10.0.2.2:8000/api/v1`, or use `adb reverse tcp:8000 tcp:8000` with a USB device and the loopback URL. Debug Android allows cleartext for local development; release builds do not. Use HTTPS for nonlocal iOS development servers. The iOS simulator can use the host's localhost. Real-device development requires a reachable API and appropriate local-network permissions/configuration.

Staging must supply an explicit HTTPS URL:

```sh
flutter run --dart-define=APP_ENV=staging --dart-define=API_BASE_URL=https://your-staging-host/api/v1
```

Production defaults to the public Mudmar API when the environment is explicit:

```sh
flutter build appbundle --dart-define=APP_ENV=production
flutter build ios --dart-define=APP_ENV=production
```

Release signing remains Stage 8 work; the generated Android debug signing fallback is not a store signing configuration. Do not distribute builds until the release checks are complete. Environment values are public configuration; never pass provider keys or credentials via Dart defines. All nondevelopment environments and all release builds require HTTPS.

## Structure

```text
lib/app/                  Provider wiring, routing, initial app surfaces
lib/core/design/          Shared customer-app visual tokens and typography
lib/core/network/         Environment, HTTP transport, safe failure diagnostics
lib/core/security/        Secure token-store interface and native implementation
lib/core/pagination/      Bounded query/envelope, demand-driven paging controller
lib/core/widgets/         Lists, searchable selectors, feedback, form helpers
lib/features/auth/        Session restoration, sign-in, invalidation, logout
lib/features/owner/data/  Typed read models and organization/place-scoped repositories
lib/l10n/                 ARB translations and generated localizations
integration_test/         Native storage and bilingual startup verification
```

Riverpod owns dependencies; GoRouter observes the session and owner-context lifecycles. `OwnerContext` refreshes access after sign-in/restoration, organization/place switches, foreground resume, explicit refresh, and scoped 403/404 failures. Automatic failure recovery is bounded to avoid request loops. Organization hints are namespaced by API URL and user ID and are revalidated through `/access`; permissions are never persisted. Paging controllers belong to the consuming view/context and must be disposed on organization/session changes. Repositories store no record caches. Do not add a global owner-data cache without an explicit organization/place/session key and invalidation rules.

Tokens use [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage), with an owner-specific key separated by environment and API URL. Android backups are disabled; iOS has a Keychain entitlement. SharedPreferences stores only the language. `ApiFailure.toString()` omits server messages, request/response bodies, email, and tokens. No request logging is enabled. Forms can consume structured 422 field errors but must never log them.

## Verify

```sh
flutter analyze
flutter test
flutter test integration_test/foundation_test.dart -d <ios-or-android-device-id>
flutter test integration_test/stage1_test.dart -d <ios-or-android-device-id>
```

Unit/widget tests use a mock transport and an in-memory token-store implementation, not production accounts. The foundation native test exercises the actual storage plugin using a dedicated test-only namespace and does not contact production; it sets the local language preference to English. The Stage 1 native test uses a mock API and test-only credentials, verifies navigation/switching/revocation/logout, and restores the prior language preference. Backend authorization is verified separately by the existing `OwnerAccessTest` suite against a disposable `mudmar_test` PostgreSQL database.

See [API contracts](docs/api-contracts.md) for the implemented read boundary, error behavior, pagination, and missing operational API dependencies.

## Stage 1 access behavior

- One accessible organization is selected automatically. Multiple organizations use a searchable, paginated picker; a remembered organization from a later page is validated directly without downloading earlier pages.
- Home and More are available for active organization members. Places requires `places.view`; Bookings requires `bookings.view`. Direct navigation to a forbidden destination goes to recovery guidance. Tablet layouts use a navigation rail.
- Switching organization clears the selected place. Switching/refreshing scope disposes lists and pending selectors, rejects stale responses, and retains the active tab only if its permission remains available.
- Booking reads require a selected place because the current API is per-place. No request is made for an aggregate across all places. A staff member with `bookings.view` but without `places.view` receives administrator guidance because the current place-picker API requires `places.view`.
- Empty memberships, inactive accounts, expired sessions, revoked organization access, and temporary access-check failures have distinct recovery paths. Access-check failure hides stale protected content until a successful retry.

## Stage 2 place management

Place management now includes server-side search/status/sort, overview and saved-content preview, draft creation, basic details, address/map coordinates, paginated amenity changes, weekday opening intervals, photo upload/metadata/cover/order/deletion, and draft/published/archived status changes. Owner updates use a content version to reject conflicting saves. Organization owners/admins can create organizations; organization-wide permissions control business and billing editors.

Production now runs the matching Laravel code with `2026_12_16_001354_add_owner_business_fields_to_organizations_table.php` applied. New environments must also apply this migration. See [API contracts](docs/api-contracts.md#stage-2-place-and-organization-writes-implemented-locally) for request shapes, permissions and deployment dependency.

Maps configuration is optional for manual address/coordinate editing:

- Android: set a restricted `MAPS_API_KEY` in the ignored `android/local.properties` file or the build environment. Restrict the key to the owner app's package/signing certificate and Maps SDK for Android.
- iOS: create the ignored `ios/Flutter/Maps.xcconfig` containing `MAPS_API_KEY = <restricted iOS Maps SDK key>`. Restrict it to `com.mudmar.owner`. Debug/Release configs include this optional file; no key is committed.
- Search uses the platform geocoder. Location permission is requested only when the owner chooses their current location. Address and coordinates remain editable if permission, geocoding or map tiles are unavailable.
- Photo library/camera permissions and foreground location descriptions are configured natively. JPG/PNG/WebP up to 10 MiB are supported. The iOS simulator flow uses injected photo/location fixtures; live map tiles, device GPS and camera acquisition need configured keys and real-device acceptance in Stage 8.

Run the Stage 2 native flow with:

```sh
flutter test integration_test/stage2_test.dart -d <ios-or-android-device-id>
```

The native flow uses a mock API, in-memory test session/preferences and injected photo/location data. Actual Laravel writes, pagination, privacy, conflicts, scope, upload validation, overlap and photo ordering are verified separately by `OwnerStageTwoTest`, `OwnerPlaceManagementTest`, and `OwnerAccessTest` against disposable PostgreSQL.
