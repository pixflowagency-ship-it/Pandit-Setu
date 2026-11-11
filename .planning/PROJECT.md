# SARV MANGAL (SERV MANGAL) — Production Delivery & Hardening

## What This Is

SARV MANGAL is an end-to-end devotional and Vedic ritual services platform connecting devotees (Yajman) with verified Vedic priests (Pandit / Acharya). The platform consists of a cross-platform Flutter Android application, an Express/TypeScript REST and WebSocket backend, a PostgreSQL database with PostGIS geospatial capabilities, a Redis session/caching layer, and a Vite-based operational Admin Portal.

This project milestone focuses entirely on technical auditing, fixing existing application bugs, validating all core user journeys on physical Android hardware, and preparing the complete platform for client production handover.

## Core Value

A reliable, secure, and production-tested mobile-and-backend platform where devotees can seamlessly book authentic Vedic rituals, consult with Acharyas, and order sacred samagri, with 100% verified authentication and booking reliability.

## Business Context

- **Customer**: Devotees (Yajman) booking rituals and purchasing samagri; Vedic priests (Pandit) receiving duty allocations; Administrators managing platform operations.
- **Revenue model**: Commission on doorstep and online pooja bookings, dakshina offerings, astrological consultations, handmade kundli generation, and devotional store products.
- **Success metric**: Zero authentication and booking drop-offs; successful end-to-end user journeys verified on physical Android hardware.

## Requirements

### Validated

<!-- Shipped and confirmed existing capabilities in codebase -->

- ✓ Express 5 & Node.js backend infrastructure with correlation IDs and health endpoints — existing
- ✓ PostgreSQL schema with PostGIS geospatial tables (users, pandits, poojas, samagri_items, products, bookings) — existing
- ✓ Drizzle ORM models, relations, and migration journal — existing
- ✓ Complete Pooja catalogue (26 rituals across 6 categories) and Samagri store (1,267 products + 156 ritual items) imported from client master workbooks — existing
- ✓ Dedicated Samagri API (`/api/v1/samagri`) with category filtering and search — existing
- ✓ Vite + TypeScript Admin Portal dashboard with tabs for overview, pandits, bookings, poojas, and UI editor — existing
- ✓ Socket.IO real-time bidirectional gateway with Redis clustering adapter for live pandit duty dispatch — existing
- ✓ Flutter Android application package (`com.sarvmangal.app`) building and launching on physical devices — existing

### Active

<!-- Scope for this production delivery cycle -->

#### Priority 1: Critical Authentication & Session Blockers
- [ ] Fix Pandit OTP API connection timeout (eliminate incorrect `10.0.2.2` fallback on physical Android devices)
- [ ] Fix Pandit OTP verification returning `INVALID_OTP`
- [ ] Ensure Yajman and Pandit authentication consistency across all client platforms
- [ ] Fix profile update returning "Session expired"
- [ ] Fix saved address creation and update returning "Session expired"
- [ ] Fix checkout displaying "Login Required" when user is already logged in
- [ ] Fix booking confirmation authentication failures and token persistence

#### Priority 2: Core Application Journey Verification
- [ ] Verify Pooja catalogue, Vedic details modal, and category loading
- [ ] Verify Pooja Samagri selection and dynamic item rendering in booking Step 2
- [ ] Verify end-to-end booking creation and nearby Pandit dispatch/allocation
- [ ] Verify booking lifecycle status progression (`REQUESTED` -> `CONFIRMED` -> `PUJA_STARTED` -> `COMPLETED`)
- [ ] Verify user profile, favorite Acharyas, and saved address management
- [ ] Verify Pandit onboarding, document upload (Aadhaar/PAN), and KYC verification desk
- [ ] Verify Admin Portal tab workflows and live data display
- [ ] Verify bilingual (Hindi and English) language switching across all screens

#### Priority 3: Kundli & Panchang Accuracy Audit
- [ ] Audit built-in astronomical calculation engine (solar, lunar, planetary positions)
- [ ] Verify birth details, location geocoding, and timezone handling
- [ ] Validate Lagna chart, house calculation, and Ayanamsha (Lahiri) accuracy against trusted Vedic references
- [ ] Validate Nakshatra, Rashi, Tithi, Yoga, and Karana calculations
- [ ] Validate Dosha analysis (Manglik, Kaal Sarp, Pitru) and favorable muhurta timings without fabricating unverified results

#### Priority 4: Payments & External Integrations Audit
- [ ] Audit Razorpay order creation, mobile checkout integration, and HMAC SHA256 webhook signature validation
- [ ] Audit Fast2SMS / OTP integration and define client production DLT SMS template requirements
- [ ] Audit Firebase Cloud Messaging (FCM) background push notifications
- [ ] Audit Google Places API integration for nearby temples
- [ ] Audit Redis session store and geohash spatial rooms
- [ ] Audit audio mantra recording and document file uploads

#### Priority 5: Production Hardening & Release Handover
- [ ] Audit authentication & RBAC security (token expiration, role enforcement)
- [ ] Verify API rate limiting, CORS whitelist, and HTTP security headers
- [ ] Verify database connection pooling, indexing, and migration safety
- [ ] Inspect repository for existing Android keystore configurations without exposing secrets
- [ ] Prepare secure release keystore configuration plan for client confirmation
- [ ] Generate clean, verified production release APK/AAB for client handover

### Out of Scope

<!-- Explicit boundaries to prevent scope creep -->

- Rebuilding application from scratch — existing codebase architecture must be preserved
- Destructive database migrations or deleting existing user/catalogue records
- Bypassing OTP or authentication security — real security standards required
- Fabricated test results or premature production readiness claims — all claims require physical verification
- Deploying directly to production servers without explicit client approval
- Unrelated feature redesigns outside the 5 prioritized tracks

## Context

- **Physical Device**: Physical Redmi Android phone connected via USB debugging with `adb reverse tcp:5000 tcp:5000`.
- **API Base URL for Device**: `http://127.0.0.1:5000/api/v1` (with port 5000 forwarded via ADB). Emulator loopback (`10.0.2.2`) must never be used on physical device builds.
- **Application ID**: Preserved strictly as `com.sarvmangal.app`.
- **Pending Client Decisions**:
  - Client confirmation of existing production `.jks` release keystore and credentials.
  - Final client production handover deadline.
  - Fast2SMS production API key and DLT template registration.
  - Razorpay production live keys and webhook endpoint URL.
  - Agora App ID and certificate for live video consultations.

## Constraints

- **Architecture**: Monorepo structure (Node.js/Express backend in `src/`, Flutter mobile app in `frontend/pandit_ssetu/`, Vite admin portal in `admin-portal/`).
- **Database**: PostgreSQL with PostGIS extension; Redis 7+ for caching and WebSocket adapter.
- **Testing**: Every fix must be verified with automated tests and confirmed on the physical Redmi Android device.
- **Security**: No secrets or private keys in Git repository; mock OTP strictly restricted to development.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Primary Testing Setup: USB ADB Reverse | Eliminates Wi-Fi network routing issues and firewall blocks between PC and physical Redmi phone | ✓ Good |
| Invariant App ID (`com.sarvmangal.app`) | Preserves Android package identity and avoids build script drift | ✓ Good |
| Audit Built-in Panchang Before Replacing | Ensures astronomical and astrological calculations are verified against Vedic references before introducing external API dependencies | — Pending |
| Production Keystore Confirmation Gate | Avoids replacing unknown client-owned signing keys; requires client sign-off | — Pending |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-11-11 after initialization*
