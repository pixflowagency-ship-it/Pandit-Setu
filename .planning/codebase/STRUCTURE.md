---
last_mapped_commit: 70e6efdf66edc6f597ad79127bb47c778a6098ae
last_mapped_at: 2026-11-11
---
# Codebase Structure

**Analysis Date:** 2026-11-11

## Directory Layout

```
pndtbcknd/
├── src/                                # Node.js / Express TypeScript backend
│   ├── app.ts                          # Express application configuration & middleware setup
│   ├── server.ts                       # Server bootstrap, HTTP listener & graceful shutdown
│   ├── config/                         # Environment, DB, Redis, and logger configurations
│   ├── controllers/                    # HTTP request handlers and response formatters
│   ├── db/                             # Database client, migrations, seeds, and import scripts
│   │   └── schema/                     # Drizzle ORM schema table definitions
│   ├── middleware/                     # Authentication, role-checking, rate-limiting, error handling
│   ├── routes/                         # Express route definitions
│   ├── services/                       # Business logic, third-party integrations, domain services
│   ├── tests/                          # Vitest unit, integration, and smoke test suites
│   ├── types/                          # Shared TypeScript interfaces and type definitions
│   ├── utils/                          # Pagination, response helpers, security utilities
│   └── validators/                     # Zod request payload and query validators
├── admin-portal/                       # Vite + TypeScript web administration portal
│   ├── index.html                      # HTML5 single-page application shell
│   ├── package.json                    # Admin dependencies and build scripts
│   └── src/                            # Admin source code
│       ├── main.ts                     # Application bootstrap & auth verification
│       ├── api.ts                      # Backend REST API communication client
│       ├── style.css                   # Custom CSS styling and responsive layout
│       └── views/                      # Dashboard shell, login, and tab modules
│           └── tabs/                   # Bookings, pandits, poojas, users, UI editor tabs
├── frontend/                           # Flutter mobile application
│   └── pandit_ssetu/                   # SERV MANGAL cross-platform mobile client
│       ├── pubspec.yaml                # Flutter dependencies, assets, and version metadata
│       ├── android/                    # Android native host project & Gradle configuration
│       ├── ios/                        # iOS native host project & Runner configuration
│       ├── lib/                        # Dart source code
│       │   ├── main.dart               # App entrypoint, GoRouter setup & theme configuration
│       │   ├── config/                 # API endpoint resolution (emulator vs. physical device)
│       │   ├── constants/              # Branding assets, text constants, and icons
│       │   ├── models/                 # Dart data classes and JSON serialization
│       │   ├── screens/                # Mobile views (book, shop, booking flow, pandit dashboard)
│       │   ├── services/               # HTTP client, auth storage, geolocation, cart state
│       │   ├── theme/                  # Color palettes, typography, spacing, and styles
│       │   └── widgets/                # Reusable UI components, modals, and navigation bars
│       └── test/                       # Flutter widget, state machine, and flow unit tests
├── drizzle/                            # Drizzle SQL migration files and metadata journal
├── scripts/                            # PowerShell local orchestration and development scripts
├── docs/                               # Project documentation, architecture specs, and audits
└── .planning/                          # GSD project plans, roadmaps, and codebase maps
```

## Directory Purposes

**`src/`:**
- Purpose: Contains the entire backend server application logic
- Contains: TypeScript modules, controllers, database models, validators, tests
- Key files: `src/server.ts`, `src/app.ts`, `src/routes/index.ts`, `src/db/index.ts`

**`admin-portal/`:**
- Purpose: Operational management interface for platform administrators
- Contains: Vite project files, vanilla TypeScript views, CSS design system
- Key files: `admin-portal/src/main.ts`, `admin-portal/src/api.ts`, `admin-portal/src/views/tabs/overview.ts`

**`frontend/pandit_ssetu/`:**
- Purpose: Consumer and provider mobile application for devotees (Yajman) and Acharyas (Pandit)
- Contains: Flutter code, Android/iOS native wrappers, assets, tests
- Key files: `frontend/pandit_ssetu/lib/main.dart`, `frontend/pandit_ssetu/lib/screens/book_screen.dart`, `frontend/pandit_ssetu/lib/screens/shop_screen.dart`, `frontend/pandit_ssetu/lib/screens/pandit_dashboard_screen.dart`

**`drizzle/`:**
- Purpose: SQL migration history and schema evolution
- Contains: Sequential SQL migration scripts (`0000_*.sql` to `0019_*.sql`) and `_journal.json`

**`scripts/`:**
- Purpose: Convenience scripts for parallel local development
- Contains: `dev-all.ps1`, `dev-app.ps1`, `dev-admin.ps1`, `common.ps1`

## Key File Locations

**Entry Points:**
- Backend: `src/server.ts`
- Mobile App: `frontend/pandit_ssetu/lib/main.dart`
- Admin Web: `admin-portal/src/main.ts`

**Configuration:**
- Backend Environment: `src/config/env.ts`, `.env.example`
- Database Client: `src/config/db.ts`, `drizzle.config.ts`
- Mobile API URL: `frontend/pandit_ssetu/lib/config/api_config.dart`
- Android Manifest: `frontend/pandit_ssetu/android/app/src/main/AndroidManifest.xml`

**Core Logic:**
- Bookings Engine: `src/services/bookings.service.ts`
- Real-time Dispatch: `src/services/realtime.service.ts`
- Panchang Calculations: `src/services/panchang.service.ts`
- Mobile State & API: `frontend/pandit_ssetu/lib/services/api_service.dart`

**Testing:**
- Backend Test Setup: `src/tests/helpers/setup.ts`
- Backend Vitest Suite: `src/tests/*.test.ts`
- Flutter Test Suite: `frontend/pandit_ssetu/test/*.dart`

## Naming Conventions

**Files:**
- Backend: kebab-case or snake_case with role extensions (`poojas.controller.ts`, `poojas.validator.ts`, `poojas.routes.ts`)
- Admin: kebab-case or snake_case (`dashboard.ts`, `ui_editor.ts`)
- Mobile: snake_case for all Dart files (`book_screen.dart`, `api_service.dart`, `pooja_detail_modal.dart`)

**Directories:**
- Plural nouns matching domain concepts: `controllers/`, `services/`, `routes/`, `validators/`, `screens/`, `widgets/`

## Where to Add New Code

**New Feature (Backend):**
- Validator: `src/validators/<domain>.validator.ts`
- Service: `src/services/<domain>.service.ts`
- Controller: `src/controllers/<domain>.controller.ts`
- Route: `src/routes/<domain>.routes.ts` (mount in `src/routes/index.ts`)
- Test: `src/tests/<domain>.test.ts`

**New Feature (Mobile App):**
- Screen: `frontend/pandit_ssetu/lib/screens/<screen_name>_screen.dart`
- Service Method: `frontend/pandit_ssetu/lib/services/api_service.dart`
- Model: `frontend/pandit_ssetu/lib/models/<model_name>.dart`
- Route: Register in `_router` in `frontend/pandit_ssetu/lib/main.dart`
- Widget Test: `frontend/pandit_ssetu/test/<feature>_test.dart`

**New Admin Tab:**
- Tab View: `admin-portal/src/views/tabs/<tab_name>.ts`
- Mount in Dashboard: `admin-portal/src/views/dashboard.ts`

## Special Directories

**`drizzle/`:**
- Purpose: Auto-generated SQL schema migrations via `drizzle-kit generate`
- Generated: Yes
- Committed: Yes

**`frontend/pandit_ssetu/build/`:**
- Purpose: Flutter build output (Android APKs, release bundles, web build)
- Generated: Yes
- Committed: No (in `.gitignore`)

**`dist/`:**
- Purpose: TypeScript compiler JavaScript build output
- Generated: Yes
- Committed: No (in `.gitignore`)

---

*Structure analysis: 2026-11-11*
