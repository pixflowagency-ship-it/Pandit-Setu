import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Redis } from "ioredis";
import {
  createOtpChallenge,
  beginOtpVerification,
  commitOtpConsumption,
  rollbackOtpVerification,
  getCachedSession,
  getRedisKeyPrefix,
} from "../services/otp.service.js";
import { getRedis, closeRedis } from "../config/redis.js";

/**
 * INTEGRATION TEST SUITE: Live Redis Engine & Concurrency Verification
 * 
 * Target: Real Redis (redis://127.0.0.1:6379)
 * Scope: Multi-client race conditions, single-use OTP challenge, role exclusivity
 */
describe("Live Redis OTP Concurrency & Challenge Integration Test", () => {
  const liveTestPhone = "9876543299";
  let redis: Redis | null = null;

  beforeAll(async () => {
    redis = await getRedis();
  });

  afterAll(async () => {
    await closeRedis();
  });

  it("[Integration] 1. Live Redis: Multi-client concurrent calls on SAME role yield exactly 1 leader", async () => {
    const { otp, challengeId } = await createOtpChallenge(liveTestPhone, "PANDIT");
    expect(otp).toBeDefined();

    // Fire 5 simultaneous beginOtpVerification requests simulating ultra-fast multi-tap
    const results = await Promise.all([
      beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId),
      beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId),
      beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId),
      beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId),
      beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId),
    ]);

    const primaryLeaders = results.filter((r) => r.status === "ACQUIRED_PRIMARY");
    const joinedFollowers = results.filter((r) => r.status === "JOINED_IN_FLIGHT");
    const invalidAttempts = results.filter((r) => r.status === "INVALID");

    // Exactly ONE request must win leadership; all 4 concurrent duplicates join in-flight
    expect(primaryLeaders.length).toBe(1);
    expect(joinedFollowers.length).toBe(4);
    expect(invalidAttempts.length).toBe(0);

    // Rollback so state is clean
    const leader = primaryLeaders[0];
    if (leader && leader.status === "ACQUIRED_PRIMARY") {
      await rollbackOtpVerification(liveTestPhone, "PANDIT", leader.flightId);
    }
  });

  it("[Integration] 2. Live Redis: Concurrent cross-role submission rejects the competing role", async () => {
    const { otp, challengeId } = await createOtpChallenge(liveTestPhone);

    // Concurrently submit as YAJMAN and PANDIT
    const [resYajman, resPandit] = await Promise.all([
      beginOtpVerification(liveTestPhone, otp, "YAJMAN", undefined, challengeId),
      beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId),
    ]);

    const statuses = [resYajman.status, resPandit.status];
    // Exactly one must acquire primary; the other must be INVALID (rejected)
    expect(statuses).toContain("ACQUIRED_PRIMARY");
    expect(statuses).toContain("INVALID");

    if (resYajman.status === "ACQUIRED_PRIMARY") {
      await rollbackOtpVerification(liveTestPhone, "YAJMAN", resYajman.flightId);
    } else if (resPandit.status === "ACQUIRED_PRIMARY") {
      await rollbackOtpVerification(liveTestPhone, "PANDIT", resPandit.flightId);
    }
  });

  it("[Integration] 3. Live Redis: Atomic commit permanently consumes OTP challenge", async () => {
    const { otp, challengeId } = await createOtpChallenge(liveTestPhone, "PANDIT");

    const beginRes = await beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId);
    expect(beginRes.status).toBe("ACQUIRED_PRIMARY");
    if (beginRes.status !== "ACQUIRED_PRIMARY") throw new Error("Expected ACQUIRED_PRIMARY");

    const mockResponse: any = {
      token: "integration-jwt-token-xyz",
      isPandit: true,
      user: { id: "u-int", phone: liveTestPhone, role: "PANDIT", name: "Pandit Test" },
    };

    // Commit consumption
    await commitOtpConsumption(liveTestPhone, "PANDIT", mockResponse, otp, challengeId, beginRes.flightId);

    // Now attempt verification with the consumed OTP again
    const subsequentAttempt = await beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId);
    // Must be INVALID because the OTP challenge was permanently consumed
    expect(subsequentAttempt.status).toBe("INVALID");
  });

  it("[Integration] 4. Live Redis: Rollback leaves challenge intact for legitimate retry", async () => {
    const { otp, challengeId } = await createOtpChallenge(liveTestPhone, "PANDIT");

    const attempt1 = await beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId);
    expect(attempt1.status).toBe("ACQUIRED_PRIMARY");
    if (attempt1.status !== "ACQUIRED_PRIMARY") throw new Error("Expected ACQUIRED_PRIMARY");

    // Downstream failure occurs: rollback in-flight lock
    await rollbackOtpVerification(liveTestPhone, "PANDIT", attempt1.flightId);

    // Retry with SAME OTP and challenge
    const attempt2 = await beginOtpVerification(liveTestPhone, otp, "PANDIT", undefined, challengeId);
    // Should be able to acquire leadership again!
    expect(attempt2.status).toBe("ACQUIRED_PRIMARY");
    if (attempt2.status !== "ACQUIRED_PRIMARY") throw new Error("Expected ACQUIRED_PRIMARY");

    // Clean up
    await rollbackOtpVerification(liveTestPhone, "PANDIT", attempt2.flightId);
  });

  it("[Integration] 5. Live Redis: Idempotency security on real Redis engine", async () => {
    const { otp, challengeId } = await createOtpChallenge(liveTestPhone, "PANDIT");
    const idempKey = "live-redis-idemp-test-key-555";

    const beginRes = await beginOtpVerification(liveTestPhone, otp, "PANDIT", idempKey, challengeId);
    expect(beginRes.status).toBe("ACQUIRED_PRIMARY");
    if (beginRes.status !== "ACQUIRED_PRIMARY") throw new Error("Expected ACQUIRED_PRIMARY");

    const mockResponse: any = {
      token: "live-redis-jwt-token-abc",
      isPandit: true,
      user: { id: "u-live", phone: liveTestPhone, role: "PANDIT", name: "Live Pandit" },
    };

    // Commit consumption with idempotency key
    const committed = await commitOtpConsumption(
      liveTestPhone,
      "PANDIT",
      mockResponse,
      otp,
      challengeId,
      beginRes.flightId,
      idempKey,
    );
    expect(committed).toBe(true);

    // 1. Wrong OTP with same idempotency key -> INVALID
    const wrongOtpRes = await beginOtpVerification(liveTestPhone, "000000", "PANDIT", idempKey, challengeId);
    expect(wrongOtpRes.status).toBe("INVALID");

    // 2. Different challengeId with same idempotency key -> INVALID
    const bogusCidRes = await beginOtpVerification(liveTestPhone, otp, "PANDIT", idempKey, "bogus-cid-12345");
    expect(bogusCidRes.status).toBe("INVALID");

    // 3. Different phone with same idempotency key -> INVALID
    const diffPhoneRes = await beginOtpVerification("9999999999", otp, "PANDIT", idempKey, challengeId);
    expect(diffPhoneRes.status).toBe("INVALID");

    // 4. Exact valid replay -> CACHED_IDEMPOTENT with identical JWT
    const validReplayRes = await beginOtpVerification(liveTestPhone, otp, "PANDIT", idempKey, challengeId);
    expect(validReplayRes.status).toBe("CACHED_IDEMPOTENT");
    if (validReplayRes.status === "CACHED_IDEMPOTENT") {
      expect(validReplayRes.response.token).toBe("live-redis-jwt-token-abc");
    }
  });
});
