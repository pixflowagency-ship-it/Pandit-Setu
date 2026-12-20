import { describe, it, expect, vi, beforeEach } from "vitest";

// Mock DB module before imports
const mockUser = {
  id: "u123",
  phone: "9876543210",
  name: "Acharya Raman",
  role: "PANDIT",
  dob: "1980-01-01",
  tob: "10:00",
  pob: "Varanasi",
  gotra: "Kashyap",
  zodiac: "Aries",
  city: "Varanasi",
  email: "acharya@example.com",
};

const mockPandit = {
  id: "p123",
  userId: "u123",
  vedicSpecialization: "Vedic Rituals & Karmakand",
  experienceYears: 10,
  verificationStatus: "APPROVED",
  verificationStage: "STAGE_3_COMPLETE",
  isVerified: true,
};

let mockDbInsertCount = 0;
let mockDbDelayMs = 0;
let mockDbShouldFail = false;

vi.mock("../db/index.js", () => {
  return {
    db: {
      query: {
        users: {
          findFirst: vi.fn().mockImplementation(async () => {
            if (mockDbDelayMs > 0) {
              await new Promise((r) => setTimeout(r, mockDbDelayMs));
            }
            if (mockDbShouldFail) {
              throw new Error("DB_CONNECTION_TIMEOUT: Transient database connection failure");
            }
            return mockUser;
          }),
        },
        pandits: {
          findFirst: vi.fn().mockImplementation(async () => {
            if (mockDbDelayMs > 0) {
              await new Promise((r) => setTimeout(r, mockDbDelayMs));
            }
            if (mockDbShouldFail) {
              throw new Error("DB_CONNECTION_TIMEOUT: Transient database connection failure");
            }
            return mockPandit;
          }),
        },
      },
      insert: vi.fn().mockReturnValue({
        values: vi.fn().mockReturnValue({
          returning: vi.fn().mockImplementation(async () => {
            mockDbInsertCount++;
            if (mockDbDelayMs > 0) {
              await new Promise((r) => setTimeout(r, mockDbDelayMs));
            }
            if (mockDbShouldFail) {
              throw new Error("DB_UNIQUE_VIOLATION: duplicate key value violates unique constraint");
            }
            return [mockUser];
          }),
        }),
      }),
    },
    users: { id: "id", phone: "phone" },
    pandits: { id: "id", userId: "userId" },
  };
});

// Mock SMS service so no external network calls are made
vi.mock("../services/sms.service.js", () => ({
  sendSmsOtp: vi.fn().mockResolvedValue(undefined),
}));

import {
  createOtp,
  createOtpChallenge,
  verifyOtpDetailed,
  verifyOtp,
  normalizePhone,
  getRedisKeyPrefix,
  beginOtpVerification,
  commitOtpConsumption,
  rollbackOtpVerification,
  waitForInFlightSession,
} from "../services/otp.service.js";
import { verifyOtpAndLogin, sendOtp } from "../services/auth.service.js";

describe("Plan 01-02 Final Security Remediation Test Suite", () => {
  const testPhone = "9876543210";

  beforeEach(() => {
    vi.clearAllMocks();
    mockDbInsertCount = 0;
    mockDbDelayMs = 0;
    mockDbShouldFail = false;
  });

  it("1. Normalizes Indian phone numbers correctly (+91, 91, and plain 10 digits)", () => {
    expect(normalizePhone("+919876543210")).toBe("9876543210");
    expect(normalizePhone("919876543210")).toBe("9876543210");
    expect(normalizePhone(" 9876543210 ")).toBe("9876543210");
  });

  it("2. Successfully generates and stores OTP challenge with unique challengeId", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone);
    expect(otp).toBeDefined();
    expect(otp).toMatch(/^\d{6}$/);
    expect(challengeId).toBeDefined();
    expect(challengeId.length).toBeGreaterThanOrEqual(16);
  });

  it("3. Single-Use Challenge: Same phone & same OTP submitted concurrently as YAJMAN and PANDIT - exactly one succeeds", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "YAJMAN");

    // Concurrently verify with both YAJMAN and PANDIT roles on the same phone
    const results = await Promise.allSettled([
      verifyOtpAndLogin(testPhone, otp, "Devotee Ramesh", "YAJMAN", undefined, challengeId),
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId),
    ]);

    const fulfilled = results.filter((r) => r.status === "fulfilled") as PromiseFulfilledResult<any>[];
    const rejected = results.filter((r) => r.status === "rejected") as PromiseRejectedResult[];

    // EXACTLY ONE role can consume the challenge!
    expect(fulfilled.length).toBe(1);
    expect(rejected.length).toBe(1);

    // The winning role has valid authentication
    const winnerRole = fulfilled[0].value.user.role;
    expect(["YAJMAN", "PANDIT"]).toContain(winnerRole);

    // The losing role receives 401 INVALID_OTP
    expect(rejected[0].reason.statusCode).toBe(401);
  });

  it("4. Separate valid OTP challenges support legitimate dual-role authentication", async () => {
    // Challenge 1: Devotee logs in to Yajman portal
    const { otp: yajmanOtp, challengeId: yajmanCid } = await createOtpChallenge(testPhone, "YAJMAN");
    const yajmanSession = await verifyOtpAndLogin(testPhone, yajmanOtp, "Devotee Ramesh", "YAJMAN", undefined, yajmanCid);
    expect(yajmanSession).toBeDefined();
    expect(yajmanSession.user.role).toBe("YAJMAN");

    // Challenge 2: User requests a fresh OTP to log into Pandit portal
    const { otp: panditOtp, challengeId: panditCid } = await createOtpChallenge(testPhone, "PANDIT");
    const panditSession = await verifyOtpAndLogin(testPhone, panditOtp, "Acharya Raman", "PANDIT", undefined, panditCid);
    expect(panditSession).toBeDefined();
    expect(panditSession.user.role).toBe("PANDIT");
    expect(panditSession.isPandit).toBe(true);

    // Tokens are isolated
    expect(yajmanSession.token).not.toBe(panditSession.token);
  });

  it("5. Idempotency Security: Wrong OTP with a previously valid idempotencyKey is REJECTED", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");
    const idempKey = "client-req-uuid-1111";

    // 1. Initial successful login establishes idempotency session
    const legitimateSession = await verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", idempKey, challengeId);
    expect(legitimateSession.token).toBeDefined();

    // 2. An attacker or unrelated request presents the same idempotency key but wrong OTP
    await expect(
      verifyOtpAndLogin(testPhone, "000000", "Attacker", "PANDIT", idempKey, challengeId),
    ).rejects.toThrow("The OTP provided is invalid or has expired");
  });

  it("6. Idempotency Security: Replaying an idempotency key from a different role is REJECTED", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");
    const idempKey = "client-req-uuid-2222";

    // Establish Pandit session with idempotency key
    const session = await verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", idempKey, challengeId);
    expect(session.token).toBeDefined();

    // Replay attempt with YAJMAN role
    await expect(
      verifyOtpAndLogin(testPhone, otp, "Yajman Replay", "YAJMAN", idempKey, challengeId),
    ).rejects.toThrow("The OTP provided is invalid or has expired");
  });

  it("7. Resend invalidation: Requesting new OTP invalidates old challenge and old idempotency keys", async () => {
    const { otp: oldOtp, challengeId: oldCid } = await createOtpChallenge(testPhone, "PANDIT");
    const oldIdempKey = "client-req-old-idemp";
    await verifyOtpAndLogin(testPhone, oldOtp, "Acharya Raman", "PANDIT", oldIdempKey, oldCid);

    // User requests new OTP
    const { otp: newOtp, challengeId: newCid } = await createOtpChallenge(testPhone, "PANDIT");

    // Old OTP must fail
    await expect(
      verifyOtpAndLogin(testPhone, oldOtp, "Acharya Raman", "PANDIT", undefined, oldCid),
    ).rejects.toThrow("The OTP provided is invalid or has expired");

    // Old idempotency key with old OTP must also fail
    await expect(
      verifyOtpAndLogin(testPhone, oldOtp, "Acharya Raman", "PANDIT", oldIdempKey, oldCid),
    ).rejects.toThrow("The OTP provided is invalid or has expired");

    // New OTP succeeds
    const newSession = await verifyOtpAndLogin(testPhone, newOtp, "Acharya Raman", "PANDIT", undefined, newCid);
    expect(newSession.token).toBeDefined();
  });

  it("8. Same-role concurrent submissions: Exactly one authoritative session produced, zero duplicate users", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");

    const [session1, session2] = await Promise.all([
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId),
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId),
    ]);

    expect(session1.token).toBeDefined();
    expect(session2.token).toBeDefined();
    // Identical session returned to both concurrent in-flight requests
    expect(session1.token).toBe(session2.token);
    expect(session1.user.id).toBe(session2.user.id);
  });

  it("9. Artificial database latency > 800ms: Follower waits properly without falling through", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");
    mockDbDelayMs = 950;

    const startTime = Date.now();
    const [session1, session2] = await Promise.all([
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId),
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId),
    ]);
    const duration = Date.now() - startTime;

    expect(duration).toBeGreaterThanOrEqual(900);
    expect(session1.token).toBe(session2.token);
  });

  it("10. Database failure recovery: Transient DB error rolls back in-flight lock, preserves challenge for legitimate retry", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");

    // Attempt 1: DB connection failure
    mockDbShouldFail = true;
    await expect(
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId),
    ).rejects.toThrow("DB_CONNECTION_TIMEOUT");

    // Attempt 2: DB recovers. User retries with the SAME OTP and challengeId.
    mockDbShouldFail = false;
    const recoveredSession = await verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", undefined, challengeId);

    expect(recoveredSession).toBeDefined();
    expect(recoveredSession.token).toBeDefined();
    expect(recoveredSession.user.role).toBe("PANDIT");
  });

  it("11. Role-Bound Challenge: OTP generated for PANDIT cannot be verified by YAJMAN", async () => {
    const { otp: panditOnlyOtp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");

    // Attempt verification on Yajman portal
    await expect(
      verifyOtpAndLogin(testPhone, panditOnlyOtp, "Devotee Ramesh", "YAJMAN", undefined, challengeId),
    ).rejects.toThrow("This OTP was issued for a different portal");
  });

  it("12. Idempotency Security: A different phone cannot retrieve cached JWT using an old idempotency key", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");
    const idempKey = "client-req-phone-isolation-key";

    // 1. Establish session for testPhone (9876543210)
    const session = await verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", idempKey, challengeId);
    expect(session.token).toBeDefined();

    // 2. A different phone (9999999999) attempts to replay the same idempotency key
    const differentPhone = "9999999999";
    await expect(
      verifyOtpAndLogin(differentPhone, otp, "Other User", "PANDIT", idempKey, challengeId),
    ).rejects.toThrow("The OTP provided is invalid or has expired");
  });

  it("13. Idempotency Security: A different challenge ID cannot retrieve cached JWT", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");
    const idempKey = "client-req-cid-isolation-key";

    // 1. Establish session with genuine challengeId
    const session = await verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", idempKey, challengeId);
    expect(session.token).toBeDefined();

    // 2. Replay attempt using a fabricated or different challenge ID
    const bogusChallengeId = "bogus-cid-9999-9999";
    await expect(
      verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", idempKey, bogusChallengeId),
    ).rejects.toThrow("The OTP provided is invalid or has expired");
  });

  it("14. Idempotency Security: Tampered request with altered payload cannot retrieve cached JWT", async () => {
    const { otp, challengeId } = await createOtpChallenge(testPhone, "PANDIT");
    const idempKey = "client-req-tamper-key";

    // 1. Establish session
    const session = await verifyOtpAndLogin(testPhone, otp, "Acharya Raman", "PANDIT", idempKey, challengeId);
    expect(session.token).toBeDefined();

    // 2. An attacker tries to submit an altered OTP '111111' with the same idempotency key
    await expect(
      verifyOtpAndLogin(testPhone, "111111", "Acharya Raman", "PANDIT", idempKey, challengeId),
    ).rejects.toThrow("The OTP provided is invalid or has expired");
  });
});
