1.1 System vision

The platform is an on-demand logistics and delivery platform initially designed for Kano State, Nigeria.

The platform connects:

Customers
    │
    ├──────────────┐
    │              │
    ▼              ▼
Merchants       Delivery
    │              │
    └──────┬───────┘
           ▼
         Riders
           │
           ▼
      Platform
           │
     ┌─────┴─────┐
     ▼           ▼
 Operations      AI

The platform should eventually support:

individual customers
online sellers
physical merchants
restaurants
pharmacies
SMEs
corporate deliveries
independent riders
fleet operators

We should not implement every category initially. The architecture needs to support them without forcing us to build them on day one.

2. Architectural style

I recommend:

Modular Monolith → Service-Oriented Evolution

This is important.

We're not starting with microservices.

Our first backend will be:

NestJS
   │
   ├── Auth Module
   ├── Users Module
   ├── Customers Module
   ├── Riders Module
   ├── Merchants Module
   ├── Deliveries Module
   ├── Dispatch Module
   ├── Pricing Module
   ├── Payments Module
   ├── Tracking Module
   ├── Notifications Module
   └── Admin Module

One deployable backend.

Later, if scale demands it:

NestJS
   │
   ├── Delivery Service
   ├── Dispatch Service
   ├── Payment Service
   ├── Notification Service
   └── AI Services

This prevents us from creating distributed-systems problems before we have customers.

3. Client architecture

We'll have three primary interfaces.

Customer

Flutter:

Customer Mobile
├── Authentication
├── Home
├── Create Delivery
├── Address Management
├── Price Estimate
├── Order Tracking
├── Payment
├── Delivery History
├── Notifications
└── Profile
Rider

Flutter:

Rider Mobile
├── Authentication
├── Verification
├── Availability
├── Delivery Requests
├── Active Delivery
├── Navigation
├── Earnings
├── Delivery History
└── Profile
Operations/Admin

Next.js:

Admin Dashboard
├── Overview
├── Deliveries
├── Live Map
├── Riders
├── Customers
├── Merchants
├── Payments
├── Pricing
├── Zones
├── Reports
├── AI Insights
└── System Settings
4. Backend architecture

The backend is the central system.

                    API
                     │
        ┌────────────┼────────────┐
        │            │            │
    Customer       Rider        Admin
        │            │            │
        └────────────┼────────────┘
                     ▼
                NestJS API
                     │
     ┌───────────────┼────────────────┐
     │               │                │
 Business         Real-time        Background
 Logic            Services         Jobs
     │               │                │
     ▼               ▼                ▼
 PostgreSQL       WebSocket         Redis
 + PostGIS
5. Core backend modules
Authentication

Responsible for:

registration
login
JWT
refresh tokens
password reset
role/permission management

Roles:

CUSTOMER
RIDER
MERCHANT
ADMIN
OPERATIONS

We may eventually add:

SUPER_ADMIN
FINANCE
SUPPORT

but not yet.

6. User module

A user represents the identity.

User
├── id
├── phone
├── email
├── password_hash
├── role
├── status
├── created_at
└── updated_at

Then specialized profiles:

User
 ├── CustomerProfile
 ├── RiderProfile
 └── MerchantProfile

This is preferable to creating completely separate authentication systems for every user type.

7. Delivery module

This is the heart of the business.

A delivery contains:

Delivery
├── customer
├── merchant
├── rider
├── pickup
├── destination
├── package
├── pricing
├── payment
├── status
├── timestamps
└── proof_of_delivery
Delivery status

I recommend a controlled state machine:

REQUESTED
    ↓
QUOTED
    ↓
CONFIRMED
    ↓
SEARCHING_RIDER
    ↓
RIDER_ASSIGNED
    ↓
RIDER_ACCEPTED
    ↓
ARRIVING_PICKUP
    ↓
PICKED_UP
    ↓
IN_TRANSIT
    ↓
ARRIVING_DESTINATION
    ↓
DELIVERED

Failure states:

CANCELLED
FAILED
EXPIRED

We should never allow arbitrary status changes.

For example, you shouldn't be able to go:

REQUESTED → DELIVERED

because some developer decided testing was optional.

8. Location architecture

This is critical for our platform.

We'll use:

PostgreSQL + PostGIS

Locations will store geographic coordinates:

latitude
longitude

and PostGIS will allow queries such as:

Find riders within 3 km of this pickup location.

Conceptually:

Pickup
   │
   ▼
PostGIS
   │
   ├── Rider A: 1.2 km
   ├── Rider B: 2.1 km
   ├── Rider C: 4.7 km
   └── Rider D: 0.8 km

This will eventually feed the dispatch engine.

9. Real-time architecture

We need real-time updates for:

rider location
delivery status
order assignment
customer tracking

We'll use:

WebSockets

Conceptually:

Rider App
   │
   │ GPS
   ▼
NestJS WebSocket Gateway
   │
   ├── Redis
   │
   └── Customer App

The customer sees the rider moving without refreshing the page like it's 2007.

10. Redis

Redis will handle fast-changing/transient information.

Potential uses:

Redis
├── rider online status
├── latest rider location
├── active delivery state
├── caching
├── queues
└── rate limiting

We shouldn't use Redis as our permanent database.

PostgreSQL remains the source of truth.

11. Payment architecture

Payments need to be isolated.

Customer
   ↓
Create delivery
   ↓
Calculate price
   ↓
Payment
   ↓
Payment Provider
   ↓
Webhook
   ↓
Payment Service
   ↓
Delivery confirmed

We should design the payment system around a provider abstraction.

For example:

PaymentService
      │
      ├── Provider A
      ├── Provider B
      └── Cash on Delivery

That means we can change payment providers without rewriting the entire delivery system.

12. Pricing engine

Pricing should also be its own module.

Initially:

Price =
Base Fee
+ Distance Fee
+ Service Fee

Eventually:

Price =
Base Fee
+ Distance
+ Vehicle
+ Demand
+ Time
+ Zone
+ Package
+ Priority

AI can eventually provide recommendations, but the pricing engine owns the final calculation.

13. AI architecture

AI gets its own service.

NestJS
   │
   ▼
AI Gateway
   │
   ▼
Python FastAPI
   │
   ├── ETA Model
   ├── Dispatch Model
   ├── Demand Forecast
   ├── Fraud Detection
   └── Pricing Intelligence

LLM features are separate:

AI Service
   │
   ├── ML Models
   │
   └── LLM Integration
        ├── Assistant
        ├── Hausa NLP
        └── Analytics

The core platform must continue working if the AI service is unavailable.

That's a hard architectural rule.

14. Data architecture

Our primary database:

PostgreSQL
       │
       ├── Users
       ├── Riders
       ├── Merchants
       ├── Deliveries
       ├── Payments
       ├── Locations
       ├── Pricing
       └── Operational data

Then AI data:

Operational Database
       ↓
Data Pipeline
       ↓
ML Dataset
       ↓
Model Training
       ↓
Model Registry
       ↓
Production Model

Initially we can keep this simple.

We don't need a data lake because we have approximately zero million deliveries at the moment.

15. Security architecture

Minimum requirements:

Authentication
JWT access tokens
refresh tokens
secure password hashing
role-based authorization
API
validation
rate limiting
CORS
request logging
centralized error handling
Payments
never store raw card information
verify payment webhooks
idempotency keys
Secrets

Never store:

API keys
JWT secrets
database passwords
payment credentials

inside Git.

16. Infrastructure

Development:

Docker Compose
│
├── PostgreSQL + PostGIS
├── Redis
├── NestJS
└── Python AI

Production later:

Cloud
│
├── Application
├── PostgreSQL
├── Redis
├── Object Storage
├── Monitoring
└── CDN

We don't need to choose AWS vs Azure vs DigitalOcean today.

That's an implementation decision after the product architecture is stable.

17. The complete architecture

The big picture:

                 ┌─────────────────────┐
                 │   CUSTOMER FLUTTER  │
                 └──────────┬──────────┘
                            │
                 ┌──────────▼──────────┐
                 │     NESTJS API      │
                 │                     │
                 │ Auth                │
                 │ Users               │
                 │ Deliveries          │
                 │ Dispatch            │
                 │ Pricing             │
                 │ Payments            │
                 │ Tracking            │
                 │ Notifications       │
                 └──────┬───────┬──────┘
                        │       │
             ┌──────────┘       └──────────┐
             ▼                             ▼
      ┌─────────────┐               ┌─────────────┐
      │ PostgreSQL  │               │    Redis    │
      │ + PostGIS   │               │             │
      └─────────────┘               └─────────────┘
             │
             │
      ┌──────▼──────────┐
      │   AI SERVICE    │
      │ Python/FastAPI  │
      ├─────────────────┤
      │ ETA             │
      │ Dispatch        │
      │ Demand          │
      │ Fraud           │
      │ Pricing         │
      └─────────────────┘

       ┌───────────────────┐
       │   RIDER FLUTTER   │
       └───────────────────┘

       ┌───────────────────┐
       │    ADMIN NEXT     │
       └───────────────────┘
The architecture principle I want us to lock in

There are three layers of intelligence:

Layer 1: Deterministic business logic
Payment validation
Delivery state
Permissions
Pricing rules
Transactions
Layer 2: Optimization
Routing
Dispatch
Batching
Resource allocation
Layer 3: Machine intelligence
ETA prediction
Demand forecasting
Fraud detection
Behavior prediction
Natural language

That separation is important. AI should enhance the logistics engine, not become the logistics engine.