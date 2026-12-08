# Tables and relationships

One organization operates many physical places (branches). A place belongs to one category and independently supports packages, slots, or both.

| Table | Relationships / role |
| --- | --- |
| `users` | Customers and staff; explicit active/admin flags |
| `organizations` | Has many places and memberships |
| `organization_users` | Organization ↔ user; unique membership with owner/manager/staff role |
| `categories` | Has many places |
| `places` | Belongs to organization/category; timezone fixed to Asia/Riyadh |
| `place_images` | Belongs to place; at most one cover |
| `amenities`, `place_amenities` | Many-to-many place facilities |
| `place_opening_hours` | Place weekday opening intervals |
| `packages` | Place offers named period-access or session-credit packages with integer `price_riyal` |
| `resources` | Place's independently bookable court/pitch |
| `package_resources` | Package ↔ eligible resources within the same place |
| `resource_availability_rules` | Resource weekday availability |
| `resource_availability_exceptions` | Resource date-specific closure or replacement hours |
| `resource_booking_options` | Resource's allowed durations |
| `resource_price_rules` | Resource/weekday/time/duration price, without overlapping price windows |
| `bookings` | Belongs to customer/place; one `slot` or `package` detail; snapshotted totals/policy |
| `slot_bookings` | One per slot booking; resource and absolute start/end; temporary hold and blocking state |
| `package_bookings` | One per package purchase; purchased name/benefit/validity snapshots |
| `customer_packages` | Customer's activated entitlement, created once per package purchase |
| `package_usage` | Entitlement usage ledger; optional unique slot booking reference and reversal date |
| `booking_status_history` | Booking's chronological transitions and actor |
| `payments` | Booking's independent payment attempts; whole-riyal amount |
| `refunds` | Payment's refunds; whole-riyal amount |
| `payment_webhook_events` | Unique provider/event ID with processing timestamp |
| `favorites` | Unique customer/place pair |
| `reviews` | Customer/place/qualifying booking; one review per booking |
| `review_replies` | One staff reply per review |
| `access_passes` | Credential hash for exactly one booking or entitlement |
| `check_ins` | Pass admissions with verifier |
| `audit_logs` | Actor/action/subject/change trail |

Laravel also supplies sessions, password reset tokens, personal access tokens, queue/failure/batch tables, and cache tables. Redis is the default application cache and queue backend; those database fallback tables are retained.

All money uses non-negative integer major units (SAR). Datetimes use PostgreSQL `timestamptz`, with connections and application defaults set to Asia/Riyadh. Foreign keys restrict deletion of historical/financial parents; only disposable associations cascade.

```mermaid
erDiagram
    ORGANIZATIONS ||--o{ PLACES : operates
    ORGANIZATIONS ||--o{ ORGANIZATION_USERS : memberships
    USERS ||--o{ ORGANIZATION_USERS : belongs
    CATEGORIES ||--o{ PLACES : classifies
    PLACES ||--o{ RESOURCES : contains
    PLACES ||--o{ PACKAGES : offers
    PLACES ||--o{ PLACE_IMAGES : gallery
    PLACES ||--o{ PLACE_AMENITIES : facilities
    AMENITIES ||--o{ PLACE_AMENITIES : assigned
    PACKAGES ||--o{ PACKAGE_RESOURCES : eligible
    RESOURCES ||--o{ PACKAGE_RESOURCES : eligible
    USERS ||--o{ BOOKINGS : makes
    PLACES ||--o{ BOOKINGS : receives
    BOOKINGS ||--o| SLOT_BOOKINGS : slot_detail
    BOOKINGS ||--o| PACKAGE_BOOKINGS : purchase_detail
    RESOURCES ||--o{ SLOT_BOOKINGS : reserves
    PACKAGES ||--o{ PACKAGE_BOOKINGS : purchased
    PACKAGE_BOOKINGS ||--o| CUSTOMER_PACKAGES : activates
    CUSTOMER_PACKAGES ||--o{ PACKAGE_USAGE : usage
    SLOT_BOOKINGS |o--o| PACKAGE_USAGE : redemption
    BOOKINGS ||--o{ PAYMENTS : attempts
    PAYMENTS ||--o{ REFUNDS : refunds
    BOOKINGS ||--o{ BOOKING_STATUS_HISTORY : history
```
