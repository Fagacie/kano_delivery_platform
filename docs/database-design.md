# Database Design Specification

## 1. Purpose

This document defines the relational database architecture for the Kano
Delivery Platform.

The database is designed to support:

- customer management
- rider management
- merchant management
- delivery operations
- dispatch
- geographic tracking
- pricing
- payments
- notifications
- ratings
- auditability
- future analytics and machine learning

The primary database technology is PostgreSQL with the PostGIS extension.

PostgreSQL is the system of record for persistent business data.

Redis is used for transient and high-frequency operational data and is not
considered the primary source of truth.

---

# 2. Database Technology

## Primary Database

PostgreSQL

## Spatial Extension

PostGIS

## Cache / Transient Data

Redis

## Development Environment

Docker Compose

---

# 3. Design Principles

The database follows these principles:

1. Persistent business data is stored in PostgreSQL.
2. Geographic data uses PostGIS.
3. Financial records are auditable.
4. Primary business entities use UUID identifiers.
5. Foreign keys enforce referential integrity.
6. Status transitions are controlled by application logic.
7. Historical delivery information is immutable where required.
8. Frequently queried fields are indexed.
9. Sensitive credentials are never stored in plaintext.
10. AI systems consume operational data but do not own core business records.

---

# 4. Identifier Strategy

UUIDs are used as primary identifiers for core entities.

Example:

```text
user.id
customer.id
rider.id
delivery.id
payment.id
UUIDs provide:

globally unique identifiers
safer public identifiers than sequential integers
easier distributed-system evolution
compatibility with future service extraction

PostgreSQL UUID generation will use an appropriate native UUID generation
mechanism.

5. Users
Table

users

Columns
Column	Type	Constraints
id	UUID	PK
phone	VARCHAR	UNIQUE, NOT NULL
email	VARCHAR	UNIQUE, NULL
password_hash	TEXT	NOT NULL
role	ENUM	NOT NULL
status	ENUM	NOT NULL
last_login_at	TIMESTAMPTZ	NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
Indexes
unique index on phone
unique index on email
index on role
index on status

Email uniqueness should be handled carefully if NULL values are allowed.

6. Customers
Table

customers

Columns
Column	Type	Constraints
id	UUID	PK
user_id	UUID	FK users.id, UNIQUE
first_name	VARCHAR	NOT NULL
last_name	VARCHAR	NOT NULL
default_phone	VARCHAR	NOT NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
7. Riders
Table

riders

Columns
Column	Type	Constraints
id	UUID	PK
user_id	UUID	FK users.id, UNIQUE
first_name	VARCHAR	NOT NULL
last_name	VARCHAR	NOT NULL
phone	VARCHAR	NOT NULL
verification_status	ENUM	NOT NULL
availability_status	ENUM	NOT NULL
rating	DECIMAL	DEFAULT 0
completed_deliveries	INTEGER	DEFAULT 0
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
Indexes
verification_status
availability_status
user_id
8. Vehicles
Table

vehicles

Columns
Column	Type	Constraints
id	UUID	PK
rider_id	UUID	FK riders.id
type	ENUM	NOT NULL
registration_number	VARCHAR	UNIQUE
status	ENUM	NOT NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
9. Merchants
Table

merchants

Columns
Column	Type	Constraints
id	UUID	PK
user_id	UUID	FK users.id, UNIQUE
business_name	VARCHAR	NOT NULL
business_phone	VARCHAR	NOT NULL
verification_status	ENUM	NOT NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
10. Addresses
Table

addresses

Addresses are reusable saved locations belonging to customers or merchants.

Columns
Column	Type	Constraints
id	UUID	PK
customer_id	UUID	FK customers.id, NULL
merchant_id	UUID	FK merchants.id, NULL
label	VARCHAR	NOT NULL
address_line	TEXT	NOT NULL
area	VARCHAR	NOT NULL
city	VARCHAR	NOT NULL
state	VARCHAR	NOT NULL
location	GEOGRAPHY(POINT, 4326)	NOT NULL
instructions	TEXT	NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL

An address belongs to either a customer or a merchant.

Application-level validation must prevent both ownership fields from being
set simultaneously.

11. Delivery Location Snapshots

Historical deliveries must not depend on mutable saved addresses.

Table

delivery_locations

Columns
Column	Type	Constraints
id	UUID	PK
delivery_id	UUID	FK deliveries.id
type	ENUM	NOT NULL
address_line	TEXT	NOT NULL
area	VARCHAR	NOT NULL
city	VARCHAR	NOT NULL
state	VARCHAR	NOT NULL
location	GEOGRAPHY(POINT, 4326)	NOT NULL
instructions	TEXT	NULL
created_at	TIMESTAMPTZ	NOT NULL
Location Types
PICKUP
DESTINATION

This is a snapshot of the location used by the delivery.

12. Packages
Table

packages

Columns
Column	Type	Constraints
id	UUID	PK
category	ENUM	NOT NULL
description	TEXT	NULL
quantity	INTEGER	DEFAULT 1
estimated_value	DECIMAL	NULL
weight_kg	DECIMAL	NULL
size	ENUM	NULL
fragile	BOOLEAN	DEFAULT FALSE
notes	TEXT	NULL
created_at	TIMESTAMPTZ	NOT NULL
13. Deliveries
Table

deliveries

This is the central operational table.

Columns
Column	Type	Constraints
id	UUID	PK
customer_id	UUID	FK customers.id
merchant_id	UUID	FK merchants.id, NULL
rider_id	UUID	FK riders.id, NULL
package_id	UUID	FK packages.id
status	ENUM	NOT NULL
priority	ENUM	NOT NULL
pricing_id	UUID	FK pricing.id
payment_id	UUID	FK payments.id, NULL
requested_at	TIMESTAMPTZ	NOT NULL
confirmed_at	TIMESTAMPTZ	NULL
assigned_at	TIMESTAMPTZ	NULL
picked_up_at	TIMESTAMPTZ	NULL
delivered_at	TIMESTAMPTZ	NULL
cancelled_at	TIMESTAMPTZ	NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
14. Delivery Status

Allowed statuses:

REQUESTED
QUOTED
CONFIRMED
SEARCHING_RIDER
RIDER_ASSIGNED
RIDER_ACCEPTED
ARRIVING_PICKUP
PICKED_UP
IN_TRANSIT
ARRIVING_DESTINATION
DELIVERED
CANCELLED
FAILED
EXPIRED

The database stores the current status.

The backend controls valid transitions.

15. Delivery Status History

Current status alone is insufficient for analytics and auditing.

Table

delivery_status_history

Columns
Column	Type	Constraints
id	UUID	PK
delivery_id	UUID	FK deliveries.id
previous_status	ENUM	NULL
new_status	ENUM	NOT NULL
changed_by	UUID	FK users.id, NULL
reason	TEXT	NULL
created_at	TIMESTAMPTZ	NOT NULL

This table provides a complete delivery lifecycle history.

It will also become an important source of training data for future AI
systems.

16. Delivery Assignments
Table

delivery_assignments

Columns
Column	Type	Constraints
id	UUID	PK
delivery_id	UUID	FK deliveries.id
rider_id	UUID	FK riders.id
assignment_method	ENUM	NOT NULL
score	DECIMAL	NULL
offered_at	TIMESTAMPTZ	NOT NULL
responded_at	TIMESTAMPTZ	NULL
response	ENUM	NOT NULL

This table preserves rejected and expired rider offers.

This is essential for future dispatch optimization.

17. Rider Location Updates
Table

rider_location_updates

Columns
Column	Type	Constraints
id	UUID	PK
rider_id	UUID	FK riders.id
delivery_id	UUID	FK deliveries.id, NULL
location	GEOGRAPHY(POINT, 4326)	NOT NULL
accuracy_m	DECIMAL	NULL
recorded_at	TIMESTAMPTZ	NOT NULL
Spatial Index

A PostGIS spatial index must be created on:

location

The system should not query historical location records unnecessarily for
real-time rider discovery.

Recent rider locations may be maintained in Redis.

18. Pricing
Table

pricing

Columns
Column	Type	Constraints
id	UUID	PK
base_fee	DECIMAL	NOT NULL
distance_fee	DECIMAL	NOT NULL
vehicle_fee	DECIMAL	DEFAULT 0
priority_fee	DECIMAL	DEFAULT 0
demand_adjustment	DECIMAL	DEFAULT 0
discount	DECIMAL	DEFAULT 0
service_fee	DECIMAL	DEFAULT 0
total_amount	DECIMAL	NOT NULL
currency	CHAR(3)	NOT NULL
created_at	TIMESTAMPTZ	NOT NULL

Pricing records associated with completed deliveries should not be silently
rewritten.

19. Payments
Table

payments

Columns
Column	Type	Constraints
id	UUID	PK
delivery_id	UUID	FK deliveries.id
customer_id	UUID	FK customers.id
amount	DECIMAL	NOT NULL
currency	CHAR(3)	NOT NULL
method	ENUM	NOT NULL
provider	VARCHAR	NULL
provider_reference	VARCHAR	UNIQUE
status	ENUM	NOT NULL
paid_at	TIMESTAMPTZ	NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL
20. Transactions
Table

transactions

Transactions represent financial ledger events.

Columns
Column	Type	Constraints
id	UUID	PK
payment_id	UUID	FK payments.id, NULL
delivery_id	UUID	FK deliveries.id, NULL
user_id	UUID	FK users.id, NULL
type	ENUM	NOT NULL
amount	DECIMAL	NOT NULL
currency	CHAR(3)	NOT NULL
reference	VARCHAR	UNIQUE
metadata	JSONB	NULL
created_at	TIMESTAMPTZ	NOT NULL

Transactions are append-only.

21. Rider Earnings
Table

rider_earnings

Columns
Column	Type	Constraints
id	UUID	PK
rider_id	UUID	FK riders.id
delivery_id	UUID	FK deliveries.id
gross_amount	DECIMAL	NOT NULL
platform_commission	DECIMAL	NOT NULL
adjustments	DECIMAL	DEFAULT 0
net_amount	DECIMAL	NOT NULL
status	ENUM	NOT NULL
created_at	TIMESTAMPTZ	NOT NULL
22. Proof of Delivery
Table

proof_of_delivery

Columns
Column	Type	Constraints
id	UUID	PK
delivery_id	UUID	FK deliveries.id, UNIQUE
method	ENUM	NOT NULL
verification_code_hash	TEXT	NULL
photo_url	TEXT	NULL
recipient_name	VARCHAR	NULL
verified_at	TIMESTAMPTZ	NULL
created_at	TIMESTAMPTZ	NOT NULL

Verification codes must never be stored as plaintext.

23. Ratings
Table

ratings

Columns
Column	Type	Constraints
id	UUID	PK
delivery_id	UUID	FK deliveries.id
reviewer_id	UUID	FK users.id
reviewed_user_id	UUID	FK users.id
score	SMALLINT	NOT NULL
comment	TEXT	NULL
created_at	TIMESTAMPTZ	NOT NULL

Score must be between 1 and 5.

A reviewer may only rate an eligible participant in a completed delivery.

24. Notifications
Table

notifications

Columns
Column	Type	Constraints
id	UUID	PK
user_id	UUID	FK users.id
type	VARCHAR	NOT NULL
channel	ENUM	NOT NULL
title	VARCHAR	NOT NULL
message	TEXT	NOT NULL
data	JSONB	NULL
read_at	TIMESTAMPTZ	NULL
created_at	TIMESTAMPTZ	NOT NULL
25. Delivery Zones
Table

delivery_zones

Columns
Column	Type	Constraints
id	UUID	PK
name	VARCHAR	NOT NULL
description	TEXT	NULL
boundary	GEOGRAPHY(POLYGON, 4326)	NOT NULL
status	ENUM	NOT NULL
created_at	TIMESTAMPTZ	NOT NULL
updated_at	TIMESTAMPTZ	NOT NULL

Spatial indexes must be applied to zone boundaries.

26. Audit Logs
Table

audit_logs

Columns
Column	Type	Constraints
id	UUID	PK
actor_user_id	UUID	FK users.id, NULL
action	VARCHAR	NOT NULL
entity_type	VARCHAR	NOT NULL
entity_id	UUID	NOT NULL
metadata	JSONB	NULL
created_at	TIMESTAMPTZ	NOT NULL

Audit logs are append-only.

27. Relationships

The major relational structure is:

User
│
├── Customer
│ ├── Addresses
│ ├── Deliveries
│ └── Payments
│
├── Rider
│ ├── Vehicles
│ ├── Assignments
│ ├── Location Updates
│ └── Earnings
│
└── Merchant
├── Addresses
└── Deliveries

Delivery
│
├── Customer
├── Merchant
├── Rider
├── Package
├── Pricing
├── Payment
├── Delivery Locations
├── Assignments
├── Status History
├── Location Updates
├── Proof of Delivery
└── Ratings

28. Spatial Data Strategy

PostGIS uses EPSG:4326 for geographic coordinates.

Locations are represented as:

GEOGRAPHY(POINT, 4326)

Delivery zones use:

GEOGRAPHY(POLYGON, 4326)

Spatial queries will support:

nearest rider search
rider radius search
service-area validation
zone detection
distance calculation
future route optimization
29. Redis Data

Redis is not a replacement for PostgreSQL.

It will initially contain transient information such as:

rider:{id}:location
rider:{id}:status
delivery:{id}:active

Redis may also support:

caching
rate limiting
job queues
real-time coordination

Persistent business records remain in PostgreSQL.

30. Indexing Strategy

Important indexes include:

Users:

phone
email
role
status

Riders:

availability_status
verification_status

Deliveries:

customer_id
merchant_id
rider_id
status
requested_at
created_at

Assignments:

delivery_id
rider_id
response

Locations:

PostGIS spatial index

Payments:

delivery_id
customer_id
status
provider_reference

Status history:

delivery_id
created_at

Notifications:

user_id
read_at
created_at
31. Data Integrity

The system must enforce:

foreign key relationships
unique constraints
non-null requirements
valid monetary values
valid rating range
valid status values
valid geographic coordinates
valid ownership relationships

Business-level rules are enforced in the backend service layer.

32. Financial Integrity

Financial data requires stronger consistency guarantees.

Payment and transaction operations should use database transactions where
multiple records must change atomically.

Examples:

Payment confirmation:

Verify provider event.
Validate idempotency.
Update payment status.
Create transaction.
Update delivery state.
Commit transaction.

If any required operation fails, the database transaction should roll back.

33. Idempotency

Payment and other externally triggered operations must support idempotency.

A repeated provider webhook must not create duplicate financial transactions.

Provider references and idempotency keys must be uniquely constrained where
appropriate.

34. Soft Deletion

Core operational records should generally not be physically deleted.

Where appropriate, entities should use:

status

or:

deleted_at

instead of destructive deletion.

Historical deliveries, payments, transactions, and audit records must remain
available.

35. Data Retention

Operational and financial retention requirements will be defined before
production deployment.

Location data may require a separate retention strategy because rider GPS
data can grow rapidly.

Historical data may eventually be archived for analytics and machine
learning.

36. AI Data Readiness

The schema intentionally preserves operational events required for future
AI systems.

Important ML features include:

pickup distance
destination distance
delivery duration
rider response time
rider acceptance rate
cancellation rate
time of day
day of week
delivery zone
demand volume
historical ETA
actual ETA
route characteristics
weather data
rider workload

AI datasets should be derived from operational data rather than modifying
the transactional schema to accommodate individual ML models.

37. Database Evolution

Schema changes must be version-controlled through database migrations.

Production databases must never be modified manually without a corresponding
migration.

Every schema change should be:

developed locally
tested
reviewed
committed
applied through migration tooling
38. Initial Database Scope

The first implementation should include:

users
customers
riders
vehicles
merchants
addresses
delivery locations
packages
deliveries
delivery status history
delivery assignments
rider location updates
pricing
payments
transactions
rider earnings
proof of delivery
ratings
notifications
delivery zones
audit logs

Future domains may include:

merchant orders
wallets
promotions
subscriptions
scheduled deliveries
fleet management
multi-stop deliveries
route optimization
advanced analytics

## One architectural improvement before we code

There is one thing I want to explicitly add to the implementation plan: **we should not create the physical database tables manually in pgAdmin/DBeaver.**

The database should be generated through **Prisma migrations** from the NestJS backend.

So our stack becomes:

```text
NestJS
   │
   └── Prisma
          │
          ▼
     PostgreSQL
          │
       PostGIS

That gives us:

version-controlled schema
reproducible development environments
migrations
type-safe database access
easier CI/CD
easier onboarding
much less "it works on my laptop" nonsense
Commit this document

Once you've created it:

git add docs/database-design.md
git commit -m "docs: define database architecture"
git push

Then we're ready for api-contract.md.

That document will define exactly how:

Flutter
   ↓
REST API
   ↓
NestJS
   ↓
Prisma
   ↓
PostgreSQL

communicates, including authentication, delivery creation, pricing, rider assignment, tracking, payments, error responses, pagination, and API versioning.

After that, we'll have enough specification to actually initialize NestJS + Prisma + PostgreSQL/PostGIS + Redis instead of blindly generating code and hoping the database develops a personality compatible with it.