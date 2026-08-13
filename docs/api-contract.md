# API Contract Specification

## 1. Purpose

This document defines the HTTP API contract for the Kano Delivery Platform.

The API provides a stable interface between:

- Customer Mobile Application
- Rider Mobile Application
- Admin Dashboard
- Backend Services
- AI Services
- Payment Providers
- Notification Providers

The initial API follows REST principles.

---

# 2. Base URL

Development:

http://localhost:3000/api/v1

Production:

https://api.<production-domain>/api/v1

The production domain will be finalized before deployment.

---

# 3. API Versioning

The API uses URL-based versioning:

/api/v1

Future breaking changes will use:

/api/v2

Existing versions should remain available during controlled migration
periods where practical.

---

# 4. Response Format

Successful responses should follow a consistent structure.

Example:

{
  "success": true,
  "data": {},
  "meta": {}
}

Errors:

{
  "success": false,
  "error": {
    "code": "DELIVERY_NOT_FOUND",
    "message": "Delivery was not found."
  }
}

The API must not expose internal stack traces or database errors to clients.

---

# 5. Authentication

Authentication uses:

- Access token
- Refresh token

Access tokens are short-lived.

Refresh tokens are used to obtain new access tokens.

Protected requests include:

Authorization: Bearer <access_token>

---

# 6. Authentication Endpoints

## Register

POST /auth/register

Request:

{
  "phone": "+234XXXXXXXXXX",
  "email": "user@example.com",
  "password": "password",
  "role": "CUSTOMER"
}

Response:

{
  "success": true,
  "data": {
    "user": {},
    "accessToken": "...",
    "refreshToken": "..."
  }
}

---

## Login

POST /auth/login

Request:

{
  "phone": "+234XXXXXXXXXX",
  "password": "password"
}

---

## Refresh Token

POST /auth/refresh

Request:

{
  "refreshToken": "..."
}

---

## Logout

POST /auth/logout

Authenticated.

---

## Forgot Password

POST /auth/forgot-password

Request:

{
  "phone": "+234XXXXXXXXXX"
}

---

## Reset Password

POST /auth/reset-password

Request:

{
  "token": "...",
  "password": "new-password"
}

---

# 7. User Endpoints

## Get Current User

GET /users/me

Authenticated.

---

## Update Profile

PATCH /users/me

Authenticated.

Request:

{
  "firstName": "Usman",
  "lastName": "Adamu"
}

---

# 8. Customer Endpoints

## Get Customer Profile

GET /customers/me

---

## Update Customer Profile

PATCH /customers/me

---

# 9. Address Endpoints

## List Addresses

GET /addresses

Authenticated.

Optional query parameters:

- type
- page
- limit

---

## Create Address

POST /addresses

Request:

{
  "label": "Home",
  "addressLine": "Example Street",
  "area": "Nassarawa",
  "city": "Kano",
  "state": "Kano",
  "latitude": 12.0022,
  "longitude": 8.5919,
  "instructions": "Near the main gate"
}

---

## Get Address

GET /addresses/{addressId}

---

## Update Address

PATCH /addresses/{addressId}

---

## Delete Address

DELETE /addresses/{addressId}

Deletion should be prevented where the address is required for historical
records.

---

# 10. Delivery Endpoints

## Create Delivery

POST /deliveries

Authenticated customer or merchant.

Request:

{
  "pickup": {
    "addressId": "...",
    "addressLine": "...",
    "area": "...",
    "city": "Kano",
    "state": "Kano",
    "latitude": 12.0022,
    "longitude": 8.5919,
    "instructions": "..."
  },
  "destination": {
    "addressLine": "...",
    "area": "...",
    "city": "Kano",
    "state": "Kano",
    "latitude": 12.0150,
    "longitude": 8.5400,
    "instructions": "..."
  },
  "package": {
    "category": "ELECTRONICS",
    "description": "Mobile phone",
    "quantity": 1,
    "estimatedValue": 150000,
    "weightKg": 1.0,
    "size": "SMALL",
    "fragile": true
  },
  "priority": "STANDARD"
}

The backend creates immutable location snapshots.

---

# 11. Get Delivery Quote

POST /deliveries/quote

Request:

{
  "pickup": {
    "latitude": 12.0022,
    "longitude": 8.5919
  },
  "destination": {
    "latitude": 12.0150,
    "longitude": 8.5400
  },
  "vehicleType": "MOTORCYCLE",
  "priority": "STANDARD"
}

Response:

{
  "success": true,
  "data": {
    "distanceKm": 7.2,
    "estimatedDurationMinutes": 24,
    "pricing": {
      "baseFee": 500,
      "distanceFee": 720,
      "serviceFee": 50,
      "totalAmount": 1270,
      "currency": "NGN"
    },
    "expiresAt": "..."
  }
}

The quote is an estimate.

The final price is determined by the pricing engine according to the
applicable pricing rules.

---

# 12. Confirm Delivery

POST /deliveries/{deliveryId}/confirm

Authenticated.

The backend verifies:

- valid delivery state
- valid quote
- payment requirements
- service availability

---

# 13. Get Delivery

GET /deliveries/{deliveryId}

Access is restricted to authorized participants.

---

# 14. List Deliveries

GET /deliveries

Query parameters:

- status
- page
- limit
- from
- to
- sort

Example:

GET /deliveries?status=DELIVERED&page=1&limit=20

---

# 15. Cancel Delivery

POST /deliveries/{deliveryId}/cancel

Request:

{
  "reason": "CUSTOMER_REQUEST"
}

Cancellation rules depend on delivery state.

A delivered delivery cannot be cancelled.

---

# 16. Rider Assignment

## Get Available Riders

GET /dispatch/available-riders

Admin/operations only.

Query:

- latitude
- longitude
- radiusKm

---

## Assign Rider

POST /dispatch/deliveries/{deliveryId}/assign

Request:

{
  "riderId": "..."
}

Admin/operations only.

---

## Rider Accepts Delivery

POST /rider/deliveries/{deliveryId}/accept

Authenticated rider.

---

## Rider Rejects Delivery

POST /rider/deliveries/{deliveryId}/reject

Request:

{
  "reason": "TOO_FAR"
}

---

# 17. Rider Availability

## Update Availability

PATCH /rider/availability

Request:

{
  "status": "ONLINE"
}

Allowed values:

- ONLINE
- OFFLINE
- UNAVAILABLE

A rider cannot become ONLINE unless required verification requirements
are satisfied.

---

# 18. Rider Location

POST /rider/location

Request:

{
  "latitude": 12.0022,
  "longitude": 8.5919,
  "accuracy": 5
}

Authenticated rider.

The backend validates location updates before processing them.

Recent location may be stored in Redis.

Historical location data may be persisted asynchronously.

---

# 19. Customer Tracking

GET /deliveries/{deliveryId}/tracking

Response:

{
  "deliveryId": "...",
  "status": "IN_TRANSIT",
  "rider": {
    "id": "...",
    "name": "...",
    "rating": 4.8
  },
  "location": {
    "latitude": 12.005,
    "longitude": 8.580
  },
  "etaMinutes": 11
}

ETA may initially be deterministic.

AI-powered ETA can be introduced later without changing the endpoint
contract.

---

# 20. Real-Time Events

REST is used for standard operations.

WebSockets are used for real-time updates.

Example namespace:

/realtime

Events:

delivery.status.updated

delivery.rider.assigned

rider.location.updated

delivery.eta.updated

notification.created

---

# 21. Delivery Status Updates

Rider actions trigger controlled state transitions.

Examples:

POST /rider/deliveries/{deliveryId}/arriving-pickup

POST /rider/deliveries/{deliveryId}/picked-up

POST /rider/deliveries/{deliveryId}/arriving-destination

POST /rider/deliveries/{deliveryId}/delivered

The backend validates every transition.

Clients cannot directly PATCH:

status = DELIVERED

---

# 22. Proof of Delivery

## Request Delivery OTP

POST /deliveries/{deliveryId}/proof/request

---

## Verify OTP

POST /deliveries/{deliveryId}/proof/verify

Request:

{
  "code": "123456"
}

The backend validates the hashed verification code.

---

# 23. Payment Endpoints

## Create Payment

POST /payments

Request:

{
  "deliveryId": "...",
  "method": "CARD"
}

Response:

{
  "paymentId": "...",
  "status": "PENDING",
  "paymentUrl": "..."
}

The payment URL depends on the selected payment provider.

---

# 24. Payment Webhook

POST /payments/webhook/{provider}

This endpoint is called by the payment provider.

Requirements:

- signature verification
- idempotency
- event validation
- transaction consistency

The endpoint must not trust client-submitted payment status.

---

# 25. Payment Status

GET /payments/{paymentId}

Authenticated.

---

# 26. Ratings

## Create Rating

POST /deliveries/{deliveryId}/rating

Request:

{
  "score": 5,
  "comment": "Fast and professional"
}

The backend validates that:

- delivery is completed
- reviewer participated in delivery
- reviewer has not already submitted the rating

---

# 27. Notifications

## List Notifications

GET /notifications

Query:

- page
- limit
- unread

---

## Mark Notification Read

PATCH /notifications/{notificationId}/read

---

# 28. Rider Earnings

## Get Earnings

GET /rider/earnings

Query:

- from
- to
- page
- limit

---

## Get Earnings Summary

GET /rider/earnings/summary

Response:

{
  "gross": 150000,
  "commission": 15000,
  "adjustments": 0,
  "net": 135000,
  "currency": "NGN"
}

---

# 29. Admin Endpoints

Admin endpoints use a separate namespace.

GET /admin/dashboard

GET /admin/deliveries

GET /admin/riders

GET /admin/customers

GET /admin/merchants

GET /admin/payments

GET /admin/analytics

GET /admin/zones

---

# 30. Rider Verification

## Submit Verification

POST /rider/verification

Documents and information required will be determined by operational
requirements.

---

## Review Verification

POST /admin/riders/{riderId}/verification

Request:

{
  "decision": "APPROVE",
  "reason": "Documents verified"
}

Admin/operations only.

---

# 31. Delivery Zones

## List Zones

GET /zones

---

## Check Service Availability

POST /zones/check

Request:

{
  "latitude": 12.0022,
  "longitude": 8.5919
}

Response:

{
  "available": true,
  "zone": {
    "id": "...",
    "name": "Kano Central"
  }
}

---

# 32. Error Codes

Standard error codes include:

AUTH_INVALID_CREDENTIALS

AUTH_UNAUTHORIZED

AUTH_FORBIDDEN

USER_NOT_FOUND

VALIDATION_ERROR

DELIVERY_NOT_FOUND

DELIVERY_INVALID_STATUS

DELIVERY_CANNOT_CANCEL

RIDER_NOT_AVAILABLE

RIDER_NOT_VERIFIED

ASSIGNMENT_NOT_FOUND

PAYMENT_FAILED

PAYMENT_NOT_FOUND

PAYMENT_ALREADY_PROCESSED

QUOTE_EXPIRED

ZONE_NOT_SUPPORTED

RATE_LIMIT_EXCEEDED

INTERNAL_ERROR

---

# 33. HTTP Status Codes

200 OK

Successful request.

201 Created

Resource successfully created.

204 No Content

Successful operation without response body.

400 Bad Request

Invalid request.

401 Unauthorized

Authentication required or invalid.

403 Forbidden

Authenticated but not authorized.

404 Not Found

Resource does not exist.

409 Conflict

Request conflicts with current state.

422 Unprocessable Entity

Validation or business rule failure.

429 Too Many Requests

Rate limit exceeded.

500 Internal Server Error

Unexpected server-side failure.

---

# 34. Pagination

List endpoints use:

page

limit

Example:

GET /deliveries?page=2&limit=20

Response:

{
  "success": true,
  "data": [],
  "meta": {
    "page": 2,
    "limit": 20,
    "total": 150,
    "totalPages": 8
  }
}

Maximum page size should be enforced by the backend.

---

# 35. Filtering and Sorting

List endpoints should support controlled filtering.

Example:

GET /deliveries?status=IN_TRANSIT&sort=-createdAt

Only approved filter fields may be used.

Clients must not submit arbitrary database field names.

---

# 36. Idempotency

The following operations require idempotency protection:

- payment creation
- payment webhooks
- delivery confirmation
- rider assignment
- proof-of-delivery verification

Clients may provide:

Idempotency-Key: <unique-key>

The backend must prevent duplicate business operations.

---

# 37. Rate Limiting

Rate limiting must be applied to:

- authentication endpoints
- password reset
- OTP requests
- payment endpoints
- location updates
- public APIs

Limits will be defined during implementation and load testing.

---

# 38. API Security

The API must implement:

- HTTPS in production
- JWT authentication
- role-based authorization
- request validation
- rate limiting
- secure headers
- CORS policy
- webhook signature verification
- audit logging
- input sanitization

---

# 39. API Documentation

The backend should expose OpenAPI/Swagger documentation during development.

Development:

/api/docs

Production access should be restricted or disabled according to security
requirements.

---

# 40. API Design Principle

The API should represent business operations rather than directly exposing
database operations.

Good:

POST /deliveries/{id}/cancel

Bad:

PATCH /deliveries/{id}

{
  "status": "CANCELLED"
}

Business rules belong to the backend.

Clients request actions.

The backend decides whether those actions are valid.