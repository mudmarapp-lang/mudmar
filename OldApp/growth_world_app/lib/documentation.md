# Project Development Walkthrough & Changelog

This document summarizes all feature implementations and changes applied to the Growth World project, ordered chronologically based on git commits and our chat history.

## 1. Project Initialization & Auth Foundation
- **Feature:** Initialized the Flutter project with essential dependencies (Riverpod, GoRouter, Dio) and Windows support.
- **Feature:** Implemented Login and Registration steps with enhanced validation messages.
- *Commit references: `4af3a11`, `95d5c0b`, `82351b2`*

## 2. Core Layout & Home Screen
- **Feature:** Created the main application layout (`MainLayoutScreen`) featuring a bottom navigation bar.
- **Feature:** Implemented the Home Screen showing gyms and services.
- *Commit reference: `ea25bca`*

## 3. Listing Details & Refactoring
- **Feature:** Refactored the `ListingModel` and built the detailed listing screen to showcase gym branches, amenities, and packages.
- **Bug Fix:** Fixed hardcoded branch numbers and mapped `branches` correctly (`The named parameter 'branches' isn't defined`).
- *Commit references: `5ba5c07`, `58d0dfc`*

## 4. Search & Filtering System
- **Feature:** Developed the Search Screen with real-time fetching logic, text search, and advanced filtering options.
- **Implementation:**
  - Added a BottomSheet with **Glassmorphism style** for filtering packages by price range.
  - Added a dropdown for subscription durations (Month, Quarter, Half, Yearly).
  - Integrated sorting functionality: Top Rating, Lowest Price, and Most Relevance.
  - Enforced rules around "Featured Facilities" (hidden when filters are active).
- *Commit references: `f50a324`, `4ccb667`*

## 5. User Interaction: Favorites, Subscriptions & Compare
- **Feature:** Implemented the ability to add listings to Favorites and view user Subscriptions.
- **Feature:** Developed the Compare feature with a dedicated screen (`CompareScreen`) and controller, allowing side-by-side comparison of gyms based on prices, ratings, and features.
- *Commit references: `724ed95`, `201b85f`*

## 6. Profile & Settings Foundations
- **Feature:** Created a dynamic, modular `ProfileScreen` adapting to user roles (User, Owner, Admin).
- **Feature:** Implemented user profile update functionality (`EditProfileScreen`).
- *Commit references: `2954729`, `d4389cf`*

## 7. Robust Authentication System
- **Implementation:**
  - Upgraded `SecureStorage` to securely persist both `access_token` and `refresh_token`.
  - Implemented an `AuthInterceptor` that catches `401 Unauthorized` responses and automatically refreshes tokens before replaying failed requests.
  - Refactored `RouterGuard` to properly wait for the initial token check before redirecting users.

## 8. Backend-to-Frontend Data Sync Fixes
- **Bug Fix:** Profile tab was showing "You are not signed in" due to a JSON payload mismatch (`{ "user": { ... } }` vs `{ "data": { ... } }`).
- **Fix:** Updated `AuthRemoteDataSource` parsing logic and added fallback values for missing fields like `isActive`.

## 9. Finalized Logout & App Startup Logic
- **Implementation:**
  - Set default routing to `/login` for unauthenticated users.
  - Logout button sends an API request to invalidate session cookies.
  - Clears all local tokens via `SecureStorage`, resets Riverpod states, and uses GoRouter's reactive rebuilding to redirect automatically.

## 10. Advanced Profile Settings & Role Refactoring
- **Feature:** Fully functional settings screens for Profile, Security, Notifications, and Language.
- **Implementation:**
  - **UI & Components:** Built `LanguageBottomSheet` and `NotificationPrefsBottomSheet`. Added `SecurityScreen` to handle password changes natively.
  - **Localization Fixes:** Ensured `BottomNavigationBar` and `CompareScreen` rebuild instantly on locale changes using `context.locale`.
  - **Role Normalization (`gym_owner` -> `owner`):** Refactored the `gym_owner` role to `owner` globally across the backend and frontend. Fixed Flutter `DropdownMenuItem` assertion crashes for older cached tokens.
  - **Backend Errors:** Rewired `SnackbarUtils` and `AuthController` to display real HTTP error messages thrown from the backend.
  - **Backend Bug Fix:** Fixed a `500 Internal Server Error` during password changes caused by an ES Module `__dirname` reference error in the email `templateEngine.ts`.
- *Commit references: `fa16425`, `2b02ed6`*

## 11. UI Polish & Typography Fixes
- **Fixes:**
  - Resolved `ListTile background color or ink splashes may be invisible` warning by wrapping elements in `Material` widgets across Profile and Bottom Sheets.
  - Fixed typography mapping to use correctly defined text styles in the design system (`h3` undefined issue).
# Location Map Picker & Coordinates Implementation Complete

I have successfully updated both the backend and frontend to support choosing a location from a map using OpenStreetMap and GPS coordinates, while maintaining fallback support for Google Maps links.

## Backend Changes

- **Schema Update:** `googleMapsUrl` is now **optional** in the `BranchSchema` within `listing.model.ts`. 
- **Normalization Logic:** Updated `normalizeListingLocation` in `listingLocation.ts` so that it directly accepts a `coordinates` payload (a GeoJSON Point) if provided by the frontend. If coordinates are missing, it falls back to parsing the `googleMapsUrl`.

## Frontend Changes

- **Packages Added:** Installed `flutter_map` (for rendering OpenStreetMap), `latlong2`, and `geocoding` (for reverse geocoding to fill address fields).
- **Models Updated:** `ListingEntity` and `ListingModel` now support parsing and serializing `lat` and `lng` for both locations and branches.
- **Form State:** Added `lat` and `lng` fields to the `AddListingFormState` and ensured they are sent in the payload during submission in `AddListingFormNotifier`.
- **Map Picker UI:** 
  - Created a new reusable `MapLocationPicker` widget (`core/widgets/map_location_picker.dart`) that opens a full-screen map centered on Riyadh by default.
  - Users can tap anywhere on the map to drop a pin and click "Save".
- **Integration in Add Listing:** 
  - Added a "Select Location on Map" button in `AddListingStep2Screen`.
  - When a location is selected, the app automatically runs reverse geocoding to retrieve the address details (Street, District, City, etc.) in both Arabic and English, auto-filling the input text fields.
  - The `googleMapsUrl` validator was updated so it's no longer required if the map coordinates have been selected.

---

# Phase 2: UX Enhancements & Native Integrations

## Map Features Enhancement
- **My Location Integration:** Added `geolocator` package. The map picker now includes a floating action button that prompts for location permissions and smoothly centers the map on the user's current GPS location.
- **Place Search Integration:** Added a search bar to the map picker. It uses the `geocoding` package to search for places by name (e.g., "Riyadh", "Kingdom Tower") and instantly navigates the map pin to that location.
- **Platform Fallbacks:** Added safety checks to prevent crashes on unsupported desktop platforms (like Windows/Web) while maintaining full functionality on Android/iOS devices.

## External Maps Launcher
- **Intents & Permissions:** Configured `AndroidManifest.xml` (queries for `https` schemes) and `Info.plist` (`LSApplicationQueriesSchemes` for `comgooglemaps`) to allow the app to securely launch external maps.
- **MapsLauncher Utility:** Built a robust `MapsLauncher` utility (`maps_launcher.dart`) that automatically routes coordinates to Google Maps (on Android) or Apple Maps / Google Maps fallback (on iOS).
- **UI Integration:** Wired up the 'Directions' button in branch cards and the main 'Location' sticky button in the Listing Details screen to instantly open external map apps using the listing's coordinates or Google Maps URL.

## UI Fixes & Error Handling
- **Branch Card Overflow:** Fixed a visual overflow bug (`BOTTOM OVERFLOWED BY 12 PIXELS`) on branch cards by increasing card height and strictly truncating extremely long branch addresses with ellipsis.
- **Graceful Error Handling:** Replaced raw ugly `DioException` error texts on the Home Screen with clean, user-friendly widgets (e.g., hiding broken categories, showing a generic network error icon for featured facilities).
- **Emulator Connectivity:** Dynamically configured `ApiEndpoints.baseUrl` to route to `10.0.2.2` when running on the Android Emulator, successfully bypassing localhost connection issues.

## Verification

The system now gracefully handles map coordinates, auto-fills location inputs, seamlessly opens external map applications, and handles API errors cleanly!
