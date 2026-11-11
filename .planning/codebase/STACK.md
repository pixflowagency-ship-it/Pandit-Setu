---
last_mapped_commit: 7f07066cb9c902c194425d994e226c56bd6ba635
last_mapped_at: 2026-11-11
---
# Technology Stack

**Analysis Date:** 2026-11-11

## Languages

**Primary:**
- TypeScript 5.8.3 - Backend API services, database models, controllers, and admin portal (`src/`, `admin-portal/src/`)
- Dart 3.11.5 / Flutter 3.x - Devotee and Acharya cross-platform mobile application (`frontend/pandit_ssetu/lib/`)

**Secondary:**
- SQL (PostgreSQL dialect with PostGIS geospatial extensions) - Schema migrations and table definitions (`drizzle/`, `src/db/schema/`)
- HTML5 / CSS3 - Admin dashboard interface (`admin-portal/index.html`, `admin-portal/src/style.css`)
- PowerShell - Local developer orchestration and build scripts (`scripts/dev-all.ps1`, `scripts/dev-app.ps1`, `scripts/dev-admin.ps1`)

## Runtime

**Environment:**
- Node.js (v22.x LTS recommended, `@types/node: ^22.15.29`)
- Flutter SDK (`sdk: ^3.11.5`)
- Android SDK (API 34/35) & Java 17 Hotspot JDK for Android compilation (`frontend/pandit_ssetu/android/`)

**Package Manager:**
- npm (Node.js)
  - Lockfile: `package-lock.json` present and committed
- pub (Flutter/Dart)
  - Lockfile: `frontend/pandit_ssetu/pubspec.lock` present and committed

## Frameworks

**Core:**
- Express 5.1.0 (`src/app.ts`, `src/server.ts`) - High-performance backend HTTP routing with NodeNext modules
- Flutter (`frontend/pandit_ssetu/`) - Cross-platform UI toolkit targeting Android and iOS
- Drizzle ORM 0.44.2 (`src/db/index.ts`, `src/db/schema/`) - Type-safe relational and geospatial schema management
- Socket.IO 4.8.3 (`src/services/realtime.service.ts`) - Real-time WebSocket bidirectional gateway for live pandit tracking and duty dispatch
- Vite 5.4.14 (`admin-portal/`) - Frontend tooling and bundler for the admin management console

**Testing:**
- Vitest 5.0.1 (`vitest.config.ts`, `src/tests/`) - Lightning-fast backend unit and integration test runner
- Supertest 7.2.2 (`src/tests/`) - HTTP assertions and route verification
- Flutter Test SDK (`flutter_test` in `frontend/pandit_ssetu/test/`) - Widget, state machine, and flow validation

**Build/Dev:**
- tsx 4.20.3 - Seamless TypeScript execution with native `--env-file` support
- drizzle-kit 0.31.1 (`drizzle.config.ts`) - Database migrations, schema introspection, and push utilities
- flutter_lints 6.0.0 (`frontend/pandit_ssetu/analysis_options.yaml`) - Dart lint rules and static analysis

## Key Dependencies

**Critical:**
- `drizzle-orm` (^0.44.2) & `pg` (^8.22.0) - High-throughput database querying and PostGIS geospatial operations (`src/config/db.ts`)
- `ioredis` (^6.0.0) & `@socket.io/redis-adapter` (^8.3.0) - Distributed OTP cache, session store, and horizontal WebSocket scaling (`src/config/redis.ts`)
- `zod` (^3.25.67) - Strict runtime schema validation for incoming query parameters, headers, and payloads (`src/validators/`)
- `go_router` (^14.2.0) - Declarative URL and state routing in the mobile application (`frontend/pandit_ssetu/lib/main.dart`)
- `shared_preferences` (^2.3.2) - Mobile client persistent token and profile store (`frontend/pandit_ssetu/lib/services/api_service.dart`)

**Infrastructure:**
- `pino` (^10.3.1) & `pino-pretty` (^13.1.3) - Structured asynchronous JSON logger (`src/utils/logger.ts`)
- `express-rate-limit` (^8.7.0) - API DDoS defense and token rate limiter (`src/middleware/rate-limit.ts`)
- `cors` (^2.8.5) - Configurable domain and origins filtering (`src/app.ts`)
- `jsonwebtoken` (^9.0.2) - Stateless HMAC SHA256 authentication tokens (`src/services/jwt.service.ts`)
- `razorpay` (^2.9.8) & `razorpay_flutter` (^1.3.7) - End-to-end payment order creation, webhook verification, and mobile checkout
- `agora-token` (^2.0.6) - RTC tokens for live video and audio consultation rituals
- `firebase-admin` (^14.4.0) - Push notifications for duty broadcast and order alerts
- `xlsx` (^0.18.5) - Excel workbook parser for catalog master data (`src/db/import_pooja_excel.ts`, `src/db/import_store_products_excel.ts`)

## Configuration

**Environment:**
- Handled via `.env` file at root and `admin-portal/.env` (validated by `src/config/env.ts` using strict type parsing)
- Key variables required:
  - `PORT`: HTTP server port (standard: 5000)
  - `NODE_ENV`: Runtime environment (`development`, `test`, `production`)
  - `DATABASE_URL`: PostgreSQL connection string with PostGIS
  - `REDIS_URL`: Redis host connection URI
  - `JWT_SECRET`: Secret key for token signing
  - `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`: Gateway payment credentials
  - `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE`: Video streaming credentials

**Build:**
- Backend: `tsconfig.json` targeting `ES2022` with `NodeNext` resolution
- Admin: `admin-portal/tsconfig.json` and `admin-portal/vite.config.ts`
- Mobile: `frontend/pandit_ssetu/pubspec.yaml`, `frontend/pandit_ssetu/android/app/build.gradle.kts`

## Platform Requirements

**Development:**
- Windows / macOS / Linux with Node.js 20+, Flutter 3.24+, Java 17 JDK, Android SDK
- PostgreSQL 15+ with PostGIS extension enabled
- Redis 7+ instance

**Production:**
- Backend: Docker container (`Dockerfile` based on `node:22-alpine`) or Linux VPS with systemd/PM2
- Admin Portal: Static hosting (Vite build output to Nginx, Netlify, or Vercel)
- Mobile: Android APK/AAB (`com.sarvmangal.app`) and iOS IPA deployed to Google Play Store and Apple App Store

---

*Stack analysis: 2026-11-11*
