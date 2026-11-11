---
last_mapped_commit: 7f07066cb9c902c194425d994e226c56bd6ba635
last_mapped_at: 2026-11-11
---
# Coding Conventions

**Analysis Date:** 2026-11-11

## Naming Patterns

**Files:**
- Backend: kebab-case or dot-separated role identifiers: `poojas.controller.ts`, `auth.service.ts`, `error-handler.ts`
- Mobile: snake_case for all Dart files: `book_screen.dart`, `pooja_detail_modal.dart`, `app_colors.dart`
- Tests: Suffix with `.test.ts` (backend) or `_test.dart` (frontend)

**Functions:**
- camelCase for all TypeScript and Dart functions: `verifyOtpAndLogin()`, `createBooking()`, `getSamagriItems()`
- Handler functions suffixed with `Handler`: `listPoojasHandler()`, `verifyOtpHandler()`, `webhookHandler()`

**Variables:**
- camelCase for local variables and properties: `normalizedPhone`, `bookingStatus`, `isOnlineMode`
- Private Dart properties prefixed with underscore: `_isLoading`, `_selectedCategory`, `_phoneController`
- Constants in UPPER_SNAKE_CASE: `TEST_JWT_SECRET`, `OTP_EXPIRY_SECONDS`

**Types:**
- PascalCase for TypeScript interfaces, types, and Dart classes: `PoojaDetail`, `CreateBookingInput`, `VerifyOtpResponse`
- Database schema tables named with plural nouns: `users`, `pandits`, `poojas`, `products`, `bookings`

## Code Style

**Formatting:**
- TypeScript: Formatted with standard 2-space indentation and semicolons enforced via `.editorconfig`
- Dart: Formatted via `dart format` (line length 80/100, 2-space indentation)

**Linting:**
- Backend: TypeScript strict mode enabled (`"strict": true`, `"noImplicitAny": true`) in `tsconfig.json`
- Mobile: `flutter_lints` package enabled in `frontend/pandit_ssetu/analysis_options.yaml`

## Import Organization

**Order:**
1. External core and runtime modules (`express`, `http`, `crypto`, `flutter/material.dart`)
2. Third-party libraries (`drizzle-orm`, `zod`, `pino`, `go_router`, `google_fonts`)
3. Internal domain models, database schemas, and utilities (`../db/index.js`, `../utils/response.js`)
4. Relative sibling imports (`./auth.routes.js`, `../widgets/pooja_detail_modal.dart`)

**Path Aliases:**
- Node.js utilizes native ESM relative imports with explicit `.js` extensions (required by `"moduleResolution": "NodeNext"` in `tsconfig.json`)
- Dart uses package-relative and relative imports: `import '../services/api_service.dart';`

## Error Handling

**Patterns:**
- Custom `AppError` thrown for operational issues with explicit HTTP status codes (`throw new AppError(401, "INVALID_OTP", "The OTP provided is invalid");` in `src/utils/api-error.ts`)
- Route handlers wrapped with `asyncHandler()` to forward rejected promises directly to `next(err)` (`src/middleware/async-handler.ts`)
- Frontend gracefully falls back to empty lists or cached defaults when offline (`try ... catch (_) { return []; }` in `frontend/pandit_ssetu/lib/services/api_service.dart`)

## Logging

**Framework:**
- Backend: Structured asynchronous JSON logging via `pino` (`src/utils/logger.ts`)
- Frontend: `debugPrint()` wrapped to prevent production log pollution

**Patterns:**
- Log objects as first parameter: `logger.info({ phone: normalizedPhone }, "OTP generated");`
- Never log raw passwords, plain secrets, or full private JWT keys

## Comments

**When to Comment:**
- Business rule justifications (e.g. why phone normalization strips +91 and spaces)
- Complex Vedic mathematical calculations in `panchang.service.ts`
- Protocol requirements (e.g. raw body requirement for Razorpay webhook verification)

**JSDoc/TSDoc:**
- Exported services and API functions feature concise docstrings documenting parameters and return types

## Function Design

**Size:**
- Single responsibility; service functions focused on one database transaction or provider interaction (< 50 lines typical)

**Parameters:**
- Backend: Options objects or Zod-inferred input types (`CreateBookingInput`) for operations with >2 arguments
- Dart: Named optional parameters with defaults (`{int page = 1, int limit = 50, String? category}`)

**Return Values:**
- Explicit return types declared on all public TypeScript functions (`Promise<SendOtpResponse>`) and Dart methods (`Future<List<Map<String, dynamic>>>`)

## Module Design

**Exports:**
- Named exports preferred for domain logic and utility functions (`export { createOtp, verifyOtp };`)
- Default exports used for routers (`export default apiRouter;`) and Express app (`export default app;`)

**Barrel Files:**
- Database schemas consolidated in `src/db/schema/index.ts` and re-exported through `src/db/index.ts` for clean imports

---

*Convention analysis: 2026-11-11*
