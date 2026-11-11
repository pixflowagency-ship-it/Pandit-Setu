---
last_mapped_commit: 7f07066cb9c902c194425d994e226c56bd6ba635
last_mapped_at: 2026-11-11
---
# External Integrations

**Analysis Date:** 2026-11-11

## APIs & External Services

**Payment Gateway:**
- Razorpay - Payment order creation, mobile checkout, UPI intent, and webhook verification
  - SDK/Client: `razorpay` (Node.js) in `src/services/payments.service.ts`, `razorpay_flutter` (Flutter) in `frontend/pandit_ssetu/lib/screens/pooja_booking_flow_screen.dart`
  - Auth: `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`

**SMS & OTP Delivery:**
- Fast2SMS / Mock OTP Engine - SMS delivery for devotee and pandit mobile verification
  - Client: `src/services/sms.service.ts`
  - Auth: `FAST2SMS_API_KEY` (in development, mock OTP fallback is returned in API responses to enable offline testing)

**Real-Time Audio / Video Streaming:**
- Agora RTC Engine - Low-latency video consultations and remote virtual pooja ceremonies
  - SDK/Client: `agora-token` in `src/services/agora.service.ts`
  - Auth: `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE`

**Push Notifications:**
- Firebase Cloud Messaging (FCM) - Background alerts for incoming pooja allocations, tracking updates, and chat messages
  - SDK/Client: `firebase-admin` in `src/services/notification.service.ts`
  - Auth: `FIREBASE_SERVICE_ACCOUNT_PATH` or `FIREBASE_SERVICE_ACCOUNT_BASE64`

**Geocoding & Nearby Temples:**
- Google Places API - Discovery of nearby Hindu temples, darshan timings, and location geocoding
  - Client: `src/services/places.service.ts`
  - Auth: `GOOGLE_PLACES_API_KEY`

**Vedic Astronomical Calculations:**
- Internal Offline Solar/Lunar Ephemeris Engine (NOAA solar & Brown's lunar algorithms) in `src/services/panchang.service.ts` with optional external API provider fallback (`PANCHANG_API_KEY`, `PANCHANG_PROVIDER_URL`)

## Data Storage

**Databases:**
- PostgreSQL 15+ with PostGIS
  - Connection: `DATABASE_URL` / `TEST_DATABASE_URL`
  - Client: `drizzle-orm` with `pg` (node-postgres connection pool in `src/config/db.ts`)
  - Schemas: `src/db/schema/` (tables: `users`, `pandits`, `poojas`, `samagri_items`, `products`, `bookings`, `consultations`, `kundli_orders`, `product_orders`, `app_ui_configs`, etc.)

**File Storage:**
- Local filesystem / Static Asset Serving (`public/uploads`) with optional S3 cloud upload adapter capability
- Audio mantra voice recordings stored in `/uploads/mantras/`

**Caching:**
- Redis 7+
  - Connection: `REDIS_URL` (handled via `ioredis` in `src/config/redis.ts`)
  - Usage: OTP temporary cache (`otp:<phone>`), Pandit live coordinate geohashes (`pandit:geo`), Socket.IO horizontal clustering adapter (`@socket.io/redis-adapter`)

## Authentication & Identity

**Auth Provider:**
- Custom JWT & Role-Based Access Control (RBAC)
  - Implementation: Phone + 6-digit OTP verification flow for both Yajman and Pandit roles in `src/services/auth.service.ts`
  - Admin Authentication: Email/password with bcrypt hashing and JWT tokens in `src/controllers/admin-auth.controller.ts`
  - Client token handling: SharedPreferences on Android/iOS (`frontend/pandit_ssetu/lib/services/api_service.dart`) and localStorage on Web Admin (`admin-portal/src/auth.ts`)

## Monitoring & Observability

**Error Tracking:**
- Structured error handling middleware in `src/middleware/error-handler.ts` with centralized logging and HTTP status formatting

**Logs:**
- Pino asynchronous logger (`src/utils/logger.ts`) producing JSON lines in production and formatted logs via `pino-pretty` during local development
- Request correlation tracking via `x-request-id` header generated in `src/app.ts`

## CI/CD & Deployment

**Hosting:**
- Backend: Standalone Linux VPS or Docker containerized environment (`Dockerfile`)
- Admin Portal: Static SPA hosting using Vite production bundle (`admin-portal/dist/`)
- Mobile Application: Google Play Store Release APK/AAB (`frontend/pandit_ssetu/build/app/outputs/flutter-apk/`)

**CI Pipeline:**
- Vitest suite (`npm test`), TypeScript verification (`npm run typecheck`), and Flutter test runner (`flutter test`)

## Environment Configuration

**Required env vars:**
- `PORT` - HTTP listening port (5000)
- `DATABASE_URL` - PostgreSQL connection string
- `REDIS_URL` - Redis URI
- `JWT_SECRET` - Authentication signing secret
- `RAZORPAY_KEY_ID` & `RAZORPAY_KEY_SECRET` - Gateway keys
- `AGORA_APP_ID` & `AGORA_APP_CERTIFICATE` - Live stream keys

**Secrets location:**
- Stored exclusively in local non-committed `.env` files (referenced by `.env.example`)

## Webhooks & Callbacks

**Incoming:**
- `POST /api/v1/payments/webhook` - Handled by `src/controllers/payments.controller.ts`, parsed via raw stream to verify Razorpay cryptographic HMAC SHA256 signature before processing `payment.captured` and `order.paid` events

**Outgoing:**
- Socket.IO broadcast events: `booking_request`, `booking_accepted`, `pandit_location_updated`, `pooja_status_changed` in `src/services/realtime.service.ts`

---

*Integration audit: 2026-11-11*
