# Mudmar customer app

Fresh Flutter application, separate from `growth_world_app`. Implements Figma sections **01 — الاكتشاف والبحث · 01–08** and **02 — الخريطة والتصفية · 09–15**.

Design: https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=85-3106

## Run

Requires Flutter stable with Dart 3.12 or later.

```sh
cd mudmar_app
flutter pub get
flutter run
# Or: flutter run -d chrome
```

## Implemented screens

| Route | Design node | Screen |
| --- | --- | --- |
| `/` | 4:2 | Discovery home, RTL category strip and venue carousels |
| `/search` | 4:43 | Search, filters, results and progressive display |
| `/map` | 4:131, 15:1275 | Live Google map, Saudi Google Places search and all places within 7 km |
| `/location-permission` | 6:475 | Location explanation, permission and settings recovery |
| `/filters` | 4:84 | Full-page alternative to the map filter sheet |
| `/nearby` | 7:837 | Nearby venues, radius and open-now controls |
| `/categories` | 7:903 | Browse categories |
| `/sort` | 6:491 | Apply or discard a sort choice |
| `/search?state=empty` | 6:432 | Empty-state preview |
| `/search?state=loading` | 6:573 | Loading-state preview |
| `/search?state=error` | 6:454 | Error-state preview with retry |

Search also renders loading, empty and failure states from its repository results. Preview routes make the Figma states directly reviewable.

## Structure and conventions

- `lib/app`: application configuration, Arabic locale and GoRouter routes.
- `lib/core/design`: semantic Figma color tokens, typography, theme and SVG loader.
- `lib/features/discovery/domain`: immutable venue/query models and repository interface.
- `lib/features/discovery/data`: HTTP repository for Laravel `/api/v1`; the provider owns and disposes its client. Test fixtures exist only in `test/support`.
- `lib/features/discovery/presentation`: Riverpod Notifier controllers, asynchronous result providers, screens and shared widgets.
- `API_BASE_URL` is configured with `--dart-define`; local default is `http://127.0.0.1:8000/api/v1`. No credentials are embedded.
- Prices are integer Saudi riyals. Arabic numerals and RTL layouts are explicit.
- Platform safe areas and scrollable layouts replace Figma's simulated status bar, home indicator and fixed screen heights.
- Interactive controls expose Arabic labels/tooltips. Search input is debounced and resources are disposed with their owner.

## Current boundaries

Categories, venue names, cover images, package prices, amenities and opening hours now come from the local Laravel API. That database currently contains seeded sample records; the client no longer falls back to bundled demo venues. API errors render retry states.

The list endpoint returns complete card data in bounded pages. The app requests one page at a time and loads more on scroll in search/nearby screens; these lists never fetch all result pages upfront. Sorting, open-now/category/search filters and radius filtering run on the backend before pagination. Later-page errors retain existing results and offer retry; changed queries and pull-to-refresh restart at page one. Opening status uses Asia/Riyadh. Missing prices and photos show unavailable states; ratings and distances are not invented. Popularity ranking remains unavailable. Favorites are saved per authenticated customer in the backend and restored when cards or place details load. A saved-places screen is planned for later. GPS supplies the origin used for API distances and nearby results. The map maintains its own center.

The map opens at a fresh GPS fix and uses live Google tiles and API coordinates/photos. It loads every matching place within a selected radius of its center (5 km by default, adjustable from 1–10 km beside the current-location button) through sequential bounded API pages. Moving the map or selecting a Google Places result updates the center and reloads those results. Google suggestions and resolved destinations are restricted to Saudi Arabia. Typing searches Google Places rather than the venue catalog. Place previews appear only after tapping a marker; tapping the map dismisses the preview. Partial load failures preserve retrieved markers and offer retry. The former location-picker route and screen have been removed; location entry points open the map. Map filters apply amenities, section (the dedicated places.section value: men, women or both), stored rating, whole-riyal price, matching period-access duration and opening hours on the server. The map radius slider updates the circle while dragging and reloads results on release; other catalog screens retain their radius controls. The 24-hour filter requires a midnight-to-23:59-or-later opening interval on all seven weekdays. Filters remain drafts until applied; close discards changes. The full-page filter alternative is available from the sheet. Map keys continue to use the existing native configuration; unavailable maps expose an explicit message. Assistant, comparison, bookings and account flows remain subsequent sections.

## Verification

```sh
flutter analyze
flutter test
flutter test --dart-define=CAPTURE_SCREENS=true
flutter build web
```

The capture flag writes review images to `artifacts/screenshots/`. Tests cover all eight screens, RTL direction, a narrow phone, Arabic search, empty-state recovery, sorting, API pagination, response mapping, failures/recovery and favorite toggles.

Figma images and icons are bundled in `assets/design/`, with original SVG content retained. Names preserve the source node and exported layer identifier. Existing exact-match Thmanyah font assets were copied from the legacy app. Native release signing, final launcher artwork and production API configuration remain release work.

## Local API on a USB Android device

Start Laravel separately on port 8000, then:

```sh
adb reverse tcp:8000 tcp:8000
flutter run -d R5CY147RNYK --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Port forwarding must be restored after reconnecting USB. Android debug builds allow HTTP only for localhost/emulator loopback hosts; release builds retain platform HTTPS defaults. Hosted environments should pass their HTTPS API URL. Relative API image paths resolve against the API origin's `/storage/` directory.

Run the optional local API smoke test with `flutter test --dart-define=LIVE_API_TEST=true` while Laravel is available.

## Refresh and motion

Pull down on discovery, search results, nearby venues or categories to reload the API. Short, empty and error lists remain draggable. Refresh clears category/detail caches, preserves search/filter state and shows animated shimmer placeholders. Failures finish the refresh indicator and expose the retry UI.

The home assistant card has gently floating/pulsing sparkles and no small assistant label. Both sparkles and shimmer stop under system reduced-motion settings and when their route's tickers are disabled.
