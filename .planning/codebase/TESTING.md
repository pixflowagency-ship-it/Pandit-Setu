---
last_mapped_commit: 70e6efdf66edc6f597ad79127bb47c778a6098ae
last_mapped_at: 2026-11-11
---
# Testing Patterns

**Analysis Date:** 2026-11-11

## Test Framework

**Runner:**
- Vitest 5.0.1 (Backend) - Config: `vitest.config.ts`
- Flutter Test SDK (Mobile) - Config: `frontend/pandit_ssetu/pubspec.yaml`

**Assertion Library:**
- Vitest built-in assertions (`expect()`, `toBe()`, `toEqual()`)
- Supertest 7.2.2 for HTTP response assertions (`expect(200)`, `expect("Content-Type", /json/)`)
- Flutter `expect()` with matchers (`findsOneWidget`, `findsNWidgets`, `equals`)

**Run Commands:**
```bash
# Backend Vitest tests
npm test                        # Run all test suites once
npm run test:watch              # Vitest interactive watch mode

# Flutter mobile tests
cd frontend/pandit_ssetu
flutter test                    # Run all Flutter tests
flutter test test/book_test.dart # Run single test suite
```

## Test File Organization

**Location:**
- Backend: Centralized in `src/tests/`
- Mobile: Centralized in `frontend/pandit_ssetu/test/`

**Naming:**
- Backend: `<domain>.test.ts` (e.g. `auth.test.ts`, `bookings.test.ts`, `panchang.test.ts`)
- Mobile: `<feature>_test.dart` (e.g. `widget_test.dart`, `app_ui_config_test.dart`, `dakshina_collection_test.dart`)

**Structure:**
```
src/tests/
├── helpers/
│   └── setup.ts                # Environment stubs, test DB isolation guard, JWT signers
├── auth.test.ts                # OTP creation, verification & user role flows
├── bookings.test.ts            # Booking state machine & status transitions
├── payments.test.ts            # Payment orders & Razorpay webhook processing
└── panchang.test.ts            # Vedic astronomical ephemeris accuracy
```

## Test Structure

**Suite Organization:**
```typescript
import { describe, it, expect, beforeEach } from "vitest";
import request from "supertest";
import app from "../app.js";
import { signTestToken } from "./helpers/setup.js";

describe("Pooja Catalog API", () => {
  it("should return a paginated list of active poojas", async () => {
    const res = await request(app)
      .get("/api/v1/poojas?page=1&limit=10")
      .expect(200);

    expect(res.body.success).toBe(true);
    expect(Array.isArray(res.body.data.items)).toBe(true);
  });
});
```

**Patterns:**
- `beforeEach` resets mocks or initializes state
- Shared test helper stubs environment variables (`vi.stubEnv`) before any module reads them (`src/tests/helpers/setup.ts`)

## Mocking

**Framework:**
- Vitest `vi` (`vi.fn()`, `vi.spyOn()`, `vi.stubEnv()`)

**Patterns:**
```typescript
// Stubbing external dependencies in src/tests/helpers/setup.ts
vi.stubEnv("DATABASE_URL", testDbUrl);
vi.stubEnv("NODE_ENV", "test");
vi.stubEnv("RAZORPAY_KEY_ID", "rzp_test_key_123");
```

**What to Mock:**
- SMS delivery gateways (`sendSmsOtp` in `src/services/sms.service.ts`)
- External payment gateway network calls (Razorpay capture APIs)
- Video room generation (Agora RTC)

**What NOT to Mock:**
- Business logic calculations (e.g. Panchang ephemeris mathematical algorithms)
- Database schema constraints and foreign key relationships
- Zod validator schemas

## Fixtures and Factories

**Test Data:**
- Helper signers generate dynamic JWT payloads on demand:
```typescript
export function signTestToken(payload: JwtPayload): string {
  return jwt.sign(payload, TEST_JWT_SECRET, { expiresIn: "1h" });
}
```

**Location:**
- `src/tests/helpers/setup.ts`

## Coverage

**Requirements:**
- Critical authentication, booking state transitions, and payment signature verification paths tested.

**View Coverage:**
```bash
npx vitest run --coverage
```

## Test Types

**Unit Tests:**
- Zod schema validation rules, astronomical date algorithms (`src/tests/panchang.test.ts`), phone number normalization.

**Integration Tests:**
- End-to-end HTTP route execution via Supertest with real PostgreSQL and Redis test instances (`src/tests/bookings.test.ts`, `src/tests/auth.test.ts`).

**E2E Tests:**
- Mobile widget integration flows simulating user taps, form submission, and screen navigation (`frontend/pandit_ssetu/test/pooja_request_modal_test.dart`).

## Common Patterns

**Async Testing:**
```typescript
it("processes async payment webhook", async () => {
  const payload = JSON.stringify({ event: "payment.captured", payload: { ... } });
  const signature = generateTestHmac(payload);
  const res = await request(app)
    .post("/api/v1/payments/webhook")
    .set("x-razorpay-signature", signature)
    .send(payload);
  expect(res.status).toBe(200);
});
```

**Error Testing:**
```typescript
it("rejects invalid or missing OTP", async () => {
  const res = await request(app)
    .post("/api/v1/auth/verify-otp")
    .send({ phone: "9876543210", otp: "000000" });
  expect(res.status).toBe(401);
  expect(res.body.error.code).toBe("INVALID_OTP");
});
```

---

*Testing analysis: 2026-11-11*
