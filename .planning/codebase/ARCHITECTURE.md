---
last_mapped_commit: 70e6efdf66edc6f597ad79127bb47c778a6098ae
last_mapped_at: 2026-11-11
---
<!-- refreshed: 2026-11-11 -->
# Architecture

**Analysis Date:** 2026-11-11

## System Overview

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│                            Client Layer                                     │
├──────────────────────────────────────┬──────────────────────────────────────┤
│  Flutter Mobile App (Yajman/Pandit)  │      Vite Admin Management Portal    │
│  `frontend/pandit_ssetu/lib/`        │      `admin-portal/src/`             │
└──────────────────┬───────────────────┴──────────────────┬───────────────────┘
                   │ HTTP REST / WebSocket                │ HTTP REST
                   ▼                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        API & Routing Layer (Express)                        │
│  `src/app.ts`, `src/routes/index.ts`, `src/middleware/`                      │
├─────────────────────────────────────────────────────────────────────────────┤
│  Middleware: Correlation ID, CORS, Rate Limit, Auth Token, Zod Validation   │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                    Business Services & Domain Logic                         │
│  `src/services/` (auth, bookings, payments, realtime, panchang, dispatch)   │
└──────────────────┬───────────────────┴──────────────────┬───────────────────┘
                   │                                      │
                   ▼                                      ▼
┌──────────────────────────────────────┐┌─────────────────────────────────────┐
│         PostgreSQL Database          ││             Redis Cache             │
│  Drizzle ORM (`src/db/`)             ││  `ioredis` (`src/config/redis.ts`)  │
│  Tables: users, poojas, bookings     ││  OTP keys, geohash, socket-adapter  │
└──────────────────────────────────────┘└─────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| Server Bootstrap | Initializes HTTP server, database pools, Redis client, and WebSocket engine | `src/server.ts` |
| Express App Core | Configures middleware, security headers, webhooks, and router mounts | `src/app.ts` |
| Route Aggregator | Maps top-level endpoints (`/auth`, `/poojas`, `/bookings`, `/payments`) | `src/routes/index.ts` |
| Auth Controller & Service | Manages phone OTP generation, verification, user creation, and JWT issuance | `src/controllers/auth.controller.ts`, `src/services/auth.service.ts` |
| Bookings Lifecycle Engine | State machine for poojas (REQUESTED -> CONFIRMED -> PUJA_STARTED -> COMPLETED) | `src/controllers/bookings.controller.ts`, `src/services/bookings.service.ts` |
| Real-Time Gateway | Socket.IO broadcasting for live tracking, duty broadcast, and chat events | `src/services/realtime.service.ts` |
| Payment Gateway Integrator | Razorpay order creation, payment verification, and webhook signature validation | `src/controllers/payments.controller.ts`, `src/services/payments.service.ts` |
| Mobile API Client | Centralized Flutter service handling HTTP requests, headers, and token injection | `frontend/pandit_ssetu/lib/services/api_service.dart` |
| Mobile App Router | Declarative GoRouter configuration with role gates and dynamic routes | `frontend/pandit_ssetu/lib/main.dart` |

## Pattern Overview

**Overall:** Layered Modular Monolith with Event-Driven WebSocket Sidecar

**Key Characteristics:**
- Strict separation between HTTP routing, Zod payload validation, and core service business logic
- Dual database model: Relational PostgreSQL (with PostGIS geospatial support) backed by high-speed in-memory Redis
- Remote-driven configuration: UI banners, badges, and layout configured centrally via `/api/v1/app-config`
- Single-responsibility controllers wrapping services via `asyncHandler` error boundary

## Layers

**Presentation Layer (Mobile & Admin Web):**
- Purpose: Provide rich, responsive interfaces for devotees, pandits, and platform administrators
- Location: `frontend/pandit_ssetu/lib/` and `admin-portal/src/`
- Contains: Flutter widgets, screens, models, GoRouter navigation, Vite TS views
- Depends on: Backend REST API (`/api/v1`) and Socket.IO server
- Used by: End users (devotees, acharyas, internal operations team)

**API & Routing Layer:**
- Purpose: Transport, request parsing, authentication checks, schema validation
- Location: `src/routes/`, `src/middleware/`, `src/validators/`
- Contains: Express routers, Zod schema definitions, token guards
- Depends on: Services layer
- Used by: Mobile app, Admin portal, external webhooks

**Domain Services Layer:**
- Purpose: Core business rules, lifecycle state machines, external provider orchestration
- Location: `src/services/`
- Contains: `auth.service.ts`, `bookings.service.ts`, `payments.service.ts`, `realtime.service.ts`, `panchang.service.ts`
- Depends on: Database layer (`src/db/`), Redis (`src/config/redis.ts`), external SDKs
- Used by: Controllers

**Persistence Layer:**
- Purpose: Schema definitions, relational queries, migrations, connection pools
- Location: `src/db/` and `src/config/db.ts`
- Contains: Drizzle ORM schemas (`src/db/schema/`), pg pool
- Depends on: PostgreSQL server
- Used by: Domain services

## Data Flow

### Primary Request Path (Booking a Pooja)

1. **Client Submission:** User selects date, venue, and samagri options in Flutter UI (`frontend/pandit_ssetu/lib/screens/pooja_booking_flow_screen.dart:475`)
2. **API Endpoint:** Invokes `POST /api/v1/bookings` with Bearer JWT (`src/routes/bookings.routes.ts:18`)
3. **Validation & Auth:** `verifyToken` authenticates user; `validateBody(createBookingSchema)` verifies fields (`src/middleware/verify-token.ts`, `src/validators/bookings.validator.ts`)
4. **Service Execution:** `createBooking()` calculates pricing, inserts row into `bookings`, and notifies eligible Acharyas (`src/services/bookings.service.ts`)
5. **Real-time Broadcast:** Socket.IO emits `booking_request` to nearby pandits via Redis geohash room (`src/services/realtime.service.ts`)
6. **Response:** HTTP 201 returns booking details and payment order instructions to mobile client

### Secondary Flow Name (OTP Authentication)

1. **OTP Request:** Mobile app posts phone number to `POST /api/v1/auth/request-otp` (`src/controllers/auth.controller.ts`)
2. **Generation & Storage:** `createOtp()` stores 6-digit code in Redis under `otp:<normalized_phone>` with 300s TTL (`src/services/otp.service.ts:34`)
3. **SMS Dispatch:** `sendSmsOtp()` dispatches SMS via provider (or returns mock OTP in development) (`src/services/sms.service.ts`)
4. **OTP Verification:** User submits OTP to `POST /api/v1/auth/verify-otp`; verified atomically and consumed from Redis (`src/services/otp.service.ts:53`)
5. **Session Signing:** JWT signed and returned with user profile (`src/services/jwt.service.ts`)

**State Management:**
- Flutter: Local widget state (`StatefulWidget`) coordinated with `SharedPreferences` for auth session and `CartService` for cart items
- Admin: Reactive DOM event listeners with centralized `admin-portal/src/api.ts` state

## Key Abstractions

**Repository / Database Client:**
- Purpose: Type-safe SQL querying via Drizzle ORM
- Examples: `src/db/index.ts`, `src/db/schema/`
- Pattern: Active query builder with prepared statements

**Asynchronous Route Handler:**
- Purpose: Standardized try-catch wrapper ensuring unhandled rejections reach Express error middleware
- Examples: `src/middleware/async-handler.ts`
- Pattern: Decorator / Higher-order function

**Unified API Response:**
- Purpose: Consistent payload envelope `{ success: true, data: ... }` or `{ success: false, error: ... }`
- Examples: `src/utils/response.ts`
- Pattern: Enveloping factory

## Entry Points

**Backend HTTP / WebSocket Server:**
- Location: `src/server.ts`
- Triggers: `npm run dev` or `npm start`
- Responsibilities: Tests DB connection, initializes HTTP and WebSocket listeners on port 5000

**Admin Management Console:**
- Location: `admin-portal/src/main.ts`
- Triggers: Browser loading `admin-portal/index.html`
- Responsibilities: Verifies admin auth token, boots dashboard navigation tabs

**Mobile Application:**
- Location: `frontend/pandit_ssetu/lib/main.dart`
- Triggers: Android/iOS application launch
- Responsibilities: Initializes GoRouter, loads remote AppUiConfig, renders role selection or home view

## Architectural Constraints

- **Threading:** Node.js single-threaded asynchronous event loop; CPU-intensive astronomical ephemeris runs inline with optimized Math algorithms
- **Global state:** Database pool (`src/config/db.ts`) and Redis client (`src/config/redis.ts`) are singletons initialized on server startup
- **Circular imports:** Clean unidirectional hierarchy: `routes -> controllers -> services -> db/schema`

## Anti-Patterns

### Concurrent OTP Verification Race Condition (Resolved)
**What happens:** Client firing multiple concurrent verification requests for the same single-use OTP code.
**Why it's wrong:** Single-use Redis key is destroyed on the first read (`redis.del`), causing the second simultaneous thread to return `INVALID_OTP`.
**Do this instead:** Apply an `_isLoading` guard and clear OTP focus node before dispatching API call (`frontend/pandit_ssetu/lib/screens/pandit_login_screen.dart`).

### Raw SQL Injection Risk (Avoided)
**What happens:** Concatenating user strings directly into SQL queries.
**Why it's wrong:** Vulnerable to SQL injection.
**Do this instead:** Always use Drizzle ORM parameterized query builders (`eq`, `ilike`, `and`) as done in `src/controllers/products.controller.ts`.

## Error Handling

**Strategy:** Centralized domain exception bubbling to Express error handler.

**Patterns:**
- Custom `AppError` class carrying HTTP status code, machine-readable error string, and human-readable message (`src/utils/api-error.ts`)
- Validation errors caught at router level by Zod middleware returning HTTP 400 with field issues (`src/middleware/async-handler.ts`)

## Cross-Cutting Concerns

**Logging:** Pino asynchronous JSON logger tagging correlation IDs (`src/utils/logger.ts`)
**Validation:** Zod schemas applied on queries, parameters, and bodies (`src/validators/`)
**Authentication:** Stateless JWT bearer tokens with verification middleware (`src/middleware/verify-token.ts`)

---

*Architecture analysis: 2026-11-11*
