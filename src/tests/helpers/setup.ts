import { vi } from "vitest";
import jwt from "jsonwebtoken";
import type { JwtPayload } from "../../types/auth.js";

/**
 * Shared test secret — matches the mock in the env stub below.
 * NEVER used outside tests.
 */
const TEST_JWT_SECRET = "test-secret-for-vitest";

const testDbUrl = process.env.TEST_DATABASE_URL;
if (!testDbUrl) {
  throw new Error("TEST_DATABASE_URL environment variable is required to run tests. Example: postgresql://postgres:postgres@172.31.66.185:5432/test_db");
}

try {
  const parsed = new URL(testDbUrl);
  const dbName = parsed.pathname.replace(/^\//, "");
  if (dbName !== "test_db") {
    throw new Error(`TEST_DATABASE_URL must target exactly 'test_db', received '${dbName}'`);
  }
} catch (err: any) {
  throw new Error(`Invalid TEST_DATABASE_URL: ${err.message}`);
}

/** Stub environment variables before any module reads them. */
vi.stubEnv("DATABASE_URL", testDbUrl);
vi.stubEnv("JWT_SECRET", TEST_JWT_SECRET);
vi.stubEnv("JWT_EXPIRES_IN", "1h");
vi.stubEnv("NODE_ENV", "test");
vi.stubEnv("REDIS_URL", "redis://localhost:6379");
vi.stubEnv("PORT", "0");
vi.stubEnv("OTP_EXPIRY_SECONDS", "300");
vi.stubEnv("GOOGLE_PLACES_API_KEY", "test-places-api-key");
vi.stubEnv("RAZORPAY_KEY_ID", "rzp_test_key_123");
vi.stubEnv("RAZORPAY_KEY_SECRET", "rzp_test_secret_123");
process.env.RAZORPAY_KEY_ID = "rzp_test_key_123";
process.env.RAZORPAY_KEY_SECRET = "rzp_test_secret_123";

/** Generate a signed JWT for test requests. */
export function signTestToken(payload: JwtPayload): string {
  return jwt.sign(payload, TEST_JWT_SECRET, { expiresIn: "1h" });
}

/** Generate an intentionally expired JWT for test assertions. */
export function signExpiredToken(payload: JwtPayload): string {
  return jwt.sign(payload, TEST_JWT_SECRET, { expiresIn: "-1s" });
}

/** A reusable Yajman (normal user) token. */
export const yajmanToken = signTestToken({
  id: "00000000-0000-0000-0000-000000000001",
  phone: "+919876543210",
  role: "YAJMAN",
});

/** A reusable Admin token. */
export const adminToken = signTestToken({
  id: "00000000-0000-0000-0000-000000000099",
  phone: "+919999999999",
  role: "ADMIN",
});
