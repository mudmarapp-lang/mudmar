# Mudmar Owner App — Implementation Plan

Created: 2026-12-15. Target: a separate Flutter owner and staff application in `owner_app/`, using the current Laravel backend in `laravel-backend/`.

## Mandatory Figma fidelity and backend approval

Effective 2026-12-16, the [Owner App Figma page](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=158-3729) is the visual and interaction source of truth for **every screen and state**, including already implemented Stages 0–2. Generic Material scaffolds are not design completion.

- Inspect each matching frame, its latest design context, screenshot, and prototype interactions before implementation. Match hierarchy, copy, ThmanyahSans weights, semantic colors, spacing, radii, icons, cards, navigation, scrolling regions, and fixed bottom actions.
- Adapt the 390 × 844 reference to native safe areas, keyboard, text scaling, tablets, and English LTR without clipping or replacing the composition. Do not render Figma's mock status bar as application content.
- Reuse the Owner components, not a generic customer-app layout. Maintain live API wiring, permissions, access recovery, conflict handling, and demand-driven server pagination while applying the design.
- **Obtain the user's explicit approval before any backend edit**, including routes, validation, models, migrations, response fields, configuration, seeders, or deployment needed for a Figma flow. First document the exact missing capability and proposed change; continue independent frontend work. Existing API support may be reused without backend changes.
- Never fabricate dashboard totals, booking/payment states, organization place counts, notifications, or successful operations to imitate the design. Record unsupported portions as blocked; do not mark their visual/functional acceptance complete.
- A screen is complete only after comparison with its referenced Figma frame and verification of relevant Arabic/English states. Record frame IDs, evidence, and any approved deviations in the delivery log. Earlier Stage 0–2 completion records establish functional coverage only; visual acceptance is reopened below.

### Stage 0–2 design remediation

| Scope | Figma references | Acceptance |
| --- | --- | --- |
| Sign-in and invalid credentials | `270:5795`, `270:5840`, `270:5882` | Owner feature panel, labeled inputs, recovery/help entries, fixed sign-in dock |
| Organization selection and access recovery | `270:6980`, `270:5995`, `270:6030` | White selection rows, scoped recovery composition, preserved search and pagination |
| Shell, home, bookings, More | `159:3755`, `159:3795`, `161:4150` | Owner headers/navigation/cards; API05 dashboard and unsupported booking filters/actions require approval before backend work |
| Place catalog, overview, preview | `160:4079`, `169:4351`, `160:4107` | Organization context, place cards, saved content and management rows using real data |
| Place editor, location, amenities | `249:5210`, `249:5256`, `249:6866` | Owner field surfaces, fixed saves, real map or honest unavailable fallback |
| Hours, publication, confirmations | `249:6268`, `249:6314`, `249:6912`–`249:7142` | Owner cards/actions and confirmation states; preserve individual interval writes |
| Photo studio and upload states | `249:6544`–`249:6820`, `270:8175`–`270:8287` | Selected-photo stage, description/cover/options controls, lazy gallery, upload/error/retry |
| Organization and billing forms | `270:6067`–`270:6235` | Labeled inputs and fixed actions; legal-name/registration fields on creation are not in the existing create contract and remain approval-gated |

### Backend differences awaiting explicit approval

No backend edits are authorized by this visual remediation. The following prevent full reproduction of parts of the reference flows:

| Reference | Existing limitation | Proposed backend work requiring approval |
| --- | --- | --- |
| Home/organization/place metrics (`159:3755`, `169:4351`, `160:4107`) | No owner-scoped daily totals, collection totals, upcoming booking or request summary. Place rating/review totals already exist and are reused. | API05: add scoped dashboard summaries with Riyadh date boundaries and bounded upcoming results; do not calculate totals by downloading lists. |
| Booking filters, details and actions (`159:3795`) | Existing read is per-place and returns a limited summary. No all-place operational view, payment-state filter or owner actions. | Agree API05–13 contracts before editing backend; retain the working per-place read until approved. |
| Recovery (`270:5921`, `270:8520`) | No owner email recovery/reset endpoints. | API01: expiring single-use reset tokens and delivery with throttling/session revocation. Current recovery/help entries provide administrator guidance. |
| Organization creation (`270:6067`) | Create accepts name/contact email/contact phone, while Figma also collects legal name and registration number. Billing save supports those fields later but requires a billing address, absent from the creation frame. | Agree atomic creation and legal-profile persistence/validation before extending `POST /owner/organizations`; do not silently submit or discard unsupported fields. |

Frontend adaptations that do not require backend edits: native safe areas replace the mock status bar; existing server search/sort are preserved with expandable catalog filters; permission-gated navigation exposes implemented destinations only; the map uses the existing native integration and manual fallback when no Maps key is configured; photo metadata/order/cover operations use existing endpoints and the gallery loads subsequent pages on scroll. Unimplemented resource, team, reporting and payment destinations remain in their original stages.

## Progress tracking

All implementation work starts unchecked. Existing backend functionality does not mean an owner-app screen is complete. Check a screen only after its UI, API integration, authorization, Arabic/English layouts, and relevant verification are complete. Add completion dates and evidence to the delivery log.

| Stage | Deliverable | Status |
| --- | --- | --- |
| 0 | Scope, contracts, and application foundation | Functionally complete; Figma acceptance reopened (2026-12-16) |
| 1 | Sign-in, organization access, and navigation | Functionally complete; Figma acceptance reopened (2026-12-16) |
| 2 | Places and public content management | Functionally complete locally; Figma acceptance reopened (2026-12-16) |
| 3 | Resources, availability, and packages | Not started |
| 4 | Team members, roles, and permissions | Not started |
| 5 | Bookings, collection, and check-in | Not started |
| 6 | Reviews, dashboard, and reports | Not started |
| 7 | Account, help, and optional notifications | Not started |
| 8 | Integrated verification and release | Not started |

Delivery order: 0 → 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8. Stage 4 can start after Stage 1 when place selection is available. Account work in Stage 7 can also start after Stage 1. Operational screens must wait for their backend contracts.

## Product boundaries and conventions

- Build for organization owners and staff with organization-wide or specific-place access. Retrieve permissions from the backend; do not infer privileges from a role name.
- Use Flutter, Riverpod, GoRouter, and the Owner App Figma designs for all screens. Review reusable code from `mudmar_app/`; treat `OldApp/` as historical reference only.
- Use `https://api.mudmar.com/api/v1` as the production API base through environment configuration, with a separate local/test configuration.
- Support Arabic and English, RTL/LTR, accessible text scaling, and phone/tablet layouts.
- A physical branch is a place. A court or pitch is a resource. Package purchases and time-slot bookings have different rules.
- Display integer `_riyal` prices as SAR and use `Asia/Riyadh` for business dates, schedules, and reports.
- Current bookings use pay on arrival. Recording collection must not imply an online card charge. Online payments, refunds, payouts, and platform billing require separate scope and backend work.
- Initial owner access is provisioned through administration/team management. Organization creation is implemented for existing active organization owners and platform admins. Public owner registration, ownership transfer, and claiming a venue remain deferred.

## Backend baseline at planning time

Source of truth: `laravel-backend/routes/owner.php`, `routes/api.php`, owner controllers, and `config/owner-permissions.php`. This is the initial repository snapshot, not production verification; delivered Stage 2 extensions are recorded below.

| Capability | Current repository support | Planning implication |
| --- | --- | --- |
| Owner email/password sign-in | `POST /owner/login` | Implement against existing contract |
| Organization list, access, permission catalog | `/owner/organizations` and organization-scoped routes | Use paginated selectors and access refresh |
| Members and custom roles | Organization-scoped users/roles CRUD | Respect assignment restrictions and protected owner status |
| Places | List, detail, create, update | Includes amenities and draft/published/archived status |
| Place content | Paginated resources, packages, images, hours, amenities, reviews, bookings | Verify each response and supported filter before integration |
| Resources and schedules | Resource create/update, schedule get/put, exception list/save/delete | Build editors around actual validation rules |
| Packages | Create/update/detail and linked-resource list | Verify eligibility and activation rules |
| Images and opening hours | Upload/update/delete/order; hours create/update/delete | Implement real uploads and constrained inputs |
| Review moderation | Published/hidden status update | Owner replies need additional backend support |
| Shared account | Profile, preferences, password, logout | Verify compatibility with owner tokens before reuse |
| Operational features | Booking list exists; no owner detail/actions, payment collection, check-in, dashboard/report routes shown | Add owner-authorized contracts before building these integrations |
| Recovery, notifications, support tickets | No dedicated routes shown | Define backend work or use an agreed static/manual flow |

The presence of permission codes such as `payments.collect`, `checkins.manage`, and `reports.view` does not establish that their endpoints exist. Customer booking endpoints must not be substituted for owner operations.

## Figma audit — missing APIs and additional screens

Reviewed on 2026-12-15 against the live [Owner App design page](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=158-3729), including its backend capability notes (`273:6280`), owner additions (`270:5794`), payment callback handoff (`229:4800`), and closure flows (`249:6360`). Compared with local Laravel routes and controller behavior; production availability has not been verified.

This section extends the original scope: organization creation, invoices, payment integration, exports, notifications, support tickets, and owner replies are represented in Figma and must remain tracked even if deferred from the first release. Earlier optional/deferred labels are release sequencing proposals, not an indication that these flows are absent from the design. Unchecked API rows below remain **proposed contracts**, relative to `/api/v1`. Checked rows are implemented and verified locally; deployment is tracked separately, and no production availability is implied. `O` means `/owner/organizations/{organization}` and `P` means `O/places/{place}`.

| Done | ID / target stage | Figma screen or flow | Missing or partial backend capability / proposed contract |
| --- | --- | --- | --- |
| [ ] | API01 / 7 | Forgot/reset password, email sent, password saved (`270:5921`, `270:8520`) | Add `POST /owner/forgot-password` and `POST /owner/reset-password`; expiring single-use tokens, throttled delivery, generic request responses, password policy, and session revocation. Existing authenticated password change does not cover recovery. |
| [x] | API02 / 2 | Add organization and success (`270:6067`, `270:6198`) | Add `POST /owner/organizations` and `GET O`; define who may create, required business fields, validation, and atomic initial owner membership. Existing organization list/access routes do not create organizations. |
| [x] | API03 / 2 | Organization/billing details (`270:6235`) | Add `PATCH O` and `GET/PUT O/billing`; agree legal name, registration/tax identifiers, billing address, and who can edit them. Add explicit permissions; generic place/team permissions are insufficient. |
| [ ] | API04 / 5 | Payment methods, cash/card toggles, terminal setup (`270:6283`, `271:6446`, `217:4539`) | Add `GET/PUT O/payment-settings` and provider/device setup/status endpoints. Return supported methods, enabled state, setup requirements, and permitted actions; keep provider credentials server-side and sensitive device tokens protected. |
| [ ] | API05 / 5–6 | All-place bookings, daily totals, next booking, pending requests (`159:3755`, `159:3795`) | Add `GET O/bookings` and `GET O/dashboard`; scope to authorized places before filtering and pagination. Include search, date, booking type/status/payment state, supported sorting, aggregate totals, and bounded upcoming results. Existing `GET P/bookings` covers only a place. |
| [ ] | API06 / 5 | Booking details, paid/unpaid variants (`169:4199`, `170:4346`) | Add `GET O/bookings/{booking}` with authorized customer fields, place/resource/package, authoritative price/payment state, creator, action permissions, and bounded or separately paginated histories. |
| [ ] | API07 / 5 | Requests, request review, accepted/rejected result (`160:3991`, `160:4024`, `160:4052`) | Add paginated `GET O/booking-requests`, detail, and `POST .../{request}/accept` / `reject` with reason. Define request model/statuses, expiry, availability recheck, concurrency, and duplicate-action handling. Do not equate pending owner approval with an existing customer booking hold. |
| [ ] | API08 / 5 | Manual booking, choose slot/package, unavailable result (`159:3833`, `159:3865`, `160:3800`, `161:4125`) | Add owner-scoped availability and package eligibility/quote operations, `POST P/booking-holds`, and `POST P/bookings` (or equivalent agreed transaction). Support customer identity/contact without exposing an unbounded user directory, both slot and package rules, server pricing, hold expiry, and conflict responses. Customer booking creation operates as the signed-in customer and cannot substitute for staff creation. |
| [ ] | API09 / 5 | Reschedule action on booking details (`169:4237`) | Add owner availability lookup and `POST O/bookings/{booking}/reschedule`; agree eligible types/statuses, price differences, notifications, and cancellation policy. Atomically release/reserve capacity and reject stale availability. Add owner cancellation endpoint if included in the agreed actions. |
| [ ] | API10 / 5 | Cash/card collection, collection result (`160:3861`, `160:3889`, `186:4511`, package equivalents) | Add `POST O/bookings/{booking}/collections`, collection detail, and paginated history. Verify amount due on the server, supported method, staff identity, timestamps, and idempotency. Separate recording an external terminal payment from performing an integrated charge. |
| [ ] | API11 / 5 | SAAED PAY / NearPay, failure/retry, unknown result (`160:3915`, `169:4519`, `229:4800`) | Add payment-attempt creation, `GET O/payment-attempts/{attempt}`, and trusted provider-result verification/reconciliation. Define SDK setup and approved/failed callbacks, provider references, failure reasons, retry policy, and authenticated webhooks if supported by the selected integration. An SDK callback triggers verification; backend-confirmed payment determines booking confirmation. Reconcile an unknown result before allowing a new charge; never mark paid from a timer or client assertion. |
| [ ] | API12 / 5 | Slot/package invoice and sharing (`160:3965`, `169:4243`, `169:4566`, `170:4374`) | Add `GET O/bookings/{booking}/invoice` and authorized document/download generation. Return authoritative line items, billing snapshot, totals and tax fields only as applicable, invoice/reference identifiers, and payment state. Define receipt versus invoice behavior. Native sharing can consume a generated file; no share API is required unless server delivery is requested. |
| [ ] | API13 / 5 | QR/manual lookup and check-in variants (`183:4443`, `225:4564` onward) | Add `POST O/checkins/resolve`, `POST O/bookings/{booking}/checkins`, and paginated `GET O/checkins`. Resolve opaque QR/reference values, then validate place, payment, time/date, validity, and package eligibility. Cover period passes, session balances, date-only and timed bookings; consume sessions atomically and distinguish already-used, exhausted, expired, wrong-place, and denied results. |
| [ ] | API14 / 3 | Place closures, add/confirm closure, affected bookings (`249:6360`–`251:3765`) | Add paginated `GET/POST P/closures`, update/delete, and paginated conflict-preview endpoint. Resource exceptions already exist but do not establish a place-wide closure workflow. Define affected resources, date/time ranges, preview version, atomic conflict recheck, and explicit handling of existing bookings before applying closure. |
| [ ] | API15 / 6 | Owner reply and reply result (`161:3982`, `170:4419`) | Add `PUT P/reviews/{review}/reply` and reply fields in review responses. Define edit/delete policy, author/timestamps, validation, and `reviews.manage` enforcement. Existing moderation only changes published/hidden status. Add server-side review filters required by the UI if unsupported. |
| [ ] | API16 / 6 | Income, collections, transactions/invoices, report filters (`161:4005`, `270:6896`, `270:6937`) | Add paginated `GET O/transactions`, transaction detail, and `GET O/reports/{type}`. Apply authorized place scope, date/method/status/type filters, deterministic sorting, and server-computed totals; distinguish booked value, collection, and outstanding balances. |
| [ ] | API17 / 6 | Export PDF/CSV, preparing, ready, failed (`270:7017`–`270:7245`) | Add `POST O/exports`, `GET O/exports/{export}`, and an authorized expiring download endpoint. Preserve filters, format, access scope, job status/failure, and retry semantics; generate asynchronously for large reports. Sharing a downloaded export uses the native share sheet. |
| [ ] | API18 / 7 | Notifications, unread/read, empty/error states (`270:6436`, `270:7865`) | Add paginated `GET /owner/notifications`, read/read-all mutations, and unread count. Return typed scoped destinations and recheck access on open. Add device registration/removal and push delivery only if push is included; email delivery also needs its own backend execution. |
| [ ] | API19 / 7 | New support request, validation, ticket detail (`270:6740`, `270:6819`) | Add `POST /owner/support-tickets`, paginated list, and authorized detail; define category, subject/message, reference/status, organization scope, and attachment/reply endpoints only if required. Bundled help articles can stay local. |

### Stage 2 API extensions delivered locally (2026-12-16)

- [x] **API20:** Searchable paginated reference catalogs and `GET P/amenity-options` with selected state; versioned `PATCH P` amenity add/remove deltas preserve unloaded assignments and reject stale/mixed updates.
- [x] **API21:** `POST P/images/{image}/move` moves one photo up/down across page boundaries without fetching the entire gallery or changing the cover.
- [x] **API22:** `GET P/hours?weekday=0..6` filters before pagination; hour writes reject duplicate/overlapping intervals with validation errors.
- [x] **API02–03 implementation:** Organization create/detail/edit and billing get/save; idempotent creation creates its owner membership atomically, private billing stays out of organization lists, and explicit permissions/all-place scope are enforced. New permissions: `organizations.manage`, `billing.view`, `billing.manage`.

These changes passed local tests and were deployed with the new backend migration on 2026-12-16. The original audit above records the initially missing capabilities; final implemented schemas and limits are in [API contracts](docs/api-contracts.md#stage-2-place-and-organization-writes-implemented-locally). Later API01 and API04–19 remain unchecked.

### Existing support and local behavior — avoid unnecessary APIs

- `PUT /profile/preferences` already accepts `email_notifications` and `app_notifications`. Use it for the Figma channel switches (`270:6475`, `277:6566`, `277:6585`); it does not provide an inbox or actual delivery infrastructure. Extra categories require a separate contract change.
- Language selection (`270:6557`, `270:6594`) can persist locally and send `Accept-Language`; no language-setting endpoint is required by the current design.
- Existing `PUT /profile/password` revokes all user tokens after success. The owner app must clear its session and return to sign-in; recovery remains API01.
- Sign-in, logout, organization selection, roles, members, place/resource/package CRUD, resource schedule/exceptions, image uploads/order/cover, and place hours already have routes. Some Figma role sections still say “future”; current backend code takes precedence for capability status.
- Image crop/rotation, upload progress, camera/location permission states, native share sheets, and standard loading/empty/error screens are client behavior. Persist edited image bytes through the existing image upload/update API. Reordering does not change cover status; update `is_cover` explicitly.
- Google Places search/map selection needs a client integration or an explicitly chosen proxy; saving address/coordinates is already supported. Do not invent a missing Mudmar geocoding API without choosing that architecture.

### Additional Figma screen checklist

These IDs supplement the original screen inventory and keep the newly discovered flows visible in progress tracking.

- [x] **F01 / Stage 2:** Organization creation, validation, success, organization details, and billing editor — API02–03.
- [ ] **F02 / Stage 3:** Place closure list, editor, confirmation, affected-booking preview, and conflict correction — API14.
- [ ] **F03 / Stage 5:** Pending requests list/detail, accept success, reject reason, and reject success — API07.
- [ ] **F04 / Stage 5:** Manual booking customer/place/type entry, slot selection, package selection, review, conflict recovery, and confirmation — API08.
- [ ] **F05 / Stage 5:** Reschedule selection/review/result — API09; Figma currently exposes the entry action, so complete its detailed interaction during implementation.
- [ ] **F06 / Stage 5:** Slot and package cash/card collection variants, method settings, and device setup — API04, API10.
- [ ] **F07 / Stage 5:** Slot and package SAAED PAY setup, provider payment sheet, approved/failed/retry, and unresolved-result recovery — API11.
- [ ] **F08 / Stage 5:** Slot/package invoice detail and native invoice sharing — API12.
- [ ] **F09 / Stage 5:** Check-in review/success/blocked for period, session-count, date-only, and timed entitlements, including last-session exhaustion — API13.
- [ ] **F10 / Stage 6:** Transaction/invoice list/detail, report filters, PDF/CSV export selection, progress, ready/download/share, and failure/retry — API16–17.
- [ ] **F11 / Stage 7:** Notification inbox/read navigation and channel-switch variants — API18 plus existing preferences API.
- [ ] **F12 / Stage 7:** Help articles, new ticket form/validation, ticket confirmation/detail — API19 and local articles.

### API delivery gates

- [ ] Obtain explicit user approval for the concrete backend changes before editing backend files or deploying them.

- [ ] Agree final request/response schemas, route naming, permissions, state transitions, and error codes for API01–19 before implementation; define new permission codes where the existing catalog has no suitable capability.
- [ ] Add migrations, policies/services, routes, and focused feature tests for each API item; check its row only after the backend contract and tests are complete.
- [ ] Every collection, including conflicts, histories, selectors, tickets, and exports if listed, uses bounded validated pagination with metadata. Date-window chart/summary endpoints must enforce bounded ranges/bucket counts.
- [ ] Verify organization/place isolation, permission revocation, validation, retries/idempotency, concurrency, and monetary reconciliation for the applicable APIs.
- [ ] Integrate the corresponding Flutter screens and update both their checkboxes and the delivery log; backend completion alone does not complete a screen.

## Stage 0 — Scope and foundation

- [x] Record working launch platforms, app name/bundle identifiers, and delivery scope in [README.md](README.md): Android/iOS, Mudmar Owner, `com.mudmar.owner`, existing-API management first, operations after backend dependencies. Final store branding/signing remains Stage 8.
- [x] Bootstrap the Flutter project in this folder while preserving this document.
- [x] Establish feature folders: `lib/app`, `lib/core`, `lib/features`, `lib/l10n`, plus `test` and `integration_test`.
- [x] Configure themes, localization, routing, state management, API client, and environment selection.
- [x] Add secure token storage, session restoration, logout cleanup, and redacted diagnostics.
- [x] Define typed models and repositories for access, organizations, places, resources, packages, bookings, members, and roles.
- [x] Document response shapes, errors, allowed actions, pagination metadata, filters, and sorting for every integrated endpoint.
- [x] Implement reusable paginated lists, paginated selection sheets, form validation, confirmations, and loading/empty/error states.
- [x] Define missing backend work with acceptance criteria before dependent screens begin.

Exit gate passed: Arabic/English startup and native secure storage verified on an iOS simulator; mock test API integration and shared controls verified by automated tests. Existing-API contracts are documented in [docs/api-contracts.md](docs/api-contracts.md). Missing API01–19 remain implementation dependencies. Android build verification is recorded in the delivery log below.

## Stage 1 — Authentication, access, and app shell

- [x] **A01 Splash/session restore:** restore credentials, validate session, fetch accessible organizations, and handle expiry without navigation loops.
- [x] **A02 Owner/staff sign-in:** email/password, visibility toggle, field validation, submitting state, invalid credentials, and throttling feedback.
- [x] **A03 Organization selector:** paginated searchable organizations; auto-select a single result; remember selection only while access remains valid.
- [x] **A04 No access/account inactive:** explain unavailable access, offer retry, contact guidance, and sign-out.
- [x] **A05 App shell:** proposed tabs Home, Places, Bookings, More; hide unavailable destinations and guard direct routes.
- [x] **A06 Organization/place switcher:** searchable paginated choices; clear scoped caches and reload access when context changes.
- [x] **A07 Access denied/session expired:** dedicated recovery states for revoked permissions, inactive membership, and expired credentials.
- [x] Refresh access on session restore, context switch, foreground resume, and relevant authorization failures. Enforce all authorization on the server as well.

Exit gate passed: owner and restricted-staff flows use server-validated organization/place scope, permission-aware tabs, and guarded direct routes. Verified with 38 Flutter unit/widget tests, a native iPhone simulator flow, Android debug compilation, and the existing Laravel owner authorization suite (15 tests, 106 assertions) against an isolated disposable PostgreSQL database.

Stage boundary: Home provides permitted quick actions; Places and Bookings provide initial read-only lists. Full place management and operational booking features remain in Stages 2 and 5. Booking navigation requests only the selected place; staff without `places.view` receive guidance to request place-selection access. No missing API01–19 item is marked implemented by this stage.

## Stage 2 — Places and public content

Requires `places.view` to read and `places.manage` to change content, subject to backend rules.

- [x] **P01 My places:** infinite scroll, search, status filter, deterministic backend sorting, refresh, and no assigned places state.
- [x] **P02 Place overview:** current status, stored rating/count, content summary, and permission-aware links to management screens.
- [x] **P03 Create place / basic details:** name, descriptions, category, and validated contact fields supported by the API; save a draft and retain its ID.
- [x] **P04 Edit place / basic details:** load current values, validate updates, protect unsaved changes, and surface conflicts.
- [x] **P05 Location editor:** address search/map pin, coordinates, city/address inputs, and location permission fallback.
- [x] **P06 Amenities selector:** paginated searchable catalog with persistent selected IDs; save through the place contract.
- [x] **P07 Opening hours:** weekday intervals, create/edit/delete, closed days, and server validation. Keep place hours distinct from resource availability.
- [x] **P08 Photo manager:** paginated gallery, upload progress/retry, cover selection, alt text, deletion confirmation, and ordering within API constraints.
- [x] **P09 Place preview:** show saved customer-visible content and clearly indicate draft/archived status.
- [x] **P10 Publication/status confirmation:** draft, publish, or archive with validation, confirmation, and refresh of dependent views.
- [x] Verify reference-data endpoints and upload limits; avoid collecting every page just to render an editor or reorder the gallery.

Exit gate passed locally: an owner can create a draft, edit content/location, change amenities, hours, photos, and status, preview saved content, and manage organization/billing details. Scoped authorization remains server-enforced. Validation: 54 Flutter unit/widget tests, native iPhone Stage 1 and Stage 2 flows, Android debug build, and 29 Laravel owner tests / 263 assertions.

Production deployment completed on 2026-12-16: Stage 2 backend code and `2026_12_16_001354_add_owner_business_fields_to_organizations_table.php` are live. Map tiles require restricted native Maps SDK keys; platform geocoding and manual address/coordinate fallback are implemented. Native device GPS/camera and live map acceptance remain Stage 8 checks.

## Stage 3 — Resources, availability, and packages

- [ ] **R01 Resource list:** paginated courts/pitches with supported search and active-state filters; gate by `resources.view`.
- [ ] **R02 Resource details:** resource configuration and links to schedule/exceptions, including inactive state.
- [ ] **R03 Create/edit resource:** name, supported slot intervals, activation, and backend validation; gate writes by `resources.manage`.
- [ ] **R04 Weekly schedule editor:** day/time windows and pricing fields from the confirmed contract; validate overlaps and supported boundaries.
- [ ] **R05 Date exceptions list:** paginated exceptional closures and overrides with date filtering where supported.
- [ ] **R06 Create/edit exception:** date, closure/override fields, save/delete confirmation, and conflicting-booking feedback.
- [ ] **R07 Availability preview:** bounded date/resource view, Riyadh timezone, bookable/unavailable states; verify owner-safe access for draft/inactive resources.
- [ ] **K01 Package list:** paginated packages with supported search/active filters; gate by `packages.view`.
- [ ] **K02 Package details:** price, validity, rules, and paginated linked resources.
- [ ] **K03 Create/edit package:** fields supported by the current API, integer SAR price, eligibility, activation, and validation; gate by `packages.manage`.
- [ ] **K04 Package resource selector:** paginated choices preserving selected IDs; prevent cross-place assignment.
- [ ] Define safe behavior for resource/package deactivation when bookings already exist. Add contracts for any missing preview/filter operation.

Exit gate: resource schedules, exceptions, and packages save correctly and produce expected customer availability.

## Stage 4 — Team and access control

Organization-wide management is subject to backend authorization. Never allow a user to grant permissions beyond their own grantable access.

- [ ] **T01 Team list:** paginated search and supported membership filters; gate by `users.view`.
- [ ] **T02 Member details:** identity, active state, roles, and assigned-place scope.
- [ ] **T03 Add member:** follow existing-user/new-user backend rules; no invitation-email claim until an invitation service exists.
- [ ] **T04 Edit member access:** roles, all/specific places, activation/deactivation, and removal confirmation; gate by `users.manage`.
- [ ] **T05 Member place selector:** paginated places, preserve selections across pages, and prevent unauthorized scope expansion.
- [ ] **T06 Role list:** paginated roles with system/custom distinction; gate by `roles.view`.
- [ ] **T07 Role details:** permission summary and protected-role restrictions.
- [ ] **T08 Create/edit role:** paginated permission picker, validation, and protected-owner handling; gate by `roles.manage`.
- [ ] **T09 Delete role confirmation:** show assignment constraints and backend errors without optimistic privilege changes.
- [ ] Verify self-lockout rules, protected owner restrictions, cross-organization IDs, and revoked-access behavior.

Exit gate: owner can configure scoped staff and custom roles, and server tests demonstrate isolation and privilege protection.

## Stage 5 — Bookings, payment collection, and check-in

Backend prerequisite: define owner booking details/actions, allowed state transitions, payment records/collection, check-in validation, and any cross-place listing. Require scoped authorization, atomic writes, duplicate-operation protection, and audit records. Never calculate operational totals by downloading all bookings.

- [ ] **B01 Booking list:** paginated search and date/place/resource/type/status filters; preserve filters on subsequent requests; gate by `bookings.view`.
- [ ] **B02 Booking calendar:** bounded day/week queries, lazy loading, resource filtering, and a list alternative; add a backend range contract if needed.
- [ ] **B03 Booking details:** slot/package information, permitted customer information, reference, status, amount due, payment/check-in history, and server-provided allowed actions.
- [ ] **B04 Booking action confirmation:** only agreed owner transitions, such as cancellation; show consequences and refresh booking/availability; gate by `bookings.manage`.
- [ ] **B05 Payment history:** paginated scoped records with amount/method/status/date filters; gate by `payments.view`.
- [ ] **B06 Record collection:** booking, outstanding amount, agreed method, confirmation, duplicate-submit protection, and authoritative result; gate by `payments.collect`.
- [ ] **B07 Collection receipt/details:** saved collection reference, amount, time, and staff identity from the server.
- [ ] **B08 Check-in scanner/manual entry:** camera permission fallback, agreed QR/reference format, and server validation; gate by `checkins.manage`.
- [ ] **B09 Check-in result:** valid, already used, expired, cancelled, wrong place, unpaid, or denied as defined by policy; never trust QR contents alone.
- [ ] **B10 Check-in history:** paginated records with place/date filters and permitted customer data.
- [ ] Decide payment-before-entry rules, package usage limits, cancellation policy, and whether walk-in booking belongs in a later release.

Exit gate: staff can inspect bookings, record pay-on-arrival collection, and check customers in without duplicate effects or access leakage.

## Stage 6 — Reviews, home dashboard, and reports

- [ ] **V01 Reviews list:** paginated place reviews, supported status/rating/date filters, stored totals, and `reviews.view` access.
- [ ] **V02 Review details/moderation:** display review and publish/hide confirmation using existing status updates; gate by `reviews.manage`.
- [ ] **V03 Owner reply editor — optional:** add backend reply storage, permissions, validation, and edit policy before enabling.
- [ ] **D01 Home dashboard:** selected organization/place, today's work, upcoming bookings, and permitted quick actions. Use placeholders only during development.
- [ ] **D02 Reports overview:** scoped date/place filters and server-computed metrics; gate by `reports.view`.
- [ ] **D03 Booking/occupancy report:** agreed definitions, bounded chart buckets, and paginated drill-down.
- [ ] **D04 Collection report:** distinguish booked value, collected cash, and unpaid balances; paginated drill-down and clear SAR units.
- [ ] **D05 Package/check-in report:** agreed usage and attendance metrics with paginated drill-down.
- [ ] Add summary/report endpoints and metric definitions, including timezone, cancelled bookings, unpaid bookings, and permissions. Preserve stored place rating totals; do not aggregate reviews per catalog request.
- [ ] Defer exports unless required; if included, define authorized asynchronous generation, expiry, and download behavior.

Exit gate: dashboard/report figures reconcile with test fixtures and obey the same place scope as operational lists.

## Stage 7 — Account, settings, help, and optional communications

- [ ] **S01 More/account hub:** profile, organization context, team, roles, reports, settings, and help according to permissions.
- [ ] **S02 Profile / edit profile:** display and update fields permitted by the shared API with owner-token verification.
- [ ] **S03 Change password:** current/new password validation and agreed session behavior after changes.
- [ ] **S04 Preferences:** Arabic/English, supported appearance options, local persistence, and supported server preferences.
- [ ] **S05 About/legal:** app version, privacy policy, terms, and approved links/content.
- [ ] **S06 Help/contact:** approved FAQ and contact route; add ticket APIs only if in-app tickets are agreed.
- [ ] **S07 Sign-out confirmation:** revoke token where supported and clear all organization/place/session caches.
- [ ] **S08 Password recovery — backend dependency:** agree identity verification and reset delivery; implement request/reset/success screens after secure contracts exist. Until then, provide approved recovery contact guidance.
- [ ] **N01 Notifications inbox — optional:** paginated notifications and unread/read state after backend support exists.
- [ ] **N02 Notification details — optional:** scoped deep links that recheck access before opening bookings or places.
- [ ] **N03 Notification preferences — optional:** supported categories and push permission/device-token lifecycle after backend support exists.

Exit gate: account actions work with owner sessions, all text is localized, and deferred features are absent from release navigation.

## Complete Figma screen reference inventory

Audited against the live Owner App page on **2026-12-16**: **231 screen/state frames**, each linked below and assigned to an implementation scope. Repeated designs and alternate states are retained as separate references. This is documentation coverage, not implementation or visual acceptance; existing functional checkmarks remain subject to the Figma acceptance gate above. Figma's “Planned / backend missing” frame names are historical design labels; use this document's API status and delivery log for implementation status.

The inventory includes the appointment/package provider payment sheets and all review/success/blocked check-in variants. Shared validation, save failure and success frames apply to every relevant form. Screen IDs such as P05 or F09 refer to the staged checklists in this file.

### 01 — الرئيسية والحجوزات

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [01 / يومك في مضمار](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=159-3755) · `159:3755` | D01 / Stage 6 |
| [02 / الحجوزات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=159-3795) · `159:3795` | B01 / Stage 5 |
| [25 / تفاصيل الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4199) · `169:4199` | B03 / Stage 5 |
| [39 / تفاصيل الحجز — غير مدفوع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=170-4346) · `170:4346` | B03 / Stage 5 |
| [40 / تم تسجيل الوصول](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=170-4440) · `170:4440` | B09 / Stage 5 |
| [50 / تحصيل مبلغ الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=186-4511) · `186:4511` | B06 / Stage 5 |

### 02 — طلبات الحجز

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [12 / طلبات الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3991) · `160:3991` | F03 / Stage 5 |
| [13 / مراجعة طلب الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-4024) · `160:4024` | F03 / Stage 5 |
| [27 / تم قبول الطلب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4283) · `169:4283` | F03 / Stage 5 |
| [14 / رفض الطلب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-4052) · `160:4052` | F03 / Stage 5 |
| [30 / تم رفض الطلب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4396) · `169:4396` | F03 / Stage 5 |

### 03 — إنشاء حجز يدوي

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [03 / حجز يدوي جديد](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=159-3833) · `159:3833` | F04 / Stage 5 |
| [04 / اختر الموعد](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=159-3865) · `159:3865` | F04 / Stage 5 |
| [05 / اختر الباقة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3800) · `160:3800` | F04 / Stage 5 |
| [23 / الفترة لم تعد متاحة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-4125) · `161:4125` | F04 / Stage 5 |

### 04 — المواعيد: الدفع والتأكيد

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [06 / المراجعة والدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3831) · `160:3831` | F04, F06 / Stage 5 |
| [07 / الدفع النقدي](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3861) · `160:3861` | F06–F07 / Stage 5 |
| [08 / الدفع بالبطاقة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3889) · `160:3889` | F06–F07 / Stage 5 |
| [09 / الدفع عبر SAAED PAY](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3915) · `160:3915` | F07 / Stage 5 |
| [22 / لم يكتمل الدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-4100) · `161:4100` | F06–F07 / Stage 5 |
| [10 / تم تأكيد الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3939) · `160:3939` | F04, F06 / Stage 5 |
| [32 / إعداد SAAED PAY](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=217-4539) · `217:4539` | F07 / Stage 5 |
| [33 / نتيجة SAAED PAY غير مؤكدة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=217-4567) · `217:4567` | F07 / Stage 5 |
| [SAAED PAY / appointment / Payment bottom sheet](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=229-4851) · `229:4851` | F07 / Stage 5 |

### 05 — الباقات: الدفع والتأكيد

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [32 / باقة — المراجعة والدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4446) · `169:4446` | F04, F06 / Stage 5 |
| [33 / باقة — الدفع النقدي](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4473) · `169:4473` | F06–F07 / Stage 5 |
| [34 / باقة — الدفع بالبطاقة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4497) · `169:4497` | F06–F07 / Stage 5 |
| [35 / باقة — الدفع عبر SAAED PAY](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4519) · `169:4519` | F07 / Stage 5 |
| [42 / باقة — تعذّر الدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=170-4397) · `170:4397` | F06–F07 / Stage 5 |
| [36 / باقة — تم تأكيد الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4541) · `169:4541` | F04, F06 / Stage 5 |
| [43 / باقة — إعداد SAAED PAY](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=217-4608) · `217:4608` | F07 / Stage 5 |
| [44 / باقة — نتيجة SAAED PAY غير مؤكدة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=217-4630) · `217:4630` | F07 / Stage 5 |
| [SAAED PAY / package / Payment bottom sheet](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=229-4802) · `229:4802` | F07 / Stage 5 |

### 06 — الفواتير والمشاركة

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [11 / الفاتورة والمشاركة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-3965) · `160:3965` | F08 / Stage 5 |
| [26 / مشاركة الفاتورة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4243) · `169:4243` | F08 / Stage 5 |
| [37 / باقة — الفاتورة والمشاركة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4566) · `169:4566` | F08 / Stage 5 |
| [41 / باقة — مشاركة الفاتورة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=170-4374) · `170:4374` | F08 / Stage 5 |

### 07 — المنشآت والأماكن

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [15 / المنشآت والأماكن](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-4079) · `160:4079` | P01, F01 / Stage 2 |
| [29 / مضمار الرياضية](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4351) · `169:4351` | F01, D01 / Stages 2, 6 |
| [16 / ملاعب الياسمين](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=160-4107) · `160:4107` | P02, P09 / Stage 2 |
| [28 / حجوزات الياسمين](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4316) · `169:4316` | B01 / Stage 5 |
| [20 / التوفر وساعات العمل](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-4036) · `161:4036` | P07, R04, R07 / Stages 2–3 |

### 08 — التقييمات والردود

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [17 / التقييمات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-3952) · `161:3952` | V01 / Stage 6 |
| [43 / الرد على تقييم سارة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=170-4419) · `170:4419` | V02–V03 / Stage 6 |
| [18 / الرد على التقييم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-3982) · `161:3982` | V02–V03 / Stage 6 |

### 09 — التقارير والإدارة

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [19 / الدخل والتحصيل](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-4005) · `161:4005` | D04, F10 / Stage 6 |
| [21 / الفريق والصلاحيات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-4069) · `161:4069` | T01 / Stage 4 |
| [24 / المزيد](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=161-4150) · `161:4150` | S01 / Stage 7 |

### 11 — مسح رمز الحجز وتسجيل الوصول

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [44 / مسح رمز الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=183-4445) · `183:4445` | B08–B09 / Stage 5 |
| [45 / تم العثور على الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=183-4473) · `183:4473` | B08–B09 / Stage 5 |
| [46 / الوصول مسجّل مسبقاً](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=183-4516) · `183:4516` | B08–B09 / Stage 5 |
| [47 / تعذّر التحقق من الرمز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=183-4548) · `183:4548` | B08–B09 / Stage 5 |
| [48 / السماح باستخدام الكاميرا](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=183-4572) · `183:4572` | B08–B09 / Stage 5 |
| [49 / البحث عن حجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=183-4599) · `183:4599` | B08–B09 / Stage 5 |
| [Check-in / اشتراك لمدة محددة / period_review](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4564) · `225:4564` | F09 / Stage 5 |
| [Check-in / اشتراك لمدة محددة / period_success](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4625) · `225:4625` | F09 / Stage 5 |
| [Check-in / اشتراك لمدة محددة / period_blocked](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4687) · `225:4687` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_review](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4751) · `225:4751` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_success](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4812) · `225:4812` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_blocked](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4874) · `225:4874` | F09 / Stage 5 |
| [Check-in / حجز بتاريخ محدد / date_review](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4938) · `225:4938` | F09 / Stage 5 |
| [Check-in / حجز بتاريخ محدد / date_success](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-4999) · `225:4999` | F09 / Stage 5 |
| [Check-in / حجز بتاريخ محدد / date_blocked](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5061) · `225:5061` | F09 / Stage 5 |
| [Check-in / حجز بتاريخ ووقت / timed_review](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5125) · `225:5125` | F09 / Stage 5 |
| [Check-in / حجز بتاريخ ووقت / timed_success](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5186) · `225:5186` | F09 / Stage 5 |
| [Check-in / حجز بتاريخ ووقت / timed_blocked](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5248) · `225:5248` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_review2](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5312) · `225:5312` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_success1](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5370) · `225:5370` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_review1](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5429) · `225:5429` | F09 / Stage 5 |
| [Check-in / باقة جلسات / sessions_success0](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=225-5487) · `225:5487` | F09 / Stage 5 |

### SAAED PAY / Callback contract and exceptional recovery

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [SAAED PAY / Exceptional unresolved-result check](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4591) · `169:4591` | F07 / Stage 5 |
| [SAAED PAY / Exceptional unresolved-result check](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=169-4420) · `169:4420` | F07 / Stage 5 |

### مخطط مستقبلي · أدوار مخصصة ونطاق الأماكن / الفريق / الأدوار والمستخدمون ونطاق الأماكن

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [Access / الأدوار والصلاحيات / roles](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-4821) · `230:4821` | T06–T08 / Stage 4 |
| [Access / تعديل الدور / roleEditor](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-4858) · `230:4858` | T06–T08 / Stage 4 |
| [Access / تعديل المستخدم / specific](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-4895) · `230:4895` | T01–T04 / Stage 4 |
| [Access / تعديل المستخدم / all](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-4932) · `230:4932` | T01–T04 / Stage 4 |
| [Access / تعيين الأدوار / rolePicker](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-4969) · `230:4969` | T08, T10 / Stage 4 |
| [Access / تحديد الأماكن / places](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-5006) · `230:5006` | T05 / Stage 4 |
| [Access / إضافة مستخدم / invite](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=230-5043) · `230:5043` | T01–T04 / Stage 4 |
| [Access / إضافة دور / newRole](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3739) · `231:3739` | T06–T08 / Stage 4 |
| [Access / تعديل الدور / ownerRole](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3775) · `231:3775` | T06–T08 / Stage 4 |
| [Access / تعديل الدور / receptionRole](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3810) · `231:3810` | T06–T08 / Stage 4 |
| [Access / تعديل المستخدم / receptionUser](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3868) · `231:3868` | T01–T04 / Stage 4 |
| [Access / إضافة مستخدم / inviteAll](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3912) · `231:3912` | T01–T04 / Stage 4 |
| [Access / تعيين الأدوار / inviteRoles](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3947) · `231:3947` | T08, T10 / Stage 4 |
| [Access / تحديد الأماكن / invitePlaces](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=231-3982) · `231:3982` | T05 / Stage 4 |

### مخطط مستقبلي · أدوار مخصصة ونطاق الأماكن / إدارة الأدوار والمستخدمين / CRUD كامل

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [CRUD / تفاصيل الدور / managerDetail](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-4996) · `235:4996` | T07 / Stage 4 |
| [CRUD / تفاصيل الدور / receptionDetail](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5033) · `235:5033` | T07 / Stage 4 |
| [CRUD / تفاصيل الدور / ownerDetail](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5070) · `235:5070` | T07 / Stage 4 |
| [CRUD / تفاصيل المستخدم / userDetail](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5107) · `235:5107` | T02, T04 / Stage 4 |
| [CRUD / حذف الدور / deleteRole](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5144) · `235:5144` | T09 / Stage 4 |
| [CRUD / حذف المستخدم / deleteUser](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5181) · `235:5181` | T02, T04 / Stage 4 |
| [CRUD / الأدوار والصلاحيات / rolesAfterDelete](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5218) · `235:5218` | T06–T08 / Stage 4 |
| [CRUD / المستخدمون / usersAfterDelete](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=235-5255) · `235:5255` | T01–T04 / Stage 4 |
| [CRUD / الأدوار / إنشاء دور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=236-3739) · `236:3739` | T06–T08 / Stage 4 |
| [CRUD / الأدوار / تعديل دور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=236-3775) · `236:3775` | T06–T08 / Stage 4 |
| [CRUD / المستخدمون / إنشاء مستخدم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=236-3811) · `236:3811` | T01–T04 / Stage 4 |
| [CRUD / المستخدمون / تعديل مستخدم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=236-3851) · `236:3851` | T01–T04 / Stage 4 |
| [CRUD / الأدوار / القائمة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=236-3891) · `236:3891` | T06–T08 / Stage 4 |
| [CRUD / المستخدمون / القائمة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=236-3927) · `236:3927` | T01–T04 / Stage 4 |

### ملاعب الياسمين / إدارة المكان كاملة

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [Place / placeEdit / تعديل المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5210) · `249:5210` | P04 / Stage 2 |
| [Place / map / موقع المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5256) · `249:5256` | P05 / Stage 2 |
| [Place / types / أنواع الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5302) · `249:5302` | R08 / Stage 3 |
| [Place / typesSelected / اختيار أنواع الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5348) · `249:5348` | R08 / Stage 3 |
| [Place / resources / الملاعب والمرافق](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5394) · `249:5394` | R01 / Stage 3 |
| [Place / resourceDetail / تفاصيل الملعب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5440) · `249:5440` | R02 / Stage 3 |
| [Place / resourceNew / إضافة ملعب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5486) · `249:5486` | R03 / Stage 3 |
| [Place / resourceEdit / تعديل الملعب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5532) · `249:5532` | R03 / Stage 3 |
| [Place / resourceDisable / تعطيل الملعب](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5578) · `249:5578` | R09 / Stage 3 |
| [Place / availability / الإتاحة الأسبوعية](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5624) · `249:5624` | R04 / Stage 3 |
| [Place / slotPricing / المدد والأسعار](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5670) · `249:5670` | R10 / Stage 3 |
| [Place / exceptions / استثناءات الإتاحة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5716) · `249:5716` | R05 / Stage 3 |
| [Place / exceptionEdit / تعديل استثناء](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5762) · `249:5762` | R06 / Stage 3 |
| [Place / packages / الباقات والأسعار](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5808) · `249:5808` | K01 / Stage 3 |
| [Place / packageType / نوع الباقة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5854) · `249:5854` | K05 / Stage 3 |
| [Place / periodDetail / تفاصيل الاشتراك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5900) · `249:5900` | K02, K05 / Stage 3 |
| [Place / sessionDetail / تفاصيل باقة الجلسات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5946) · `249:5946` | K02, K05 / Stage 3 |
| [Place / periodNew / إضافة اشتراك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5992) · `249:5992` | K03, K05 / Stage 3 |
| [Place / periodEdit / تعديل الاشتراك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6038) · `249:6038` | K03, K05 / Stage 3 |
| [Place / sessionNew / إضافة باقة جلسات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6084) · `249:6084` | K03, K05 / Stage 3 |
| [Place / sessionEdit / تعديل باقة جلسات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6130) · `249:6130` | K03, K05 / Stage 3 |
| [Place / packageDisable / تعطيل الاشتراك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6176) · `249:6176` | K06 / Stage 3 |
| [Place / sessionDisable / تعطيل باقة الجلسات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6222) · `249:6222` | K06 / Stage 3 |
| [Place / hours / ساعات العمل](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6268) · `249:6268` | P07 / Stage 2 |
| [Place / hoursDay / فترات العمل اليومية](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6314) · `249:6314` | P07 / Stage 2 |
| [Place / photos / صور المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6544) · `249:6544` | P08 / Stage 2 |
| [Place / photoUpload / رفع الصور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6590) · `249:6590` | P08 / Stage 2 |
| [Place / photoSelected / مراجعة الصور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6636) · `249:6636` | P08 / Stage 2 |
| [Place / photoOptions / خيارات الصورة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6682) · `249:6682` | P08 / Stage 2 |
| [Place / photoCover / الصورة الرئيسية](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6728) · `249:6728` | P08 / Stage 2 |
| [Place / photoOrder / ترتيب الصور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6774) · `249:6774` | P08 / Stage 2 |
| [Place / photoDelete / حذف الصورة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6820) · `249:6820` | P08 / Stage 2 |
| [Place / description / معلومات المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6866) · `249:6866` | P04, P06 / Stage 2 |
| [Place / status / حالة نشر المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6912) · `249:6912` | P10 / Stage 2 |
| [Place / publish / نشر المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6958) · `249:6958` | P10 / Stage 2 |
| [Place / unpublish / إلغاء نشر المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7004) · `249:7004` | P10 / Stage 2 |
| [Place / tempClose / أرشفة المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7050) · `249:7050` | P10 / Stage 2 |
| [Place / statusSaved / تم تحديث الحالة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7096) · `249:7096` | P10 / Stage 2 |
| [Place / saved / تم حفظ التغييرات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7142) · `249:7142` | P04 / Stage 2 |
| [Place / placeUsers / فريق المنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7188) · `249:7188` | T11 / Stage 4 |
| [Place / userDetail / صلاحيات مستخدم المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7234) · `249:7234` | T11 / Stage 4 |
| [Place / userEdit / تعديل عضوية المنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7280) · `249:7280` | T11 / Stage 4 |
| [Place / userRoles / دور المستخدم بالمنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7326) · `249:7326` | T11 / Stage 4 |
| [Place / userNew / ربط مستخدم بالمنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7372) · `249:7372` | T11 / Stage 4 |
| [Place / placeReviews / تقييمات المكان](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7418) · `249:7418` | V01 / Stage 6 |
| [Place / reviewReply / مراجعة التقييم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-7464) · `249:7464` | V02–V03 / Stage 6 |
| [Place / Google Places autocomplete results](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=256-5787) · `256:5787` | P05 / Stage 2 |
| [Place / Google Maps marker moved](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=256-5808) · `256:5808` | P05 / Stage 2 |
| [Place / Google Maps unavailable](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=256-5829) · `256:5829` | P05 / Stage 2 |
| [Place / Eligible package resources](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=256-5904) · `256:5904` | K04 / Stage 3 |
| [Place / Exception available hours](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=257-3739) · `257:3739` | R06 / Stage 3 |

### مخطط مستقبلي / يحتاج دعماً إضافياً في الخلفية

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [Planned / Place / closures / الإغلاقات والعطلات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6360) · `249:6360` | F02 / Stage 3 |
| [Planned / Place / closureNew / إضافة إغلاق](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6406) · `249:6406` | F02 / Stage 3 |
| [Planned / Place / closureConfirm / تأكيد الإغلاق](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6452) · `249:6452` | F02 / Stage 3 |
| [Planned / Place / closureConflict / الحجوزات المتأثرة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-6498) · `249:6498` | F02 / Stage 3 |
| [Planned / Place / closureFree / تعديل الإغلاق بعد التعارض](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=251-3765) · `251:3765` | F02 / Stage 3 |

### 12 — Owner additions · audited against local Laravel 2026-12-15

| Figma screen / state (original frame name) | Implementation scope |
| --- | --- |
| [Owner / login / تسجيل دخول المالك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-5795) · `270:5795` | A02 / Stage 1 |
| [Owner / loginInvalid / تعذّر تسجيل الدخول](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-5840) · `270:5840` | A02 / Stage 1 |
| [Owner / loginReady / تسجيل دخول المالك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-5882) · `270:5882` | A02 / Stage 1 |
| [Planned · backend missing / Owner / forgot / استعادة كلمة المرور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-5921) · `270:5921` | S08 / Stage 7 |
| [Planned · backend missing / Owner / resetSent / تحقق من بريدك](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-5958) · `270:5958` | S08 / Stage 7 |
| [Owner / sessionExpired / انتهت الجلسة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-5995) · `270:5995` | A04, A07 / Stage 1 |
| [Owner / accessDenied / لا تملك صلاحية الوصول](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6030) · `270:6030` | A04, A07 / Stage 1 |
| [Planned · backend missing / Owner / organizationNew / إضافة منشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6067) · `270:6067` | F01 / Stage 2 |
| [Planned · backend missing / Owner / organizationInvalid / راجع بيانات المنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6112) · `270:6112` | F01 / Stage 2 |
| [Planned · backend missing / Owner / organizationReady / إضافة منشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6153) · `270:6153` | F01 / Stage 2 |
| [Planned · backend missing / Owner / organizationCreated / تم إنشاء المنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6198) · `270:6198` | F01 / Stage 2 |
| [Planned · backend missing / Owner / billing / بيانات المنشأة والفواتير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6235) · `270:6235` | F01 / Stage 2 |
| [Planned · backend missing / Owner / payments / طرق الدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6283) · `270:6283` | F06–F07 / Stage 5 |
| [Planned · backend missing / Owner / cashOff / طرق الدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6323) · `270:6323` | F06–F07 / Stage 5 |
| [Planned · backend missing / Owner / cardOff / طرق الدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6362) · `270:6362` | F06–F07 / Stage 5 |
| [Owner / settingsSaved / تم حفظ التغييرات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6401) · `270:6401` | Shared screen checklist / all applicable stages |
| [Planned · backend missing / Owner / notifications / الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6436) · `270:6436` | N01–N03, F11 / Stage 7 |
| [Owner / notificationSettings / تفضيلات الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6475) · `270:6475` | N01–N03, F11 / Stage 7 |
| [Owner / notificationOff / تفضيلات الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6516) · `270:6516` | N01–N03, F11 / Stage 7 |
| [Owner / language / اللغة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6557) · `270:6557` | S04 / Stage 7 |
| [Owner / languageEnglish / Language](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6594) · `270:6594` | S04 / Stage 7 |
| [Owner / support / المساعدة والدعم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6631) · `270:6631` | S06, F12 / Stage 7 |
| [Owner / helpArticle / إضافة مكان جديد](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6670) · `270:6670` | S06, F12 / Stage 7 |
| [Owner / helpPayments / متابعة المدفوعات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6705) · `270:6705` | S06, F12 / Stage 7 |
| [Planned · backend missing / Owner / supportForm / طلب دعم جديد](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6740) · `270:6740` | S06, F12 / Stage 7 |
| [Planned · backend missing / Owner / supportValidation / راجع طلب الدعم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6779) · `270:6779` | S06, F12 / Stage 7 |
| [Planned · backend missing / Owner / supportTicket / طلب الدعم](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6819) · `270:6819` | S06, F12 / Stage 7 |
| [Owner / logout / تسجيل الخروج](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6859) · `270:6859` | S07 / Stage 7 |
| [Planned · backend missing / Owner / transactions / المعاملات والفواتير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6896) · `270:6896` | F10 / Stage 6 |
| [Planned · backend missing / Owner / reportFilters / تصفية التقرير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6937) · `270:6937` | F10 / Stage 6 |
| [Owner / organizationPicker / اختيار المنشأة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-6980) · `270:6980` | A03, A06 / Stage 1 |
| [Planned · backend missing / Owner / export / تصدير تقرير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7017) · `270:7017` | F10 / Stage 6 |
| [Planned · backend missing / Owner / exportCsv / تصدير تقرير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7058) · `270:7058` | F10 / Stage 6 |
| [Planned · backend missing / Owner / exportProgress / جارٍ تجهيز التقرير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7096) · `270:7096` | F10 / Stage 6 |
| [Planned · backend missing / Owner / exportReady / التقرير جاهز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7131) · `270:7131` | F10 / Stage 6 |
| [Planned · backend missing / Owner / exportShared / مشاركة التقرير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7172) · `270:7172` | F10 / Stage 6 |
| [Planned · backend missing / Owner / exportDone / تم تجهيز المشاركة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7210) · `270:7210` | F10 / Stage 6 |
| [Planned · backend missing / Owner / exportFailed / تعذّر تجهيز التقرير](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7245) · `270:7245` | F10 / Stage 6 |
| [Owner / bookingsEmpty / الحجوزات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7280) · `270:7280` | B01 / Stage 5 |
| [Owner / bookingsLoading / الحجوزات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7317) · `270:7317` | B01 / Stage 5 |
| [Owner / bookingsError / الحجوزات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7360) · `270:7360` | B01 / Stage 5 |
| [Owner / requestsEmpty / طلبات الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7397) · `270:7397` | F03 / Stage 5 |
| [Owner / requestsLoading / طلبات الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7434) · `270:7434` | F03 / Stage 5 |
| [Owner / requestsError / طلبات الحجز](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7477) · `270:7477` | F03 / Stage 5 |
| [Owner / placesEmpty / المنشآت والأماكن](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7514) · `270:7514` | P01 / Stage 2 |
| [Owner / placesLoading / المنشآت والأماكن](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7551) · `270:7551` | P01 / Stage 2 |
| [Owner / placesError / المنشآت والأماكن](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7594) · `270:7594` | P01 / Stage 2 |
| [Owner / reviewsEmpty / التقييمات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7631) · `270:7631` | V01 / Stage 6 |
| [Owner / reviewsLoading / التقييمات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7668) · `270:7668` | V01 / Stage 6 |
| [Owner / reviewsError / التقييمات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7711) · `270:7711` | V01 / Stage 6 |
| [Planned · backend missing / Owner / transactionsEmpty / المعاملات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7748) · `270:7748` | F10 / Stage 6 |
| [Planned · backend missing / Owner / transactionsLoading / المعاملات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7785) · `270:7785` | F10 / Stage 6 |
| [Planned · backend missing / Owner / transactionsError / المعاملات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7828) · `270:7828` | F10 / Stage 6 |
| [Planned · backend missing / Owner / notificationsEmpty / الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7865) · `270:7865` | N01–N03, F11 / Stage 7 |
| [Planned · backend missing / Owner / notificationsLoading / الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7902) · `270:7902` | N01–N03, F11 / Stage 7 |
| [Planned · backend missing / Owner / notificationsError / الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7945) · `270:7945` | N01–N03, F11 / Stage 7 |
| [Owner / teamEmpty / الفريق والصلاحيات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-7982) · `270:7982` | T01 / Stage 4 |
| [Owner / teamLoading / الفريق والصلاحيات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8019) · `270:8019` | T01 / Stage 4 |
| [Owner / teamError / الفريق والصلاحيات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8062) · `270:8062` | T01 / Stage 4 |
| [Owner / formValidation / راجع المعلومات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8099) · `270:8099` | Shared screen checklist / all applicable stages |
| [Owner / saveError / تعذّر حفظ التغييرات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8140) · `270:8140` | Shared screen checklist / all applicable stages |
| [Owner / galleryEmpty / استوديو الصور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8175) · `270:8175` | P08 / Stage 2 |
| [Owner / uploadProgress / رفع الصور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8210) · `270:8210` | P08 / Stage 2 |
| [Owner / uploadFailed / تعذّر رفع الصورة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8250) · `270:8250` | P08 / Stage 2 |
| [Owner / uploadInvalid / الصورة غير مدعومة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8287) · `270:8287` | P08 / Stage 2 |
| [Planned · backend missing / Owner / resetPassword / كلمة مرور جديدة](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8520) · `270:8520` | S08 / Stage 7 |
| [Planned · backend missing / Owner / passwordSaved / تم تحديث كلمة المرور](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8560) · `270:8560` | S08 / Stage 7 |
| [Owner / photoOrderChanged](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8594) · `270:8594` | P08 / Stage 2 |
| [Owner / photoCoverOriginalSelected](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8629) · `270:8629` | P08 / Stage 2 |
| [Owner / galleryCoverUpdated](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8659) · `270:8659` | P08 / Stage 2 |
| [Owner / placesNoResults](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=270-8706) · `270:8706` | P01 / Stage 2 |
| [Planned · backend missing / Owner / paymentSetup / إعداد جهاز الدفع](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=271-6446) · `271:6446` | F06–F07 / Stage 5 |
| [Owner / galleryOrderUpdated / ترتيب محدّث، الغلاف محفوظ](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=273-6289) · `273:6289` | P08 / Stage 2 |
| [Owner / notificationEmailOff / البريد الإلكتروني متوقف](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=277-6566) · `277:6566` | N01–N03, F11 / Stage 7 |
| [Owner / notificationBothOff / إيقاف قنوات الإشعارات](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=277-6585) · `277:6585` | N01–N03, F11 / Stage 7 |

### Supporting design references

These are documentation or reusable components, not additional application screens:

| Reference | Purpose |
| --- | --- |
| [Introduction](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=159-3751) | Owner app overview |
| [Prototype review index](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=271-6222) | Navigation and review entry points |
| [NearPay callback handoff](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=229-4900) | Payment integration contract; F07 / API11 |
| [Verified code alignment](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=256-5947) | Place management contract notes |
| [Backend capability audit](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=273-6280) | Historical API gap notes |
| [Shared Owner components](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=181-4504) | Shared visual controls |
| [Place management components](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=249-5204) | Place editor controls |
| [Owner refinements](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=276-6684) | Setting rows, labeled inputs and skeletons |

### Coverage gaps made explicit by this audit

- [ ] **R08 / Stage 3 — Booking types:** implement booking-type selection and selected state; derive supported types from confirmed resource/package contracts. Document and obtain approval for any missing persistence or capability contract.
- [ ] **R09 / Stage 3 — Resource deactivation:** match the dedicated confirmation, explain existing-booking consequences, and refresh dependent availability after server confirmation.
- [ ] **R10 / Stage 3 — Duration and pricing editor:** cover the separate duration/price screen, supported intervals, SAR validation and save errors through R03–R04's confirmed contract.
- [ ] **K05 / Stage 3 — Package type and variants:** cover type choice plus distinct period-subscription and session-count details/create/edit forms, validity and usage rules; confirm which fields the backend supports before enabling them.
- [ ] **K06 / Stage 3 — Package deactivation:** separate period and session-package confirmation states, eligibility consequences and authoritative results.
- [ ] **T10 / Stage 4 — Member role picker:** cover existing/new-member role selection, preserved selections, protected roles and grantable permissions.
- [ ] **T11 / Stage 4 — Place-context team flows:** cover list, member detail, edit, role selection and linking a user from a place. Preserve organization membership semantics; do not invent place-local roles.
- [ ] **Shared state acceptance:** verify every explicitly referenced loading/empty/error, no-search-results, validation/save failure/success, map autocomplete/moved/unavailable, photo order/cover result, and notification channel combination against its inventory frame.
- [ ] **Design coverage maintenance:** add new/changed Figma frames to this inventory and map them to a stage before declaring design coverage complete. Distinguish prototype-only/native handoffs from app-owned screens.

Planned application surfaces without a dedicated frame in this audited inventory (including splash, profile/password change, about/legal, booking calendar and some histories/report drill-downs) remain tracked in their stages. Confirm their design with the user before visual acceptance; do not invent a frame reference. The reschedule entry action is tracked by F05, but its detailed selection/review/result design still needs definition.

## Shared screen completion checklist

Apply to every screen above before checking its item:

- [ ] Matching Figma frame and states inspected; Arabic/English visual comparison recorded.
- [ ] Any required backend edits explicitly approved by the user before implementation.

- [ ] Loading, empty, success, validation, failure/retry, and unavailable-access states are appropriate.
- [ ] Arabic/English, RTL/LTR, keyboard handling, accessibility labels, and text scaling are verified.
- [ ] Server authorization is enforced; hidden buttons are only a UI convenience.
- [ ] Lists request bounded validated page sizes and expose pagination metadata; filtering/sorting happen before pagination with a deterministic tie-breaker.
- [ ] Catalogs load more on scroll; selectors and histories load pages on demand. No upfront full-collection downloads or client-only pagination.
- [ ] Pagination preserves filters/sort, prevents duplicate requests/items, and resets correctly when context or filters change.
- [ ] Forms prevent duplicate submissions, preserve recoverable input, and refresh affected cached data after success.
- [ ] Secrets and customer data are excluded from logs; provider keys remain on the backend.
- [ ] Relevant behavioral checks pass, with evidence recorded below.

## Stage 8 — Verification and release

- [ ] Verify happy paths for owner, organization-wide manager, single-place staff, read-only staff, and users with no active access.
- [ ] Verify cross-organization/place access denial, forbidden direct links, protected role/member operations, and access revocation during a session.
- [ ] Exercise pagination beyond the first page, empty final pages, filter changes, refresh, failed load-more retries, and context switching.
- [ ] Exercise booking concurrency, duplicate collection/check-in attempts, resource exceptions, and Riyadh date boundaries.
- [ ] Run Flutter analysis/tests and focused integration tests for sign-in → place setup → booking → collection → check-in.
- [ ] Run relevant Laravel feature tests against a dedicated disposable PostgreSQL test database; never rebuild production tables for tests.
- [ ] Verify Arabic/English screens on target devices, upload/camera/location denial, poor connectivity, session expiry, and app resume.
- [ ] Configure app signing, environment-specific identifiers, icons, splash assets, privacy disclosures, and release build settings.
- [ ] Prepare backend migration/deployment notes, backup/rollback steps, and monitoring for any added APIs.
- [ ] For production work, follow root `AGENTS.md`: use the existing Termius Mudmar connection, confirm the active session/live configuration, protect secrets, and back up before configuration changes.
- [ ] Complete an internal release and user acceptance pass; resolve blockers before store submission or distribution.

Exit gate: scoped owner/staff workflows pass end to end, launch functionality is connected to real APIs, and release artifacts and rollback notes are ready.

## Delivery log

Update this table as implementation proceeds. A documentation plan does not mark application implementation complete.

| Date | Stage / screen IDs | Change and verification evidence | Remaining blockers |
| --- | --- | --- | --- |
| 2026-12-16 | Complete Figma screen coverage audit | Enumerated the live Owner App page: 231 screen/state frames, each with a direct Figma link and implementation-scope mapping in this file. Retained alternate payment/check-in, team CRUD, place, notification and feedback states. Added explicit R08–R10, K05–K06 and T10–T11 tasks, supporting handoff/component references and shared-state acceptance. Documentation only; no application or backend changes made by this audit. | Implementation/visual acceptance remains governed by stage gates; detailed reschedule and other surfaces without dedicated frames require design definition. |
| 2026-12-15 | Planning | Created staged plan after reviewing current owner routes, controllers, permissions, and project conventions. No application code implemented. | Implementation not started |
| 2026-12-15 | Figma API audit | Reviewed Owner App page, planned capability notes, payment handoff, and closure flows against local Laravel routes/controllers. Added API01–19 and F01–12 with design node references, proposed contracts, stages, and delivery gates. | Missing APIs documented; backend and Flutter implementation not started |
| 2026-12-16 | Stage 0 — foundation | Created Android/iOS Flutter app; copied current theme/fonts; added Arabic/English localization, Riverpod/GoRouter, environment validation, secure sessions, typed owner read models/repositories, bounded paging and searchable selectors, form/feedback helpers, and API contract/setup docs. `flutter analyze` clean; 18 unit/widget tests pass; iPhone 17 Pro simulator integration test passes (native token write/read/delete and bilingual startup); Android debug APK builds successfully. Working minimums: Android API 24 and iOS 15. | Stage 1 organization selection/access refresh and full navigation remain unchecked. Missing API01–19 remain unchecked. Final store identity/signing is Stage 8. |
| 2026-12-16 | Stage 1 — A01–A07 and access refresh | Added searchable paginated organization selection with single-result auto-selection and validated per-user/API hints; Home/Places/Bookings/More shell and tablet rail; scoped place selection; guarded direct routes; inactive/empty/revoked/expired recovery; access validation on scope changes, resume and bounded 403/404 recovery; context revision invalidation and stale-response protection. `flutter analyze` clean; 38 unit/widget tests pass; native iPhone sign-in → organization/place switch → booking view → revoked access → logout test passes; Android debug APK builds. Existing Laravel `OwnerAccessTest`: 15 tests / 106 assertions pass on an isolated temporary PostgreSQL database, stopped and removed afterward. | Stage 2 place editing and later operational features remain unchecked. No production changes. |
| 2026-12-16 | Stage 2 — P01–P10, F01, API02–03, API20–22 | Implemented paginated/filterable places, overview, draft create/edit, conflict detection, native map/geocoder/manual location editing, amenity deltas, weekday hours, photo upload/progress/retry/metadata/cover/order/delete, saved preview and publication confirmation; added organization creation/business/billing forms and scoped backend APIs. `flutter analyze` clean; 54 unit/widget tests pass; native iPhone place-management and Stage 1 regression flows pass; Android APK builds; PHP formatting passes; 29 Laravel tests / 263 assertions pass against isolated disposable PostgreSQL. | Local implementation complete; deploy backend code and migration before production use. Restricted Maps keys and real-device GPS/camera/map acceptance remain environment/release tasks. No production changes. |
| 2026-12-16 | Figma remediation — implemented Stages 0–2 | Inspected live Figma contexts, screenshots and interactions for sign-in, organization picker/access recovery, shell, bookings/More, place overview/edit/location/hours/publication, photo studio, organization and billing forms. Replaced generic layouts with Owner headers, feature/field/card surfaces, original shared Figma SVG navigation assets, 20 px gutters, fixed action docks, skeleton lists, selected-photo stage/lazy thumbnails and full-screen confirmations. Preserved real API integration, permissions, conflicts and pagination. `flutter analyze` clean; 54 unit/widget tests pass. Live Arabic picker/catalog/overview/editor visually reviewed in Xcode Device Hub. Native iPhone Stage 1 (sign-in/scope/revocation/logout) and Stage 2 (place-management) workflows pass; native navigation waits for the authenticated result after static skeletons. Final acceptance remains subject to the explicit gaps above. | Dashboard/operational booking data, password recovery and legal fields on organization creation need the user's approval before backend work. Native map tiles still require existing restricted SDK key setup. No backend files edited in this remediation. |

### Production deployment — 2026-12-16

- [x] Confirm Termius Mudmar connection (`root@srv1935642`) and inspect live Compose configuration.
- [x] Back up runtime files, private configuration and PostgreSQL before deployment; preserve rollback image.
- [x] Verify the nine existing runtime files match the baseline; install the ten release files and verify SHA-256 checksums.
- [x] Build the production app image, apply the additive Stage 2 migration, recreate app/worker/scheduler/web, and refresh configuration/route caches.
- [x] Verify all ten running runtime checksums, migration/schema and 21 permissions; confirm app/worker/scheduler use the same image.
- [x] Verify live health and places return 200, category pagination is bounded, protected owner endpoints return 401 to guests, and oversized page requests return 422.
- [x] Confirm environment and Compose configuration are unchanged; remove temporary transfer files.

Private backup: `/root/mudmar-backups/owner-stage2-20261215T214215Z`; rollback image: `mudmar-app:rollback-owner-stage2-20261216`. Deployment used the existing production Dockerfile and Compose configuration. Authenticated production mutations were not used for smoke tests; isolated feature tests cover writes. Earlier delivery-log entries describe the implementation state before this deployment. Map SDK keys and real-device acceptance remain pending.


### Approved home operations — local delivery, 2026-12-16

The user's “full set above” approves the proposed home backend scope: scoped dashboard totals, net collections/outstanding, next booking, organization/place filters, explicit approval requests, manual bookings, QR/manual admission, and booking detail/payment/history reads. Future backend edits still require approval first. This delivery is local only; the production deployment entry above covers Stage 2 only.

Implemented the Figma home (159:3755), manual booking, request decisions, booking details, and check-in flows against the new APIs. Home uses server data and permission checks, with no fabricated revenue or bookings. Lists and selectors use bounded server pagination and retain filters. Slot holds remain separate from explicit approval requests; customers can submit approval requests through POST /api/v1/booking-requests. Existing POST /bookings does not automatically create approval requests.

Admission follows the inspected Figma variants: period packages allow one admission per Riyadh day; session packages consume one session for each explicit confirmation, with no daily restriction. Resolving a code consumes nothing. Confirmation retries reuse the same operation key; row locks protect concurrent consumption. Paid net balance, booking time, membership, place and staff permissions are checked on the server.

Validation: 69 focused Laravel tests / 657 assertions pass against isolated PostgreSQL, including concurrency; 60 Flutter tests pass; six native iPhone operational tests pass on the final implementation; the authenticated Arabic home was visually reviewed in Device Hub. One existing unrelated registration test expects registration without the currently required phone and fails validation; it is excluded from the focused run. Physical-camera scanning still needs real-device acceptance.

Not included: payment collection writes, online charges/refunds, invoices, rescheduling, password recovery or organization legal-field changes. These require separate scope/approval. Existing customer purchase screens are not redesigned by this delivery.


### Production deployment — approved home operations, 2026-12-16

Deployed the nine approved backend runtime files through the existing Termius Mudmar connection after confirming root@srv1935642 and live Compose services. Both existing-file baselines matched; all nine release checksums verified in app, worker and scheduler. Applied the two operations migrations in batch 6, rebuilt/recreated app/worker/scheduler, refreshed configuration and route caches, and recreated web. All six services are running; public health returns 200 and guest dashboard returns 401. In-process authorized production reads using an existing administrator returned 200 for dashboard, places, requests and bookings; oversized selector page size returned 422. No active owner membership was available for a separate owner-specific live smoke check. No business mutations or demo seeders ran on production. Environment and Compose files remained byte-identical; transfer archive/staging files were removed.

Private database/runtime backup: `/root/mudmar-backups/owner-operations-20261215T225018Z`. Rollback image: `mudmar-app:rollback-owner-operations-20261216`. New app image: `sha256:e5e9f7b72f337bbcd099bd98f1dda7adc1ea28ccf27f92dffa48347baec668fb`. For rollback, restore the two prior runtime files from the private archive, retag the rollback image to the existing Compose app tag and recreate app/worker/scheduler/web, refreshing caches. Retain the additive schema and any new operational records; do not roll back tables containing production data automatically. The backup includes the database for separately reviewed disaster recovery.

This deployment publishes backend APIs only. The local simulator remains configured for the local API, and no mobile store build was published. This entry supersedes the earlier local-only deployment status for these operations.
