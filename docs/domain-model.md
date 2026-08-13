# Domain Model Specification

## 1. Purpose

This document defines the core business entities, relationships, ownership,
and lifecycle concepts of the Kano Delivery Platform.

The domain model serves as the foundation for the database schema, backend
modules, API contracts, application interfaces, and future AI/ML capabilities.

The model is designed to support an initial Kano-focused delivery operation
while remaining extensible to other Nigerian cities and logistics markets.

---

# 2. Core Actors

The platform has four primary actors:

1. Customer
2. Rider
3. Merchant
4. Administrator

Additional operational roles may be introduced later without restructuring
the core domain.

---

# 3. User

User represents the authenticated identity within the platform.

A single User account has one primary platform role.

### Core attributes

- id
- phone
- email
- password_hash
- role
- status
- created_at
- updated_at
- last_login_at

### Roles

- CUSTOMER
- RIDER
- MERCHANT
- ADMIN
- OPERATIONS

### User status

- ACTIVE
- SUSPENDED
- DEACTIVATED
- PENDING_VERIFICATION

Authentication belongs to the User domain.

Role-specific information belongs to the corresponding profile entity.

---

# 4. Customer

Customer represents an individual or organization requesting deliveries.

A Customer is associated with one User account.

### Attributes

- id
- user_id
- first_name
- last_name
- default_phone
- created_at
- updated_at

### Relationships

User 1 ─── 1 Customer

Customer 1 ─── N Deliveries

Customer 1 ─── N Addresses

Customer 1 ─── N Payments

---

# 5. Rider

Rider represents an individual who performs deliveries.

A Rider is associated with one User account.

### Attributes

- id
- user_id
- first_name
- last_name
- phone
- verification_status
- availability_status
- rating
- completed_deliveries
- created_at
- updated_at

### Verification status

- PENDING
- UNDER_REVIEW
- VERIFIED
- REJECTED
- SUSPENDED

### Availability status

- OFFLINE
- ONLINE
- BUSY
- UNAVAILABLE

### Relationships

User 1 ─── 1 Rider

Rider 1 ─── N Vehicles

Rider 1 ─── N Deliveries

Rider 1 ─── N LocationUpdates

Rider 1 ─── N Ratings

---

# 6. Vehicle

Vehicle represents the transport method used by a Rider.

A Rider may own or operate multiple vehicles.

### Attributes

- id
- rider_id
- type
- registration_number
- status
- created_at
- updated_at

### Vehicle types

- MOTORCYCLE
- CAR
- VAN
- TRUCK

The initial operational focus is expected to be motorcycles.

### Vehicle status

- ACTIVE
- INACTIVE
- SUSPENDED

---

# 7. Merchant

Merchant represents a business that uses the platform for delivery services.

A Merchant is associated with a User account.

### Attributes

- id
- user_id
- business_name
- business_phone
- business_address
- verification_status
- created_at
- updated_at

### Relationships

User 1 ─── 1 Merchant

Merchant 1 ─── N Deliveries

Merchant 1 ─── N Addresses

Merchant 1 ─── N Payments

Merchant 1 ─── N Orders (future)

---

# 8. Address

Address represents a reusable customer or merchant location.

### Attributes

- id
- owner_type
- owner_id
- label
- address_line
- area
- city
- state
- latitude
- longitude
- instructions
- created_at
- updated_at

Examples of labels:

- HOME
- OFFICE
- SHOP
- OTHER

The address stores both human-readable location information and geographic
coordinates.

---

# 9. Delivery

Delivery is the central business entity.

A Delivery represents a request to transport a package from a pickup location
to a destination.

### Attributes

- id
- customer_id
- merchant_id
- rider_id
- pickup_address_id
- destination_address_id
- package_id
- pricing_id
- payment_id
- status
- priority
- requested_at
- confirmed_at
- assigned_at
- picked_up_at
- delivered_at
- cancelled_at
- created_at
- updated_at

Merchant ownership is optional because individual customers may create
deliveries without being merchants.

### Delivery status

REQUESTED

→ QUOTED

→ CONFIRMED

→ SEARCHING_RIDER

→ RIDER_ASSIGNED

→ RIDER_ACCEPTED

→ ARRIVING_PICKUP

→ PICKED_UP

→ IN_TRANSIT

→ ARRIVING_DESTINATION

→ DELIVERED

Alternative terminal states:

- CANCELLED
- FAILED
- EXPIRED

Delivery status transitions must be controlled by the backend state machine.

Clients must not directly modify delivery status arbitrarily.

---

# 10. Package

Package describes the item being transported.

### Attributes

- id
- category
- description
- quantity
- estimated_value
- weight
- size
- fragile
- notes
- created_at
- updated_at

### Example categories

- DOCUMENT
- FOOD
- ELECTRONICS
- CLOTHING
- GROCERIES
- GENERAL
- OTHER

Package classification may later be enhanced using machine learning.

---

# 11. Delivery Priority

Initial priorities:

- STANDARD
- EXPRESS

Future priorities may include:

- SCHEDULED
- SAME_DAY

Priority influences pricing and dispatch decisions.

---

# 12. Delivery Location

A delivery contains two primary geographic points:

1. Pickup
2. Destination

Each location contains:

- latitude
- longitude
- address information

Geographic information will be stored using PostgreSQL/PostGIS.

---

# 13. Rider Location Update

Rider Location Update records the rider's geographic position.

### Attributes

- id
- rider_id
- delivery_id
- latitude
- longitude
- accuracy
- recorded_at

Location updates may be stored at different frequencies depending on rider
state and delivery status.

High-frequency tracking should not unnecessarily overload the primary
database.

Recent location data may be maintained in Redis while important historical
records are persisted.

---

# 14. Delivery Assignment

Delivery Assignment represents the relationship between a Delivery and a Rider.

This is separate from the Delivery entity because a delivery may be offered
to multiple riders before one accepts it.

### Attributes

- id
- delivery_id
- rider_id
- assignment_method
- offered_at
- responded_at
- response
- score

### Assignment methods

- MANUAL
- AUTOMATIC
- AI_RECOMMENDED

### Responses

- PENDING
- ACCEPTED
- REJECTED
- EXPIRED

The assignment entity is important for future dispatch optimization and
machine-learning datasets.

---

# 15. Pricing

Pricing represents the calculated delivery cost.

### Components

- base_fee
- distance_fee
- vehicle_fee
- priority_fee
- demand_adjustment
- discount
- service_fee
- total_amount
- currency

The pricing engine calculates the final amount.

AI may recommend pricing adjustments but does not directly bypass the
pricing engine.

Currency will initially be Nigerian Naira (NGN).

---

# 16. Payment

Payment represents a customer's financial transaction for a delivery.

### Attributes

- id
- delivery_id
- customer_id
- amount
- currency
- method
- status
- provider
- provider_reference
- paid_at
- created_at
- updated_at

### Payment methods

- CARD
- BANK_TRANSFER
- WALLET
- CASH
- OTHER

### Payment status

- PENDING
- PROCESSING
- SUCCESS
- FAILED
- REFUNDED
- CANCELLED

Payment records must be immutable from a financial-audit perspective.

Corrections should be represented through additional transactions or
controlled status transitions rather than destructive updates.

---

# 17. Transaction

Transaction represents a financial ledger event.

A Payment represents the payment process.

A Transaction represents the financial movement.

This separation allows future support for:

- refunds
- rider earnings
- platform commissions
- merchant settlements
- wallet balances
- adjustments

---

# 18. Rider Earnings

Rider earnings represent the amount owed to a Rider for completed deliveries.

### Attributes

- id
- rider_id
- delivery_id
- gross_amount
- platform_commission
- adjustments
- net_amount
- status
- created_at

### Status

- PENDING
- AVAILABLE
- PAID
- DISPUTED

This allows the platform to eventually operate a rider wallet or settlement
system.

---

# 19. Rating

Rating represents feedback following a completed delivery.

A rating may be submitted by:

- Customer → Rider
- Rider → Customer

### Attributes

- id
- delivery_id
- reviewer_id
- reviewed_user_id
- score
- comment
- created_at

Score range:

1–5

Ratings must be associated with an actual completed delivery.

---

# 20. Proof of Delivery

Proof of Delivery verifies successful delivery.

Possible mechanisms:

- OTP
- recipient signature
- photo
- recipient confirmation

### Attributes

- id
- delivery_id
- method
- verification_code
- photo_url
- recipient_name
- verified_at
- created_at

The initial implementation should prioritize OTP-based confirmation.

Photo-based verification can be introduced later.

---

# 21. Notification

Notification represents a system-generated message.

### Channels

- PUSH
- SMS
- EMAIL
- IN_APP

### Examples

- Delivery confirmed
- Rider assigned
- Rider arriving
- Package picked up
- Delivery completed
- Payment successful

---

# 22. Delivery Zone

Delivery Zone represents a geographic operating area.

Zones may be used for:

- pricing
- dispatch
- demand forecasting
- service availability
- analytics

### Attributes

- id
- name
- description
- boundary
- status
- created_at
- updated_at

The boundary will use PostGIS geographic data.

---

# 23. Audit Log

Important business actions should generate audit records.

Examples:

- user suspension
- rider verification
- payment status change
- delivery cancellation
- manual rider assignment
- pricing modification

### Attributes

- id
- actor_user_id
- action
- entity_type
- entity_id
- metadata
- created_at

Audit logs are append-only.

---

# 24. Core Relationships

The primary relationship model is:

User
│
├── Customer
│   ├── Addresses
│   ├── Deliveries
│   └── Payments
│
├── Rider
│   ├── Vehicles
│   ├── Deliveries
│   └── Location Updates
│
└── Merchant
    ├── Addresses
    └── Deliveries


Delivery
│
├── Customer
├── Merchant (optional)
├── Rider (optional until assigned)
├── Pickup Address
├── Destination Address
├── Package
├── Pricing
├── Payment
├── Assignments
├── Location Updates
├── Proof of Delivery
└── Ratings

---

# 25. Initial MVP Scope

The first production-oriented MVP should focus on:

- User authentication
- Customer profiles
- Rider profiles
- Rider verification
- Vehicle registration
- Address management
- Delivery creation
- Pricing calculation
- Rider assignment
- Delivery status management
- Rider GPS tracking
- Payment integration
- Proof of delivery
- Notifications
- Basic ratings
- Admin operations

The following should NOT be implemented initially:

- Advanced AI dispatch
- Dynamic AI pricing
- Demand forecasting
- Fraud ML
- Voice ordering
- Multi-order optimization
- Complex merchant ERP features

These capabilities require operational data and should be introduced after
the core logistics workflow is stable.

---

# 26. Future AI Data Requirements

The domain model intentionally captures operational events required for
future machine-learning systems.

Examples include:

- delivery duration
- pickup waiting time
- rider response time
- assignment score
- rider acceptance/rejection
- cancellation
- distance
- route
- zone
- delivery time
- demand by time
- demand by zone
- payment behaviour
- customer behaviour

These records will eventually support:

- ETA prediction
- rider assignment
- demand forecasting
- fraud detection
- pricing intelligence
- route optimization

The AI layer must consume operational data without becoming the source of
truth for core business transactions.