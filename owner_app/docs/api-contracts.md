# Stages 0–1 owner API contracts

Reviewed against local Laravel routes, owner controllers, models, and `OwnerAccessService` on 2026-12-15. This is a client contract baseline, not verification of the deployed server. Missing operational API01–19 are tracked with acceptance criteria in [implementation.md](../implementation.md#figma-audit--missing-apis-and-additional-screens).

## Common rules

- Base path `/api/v1`. `O` below = `/owner/organizations/{organization}`; `P` = `O/places/{place}`. Every ID belongs to its declared organization/place. A 404 may intentionally conceal an inaccessible resource.
- Request headers: `Accept: application/json`, `Accept-Language: ar|en`, and bearer token for authenticated endpoints. JSON writes send `Content-Type: application/json`. Public sign-in sends no saved token. Redirects are disabled and absolute response pagination links are never followed.
- Every repository collection request supplies `page` (integer >=1) and `per_page` (1–100, default 25). The backend validates these bounds. The client rejects invalid sizes and reserved pagination keys in filters.
- Laravel returns **top-level** pagination fields, not a nested `meta` object: `{data: [...], current_page: 1, last_page: 3, per_page: 25, total: 51, ...}`. Empty collections normally have `last_page: 1`. The client uses metadata and never infers completion from the item count. Server `next_page_url` is informational only.
- Filters are applied on the backend before pagination. `PageQuery.atPage()` retains the same immutable filters. New searches/context changes reset to page 1; late old responses are ignored. No full-collection preload. Duplicate IDs are replaced while preserving order.
- Success object responses are plain JSON objects, not wrapped in `data`. Repositories read only the typed fields below; extra fields are ignored. Lists do not imply nested relations or action permissions.
- All `_riyal` values below are integer SAR. `created_at` is an ISO timestamp. Business display/date filters must use `Asia/Riyadh` in the relevant later screens, not an arbitrary device timezone.

## Session endpoints (implemented)

| Method/path | Request | Response and client behavior |
| --- | --- | --- |
| `POST /owner/login` | `email` valid email, `password` string max 255 | `200 {user: {id, name, email, ...}, token: string}`. Invalid/inactive/nonowner credentials return 422; throttling returns 429. Validate object/token before saving. Token is stored in native secure storage; passwords are never persisted. |
| `GET /me` | Bearer token | `200 {id: int, name: string, email: string|null, ...}`. Used to validate a stored session; organization membership/access is fetched separately in Stage 1. |
| `POST /logout` | Bearer token | `204`, revoke current token. Clear local token and identity on success or 401. Other failures leave the session available to retry revocation. |

Restoration starts with a loading route. Missing credentials lead to sign-in. Startup 401/403 clear credentials; temporary server/network failures preserve them for retry. Any authenticated 401 invalidates its matching current session. A 403 from a scoped operation remains an access error rather than signing the user out. A late 401 associated with a different saved token cannot expire a newer session. Views owning paged data must be disposed when the session/context changes.

No automatic retry of mutations is performed. Session operations expose a busy flag; forms block duplicate submits. Raw server messages are not displayed as diagnostic failures. The later authenticated password-change flow must return to sign-in because the existing backend revokes all tokens.

## Typed read repositories (implemented)

All lists use the common page envelope. Detail endpoints return a plain object of the same type.

| Repository operation / method/path | Supported filters beyond pagination | Deterministic server ordering | Read access |
| --- | --- | --- | --- |
| Organizations: `GET /owner/organizations` | `search` <=100 characters | `id asc` | Active organizations accessible to the authenticated member/admin |
| Access: `GET O/access` | None; object response | Not applicable | Active organization membership/admin |
| Permission catalog: `GET O/permissions` | `search` <=100 | Config catalog order | `roles.view` and all-place access |
| Places: `GET O/places`; detail `GET P` | List: `search`, `status=draft|published|archived`, `sort=id|name`, `direction=asc|desc` | Chosen sort/direction, then `id asc`; default `id asc` | `places.view`, scoped to assigned places |
| Resources: `GET P/resources`; detail `GET P/resources/{resource}` | List: `search`, `is_active=0|1` | `id asc` | `resources.view` for this place |
| Packages: `GET P/packages`; detail `GET P/packages/{package}` | List: `search`, `is_active=0|1` | `id asc` | `packages.view` for this place |
| Package resources: `GET P/packages/{package}/resources` | Pagination only | `resources.id asc` | `packages.view`, package must belong to place |
| Bookings: `GET P/bookings` | `status`, `type=package|slot`, `from`, `to` (`YYYY-MM-DD`; filters **created_at**, not appointment date) | `id asc` | `bookings.view` for this place |
| Members: `GET O/users`; detail `GET O/users/{member}` | List: `search`, `place_id`, `role_id`, `is_active=0|1` | `id asc` | `users.view` and all-place access |
| Roles: `GET O/roles`; detail `GET O/roles/{role}` | List: `search` | `id asc` | `roles.view` and all-place access |

`search` is only applied for the collections listed above. Do not offer booking reference/customer search, appointment-date filtering, rating filters, arbitrary sorting, or across-place booking queries as if the existing backend supports them. Unknown UI filter requirements need an explicit backend extension.

| Model | Typed fields used by the client |
| --- | --- |
| `OwnerUser` | `id: int`, `name: string`, `email: string|null` (null represented as empty display value) |
| `Organization` | `id: int`, `name: string`, `is_active: bool` |
| `OwnerAccess` | `organization_id: int`, `permissions: string[]`, `access_scope: all|specific` |
| `OwnerPermission` | `code: string`, `label: string` (current catalog labels are Arabic) |
| `OwnerPlace` | `id`, `organization_id`, `name`, `city`, `status`, `booking_type=packages|slots|both`, `aggregate_rating: number|null`, `review_count: int`; ratings/counts use stored values |
| `OwnerResource` | `id`, `place_id`, `name`, `slot_interval_minutes: int`, `is_active: bool` |
| `OwnerPackage` | `id`, `place_id`, `name`, `benefit_type=period_access|session_credits`, `price_riyal: int`, `validity_days: int`, `session_count: int|null`, `session_duration_minutes: int|null`, `is_active: bool` |
| `OwnerBooking` | `id`, `place_id`, `reference: UUID string`, `type=package|slot`, `status`, `total_riyal: int`, `created_at: ISO timestamp`; no customer details, attendance, or collection inference |
| `OwnerMember` | `id` (membership ID), `user_id`, `name`, `email`, `is_owner`, `is_active`, `access_scope`, `role_ids: int[]` (bounded 20), `place_ids: int[]` (bounded 100) |
| `OwnerRole` | `id`, `organization_id`, `name`, `description: string|null`, `system_key: string|null`, `permissions: string[]`, optional `memberships_count: int` |

IDs above are integers; names/statuses are strings and flags are booleans. Models reject incompatible field types rather than silently interpreting a payment/status/permission incorrectly. Immutable collection properties prevent incidental permission/selection edits. Models are summaries for the current reads; add write DTOs and detail fields when implementing each feature rather than posting a raw model back.

## Allowed actions and missing contracts

`OwnerAccess.allows(permission, organizationWide: true)` additionally requires `access_scope == all`. UI gating does not replace backend checks. Existing access responses do not return `allowed_actions` per booking or per record. The client must not infer owner status from a role name or treat absent permissions as granted.

Current repositories intentionally expose reads only. Stage 2–4 write methods will follow existing controllers and their separate validation rules. Place creation requires `places.manage` **and organization-wide access**; editing requires `places.manage` for that place. Custom roles/members require organization-wide access and grantable-permission checks; protected owner memberships/roles cannot be downgraded or deleted. Missing booking transitions, manual booking, money collection, check-in, reports, etc. remain unchecked API dependencies in the implementation plan, not mocked production operations.

Each API01–19 is accepted only when its schema is agreed, scoped authorization and required validations exist, pagination/aggregation is bounded, relevant concurrent/idempotent writes are handled, and focused Laravel feature tests pass. Corresponding screen checkboxes remain separate.

## Failure mapping

| Response | `ApiFailureKind` / behavior |
| --- | --- |
| Connection error or 20-second transport timeout | `network`, localized retry guidance; timeout covers reading the response body |
| 401, including HTML response | `unauthorized`; expire matching session |
| 403 | `forbidden`; no global session expiry for a scoped request |
| 422 | `validation`; preserve `{errors: {field: string[]}}` for forms, no server text in diagnostic string |
| 429 | `rateLimited`; localized wait/retry message, no automatic retry loop |
| Other non-2xx (including redirect) | `server` with numeric status only |
| Malformed JSON success | `invalidResponse`; malformed pagination/models throw `FormatException`, presented as a generic localized failure |

No HTTP/body/token logging is enabled. Structured field errors and user records may contain personal data; do not serialize them into logs, analytics, crash reports, or the delivery log.

## Stage 1 organization/place context

After `/me` or sign-in, fetch the first bounded organization page. Auto-select only when the server total is exactly one. Otherwise validate the saved per-user/per-origin organization hint through `GET O/access` or present the paginated searchable picker. No saved permission/scope is trusted. Invalid saved membership clears the hint and returns to selection; an explicit selection denied by the server shows recovery guidance.

Before exposing a newly selected scope, load organization access. Place selection additionally revalidates `/me`, access, and `GET P`; inaccessible places are cleared. Foreground/manual refresh follows the same validation path and removes old scoped views immediately. Session, organization, or place changes increment a scope revision; view-owned lists and open selectors are discarded, and responses from older generations cannot replace current data. Locale persistence is independent of scope.

Scoped 403/404 responses trigger one automatic access refresh per failing path until a manual/foreground refresh or context switch resets recovery. Persistent denial remains a localized retry error rather than an infinite refresh loop. A 403 from `/me` is treated as account inactivity: local credentials are removed and account guidance is shown. A 403 while signing out also removes the local credential when the inactive account cannot access server logout.

Permission checks gate both tabs and direct routes. Read-only members receive no management actions; no role-name inference is used. A member can have a valid organization with no visible operational tabs, in which case Home and More remain available. Existing backend policies still enforce the actual organization/place scope on every list/detail/write. Places and Bookings are initial read surfaces; their full Stage 2/5 feature checklists remain separate.

## Stage 2 place and organization writes (implemented locally)

Stage 2 adds migration `2026_12_16_001354_add_owner_business_fields_to_organizations_table.php`. Deploy the backend code and run the migration before using these extensions against that environment. Production deployment completed on 2026-12-16, including this migration. Live health, bounded pagination, invalid page-size rejection and unauthenticated access protection passed; the deployed schema and all ten runtime checksums match the release. Authenticated writes were covered by isolated backend tests, not exercised against production data.

| Method/path | Contract / authorization |
| --- | --- |
| `GET /categories`, `GET /amenities` | Existing bounded top-level pagination; now support `search` <=100 before pagination. Categories order by `sort_order,id`; amenities by `id`. No reference catalog is preloaded in full. |
| `POST O/places` | `places.manage` plus all-place access. Required `name`, active `category_id`, `city`, `address`; optional validated description, contact, coordinates, audience, booking type, status, cancellation notice and `amenity_ids` (max 100). App creates `status=draft`; returns saved ID, category and initial `content_version`. Organization ID/slug/timezone/rating totals are not writable. |
| `GET P` | `places.view` for this place; now includes the single category relation for its display label. Stored rating/count values remain unchanged. |
| `PATCH P` | `places.manage` for this place. Basic/details/location/status forms send `expected_version` (integer >=1). Under the organization and place locks, mismatch returns 409 before any changes. Successful owner updates increment `content_version`. Guarding is optional for older clients; Stage 2 forms always send it. Media/hour mutations are separate operations. |
| `GET P/amenity-options` | `places.view`; paginated `id,name,selected` options, `search` <=100, ordered by `id`. `selected` is a scoped database existence check, not a downloaded selection list. |
| `PATCH P` amenity delta | `amenity_add_ids` and `amenity_remove_ids`: distinct existing global amenity IDs, each max 100; cannot mix with full `amenity_ids` or contain the same ID in both arrays. Transaction preserves untouched assignments and enforces at most 100 final selections. Client retains only changed IDs across paginated searches. Delta fields are rejected on create. |
| `GET P/hours` | Existing bounded pagination, now with `weekday=0..6` before pagination. Sorted by weekday, opening time and ID. An empty selected day is closed; never infer an entire week's state from one page. |
| `POST P/hours`, `PATCH P/hours/{hour}` | `places.manage`; `weekday=0..6`, `opens_at` / `closes_at` as `HH:mm`, close strictly after open. Duplicate/overlapping intervals return 422 with an `opens_at` error; adjacent intervals are allowed. Overnight intervals must be split across days. |
| `DELETE P/hours/{hour}` | `places.manage`, scoped record; 204. Deleting the last interval closes that day. |
| `GET P/images` | `places.view`; bounded pagination ordered by `sort_order,id`. The overview/preview requests at most three images; the gallery loads more on demand. |
| `POST P/images` | `places.manage`; one multipart `file` per request, actual JPG/PNG/WebP <=10 MiB. Upload body progress is distinct from server acceptance; app waits for JSON success before treating the upload as saved. Error retains the picked bytes for explicit retry and refreshes the gallery so the user can check whether a lost acknowledgement already saved the image. No automatic upload retry. |
| `PATCH P/images/{image}` | Existing scoped metadata update: nullable `alt_text` <=255, `is_cover` boolean. Setting a cover clears other covers. Reordering never changes cover status. |
| `DELETE P/images/{image}` | Existing scoped delete, 204. UI confirms that deleting the cover can leave the place without a cover. |
| `POST P/images/{image}/move` | `places.manage`; `direction=up|down`, 204. Under the place lock the server normalizes deterministic ranks and swaps with the neighboring image, including across unloaded page boundaries. First/last boundary moves are safe no-ops. |
| `POST /owner/organizations` | Active organization owner or platform admin only. `name` <=255, optional `contact_email` <=255 and `contact_phone` <=30, required UUID `idempotency_key`. Per-user lock and unique creator/key prevent duplicate organizations. Same key/body replays the saved organization; changed body with the same key returns 409. Organization, protected owner role, active owner membership and role assignment are created atomically. |
| `GET O` | Active member/admin; organization/contact object. Billing and internal creation fields are hidden from this response and all organization lists. |
| `PATCH O` | `organizations.manage` and all-place access; required name and optional contact fields. Cannot change activation or ownership through this endpoint. |
| `GET O/billing` | `billing.view` and all-place access; billing object, or `{}` before setup. |
| `PUT O/billing` | `billing.manage` and all-place access. Required `legal_name` <=255, `billing_address` <=1000; optional registration number <=100, tax number <=50, billing email <=255. Saves business data; does not charge money or issue a tax invoice. |

Access responses now include `can_create_organization`. New permission codes are `organizations.manage`, `billing.view`, and `billing.manage`; role validation is bounded by the configured catalog size (currently 21). Existing owner memberships/admins receive current catalog permissions through the existing access service. Scoped staff cannot use organization-wide billing/organization edits even if assigned those permission strings.

Forms block duplicate submissions, retain input on failure, confirm unsaved navigation, and clear scoped state on access loss. Successful saves navigate to refreshed content rather than leaving a toast over the next screen's controls. Mutations invalidate place lists and detail loaders. Native picker operations defer resume refresh until their result/upload is handled; location editing defers that resume refresh until the result is saved or discarded. Server authorization remains active for every write.

Address search uses the operating system geocoder through the installed Geocoding client, with bounded results, plus manual coordinates and a Google Maps pin when configured. It does not require a new unbounded Mudmar address-search API. GPS denial or unavailable map configuration leaves manual entry available. A restricted Google Maps SDK key is public client configuration; OpenRouter/provider secrets remain backend-only.


## Approved home operations (local, 2026-12-16)

Root: `/api/v1/owner`. All reads and writes enforce active organization membership, place scope and the relevant permission. Optional `organization_id`/`place_id` retain scope across pages; omitted organization means all accessible organizations. List page sizes are validated and capped at 100; results include pagination metadata and deterministic ordering.

- `GET /dashboard`: Riyadh `date`, daily confirmed/completed slot schedules and package purchases; net paid less successful refunds; outstanding clamped per booking. Financial values require `payments.view`; next booking and pending explicit request count use authorized scope.
- `GET /bookings`, `/bookings/{id}`, `/bookings/{id}/payments`, `/bookings/{id}/history`: filtered paginated operational reads and safe detail fields.
- `GET /places`, `/places/{id}/booking-options/resources`, `/places/{id}/booking-options/packages`, `/places/{id}/resources/{resource}/availability`: scoped paginated selectors; availability is bounded to one day and priced server-side.
- `POST /places/{id}/quote`, `/places/{id}/bookings`: manual booking quote and idempotent creation. Server validates customer identity, price and availability. Pay-on-arrival confirmation does not imply collected money.
- `GET /booking-requests`, `/booking-requests/{id}`; `POST /booking-requests/{id}/accept` or `/reject`: explicit request lifecycle, expiry, price/conflict revalidation and atomic decisions. Customer submission is `POST /api/v1/booking-requests`; pending slot holds are never inferred as approval requests. Existing customer purchase submission remains separate.
- `POST /checkins/resolve`, `/checkins`: scoped code/reference resolution and idempotent confirmation. Resolve consumes nothing. Slot admission is once per booking, period admission once per Riyadh day, session admission once per explicit operation key with atomic session decrement. UI receives current and predicted remaining balances.

Production received these operations endpoints and both additive migrations on 2026-12-16; see implementation.md for deployment verification and rollback references. No provider secrets or customer identifiers are put into navigation URLs or logs.
