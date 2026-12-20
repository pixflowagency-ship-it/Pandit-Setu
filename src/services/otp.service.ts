import crypto from "crypto";
import { env } from "../config/env.js";
import { getRedis } from "../config/redis.js";
import type { VerifyOtpResponse } from "../types/auth.js";

export interface OtpChallenge {
  challengeId: string;
  phone: string;
  role: "YAJMAN" | "PANDIT";
  otp: string;
  createdAt: number;
  expiresAt: number;
}

export interface InFlightLease {
  flightId: string;
  challengeId: string;
  role: "YAJMAN" | "PANDIT";
  startedAt: number;
  expiresAt: number;
}

export interface CachedAuthSession {
  challengeId: string;
  phone: string;
  role: "YAJMAN" | "PANDIT";
  requestFingerprint?: string;
  idempotencyKey?: string;
  response: VerifyOtpResponse;
  expiresAt: number;
}

// In-memory fallbacks when Redis is offline or for local unit testing
const otpStore = new Map<string, OtpChallenge>();
const inFlightStore = new Map<string, InFlightLease>();
const cachedSessionStore = new Map<string, CachedAuthSession>();
const idempotencyStore = new Map<string, CachedAuthSession>();

// Single-flight in-process promise tracking to avoid redundant downstream execution
const activeInFlightPromises = new Map<string, Promise<VerifyOtpResponse>>();

const IN_FLIGHT_TIMEOUT_SECONDS = 10;
const SESSION_CACHE_TTL_SECONDS = 30;
const IDEMPOTENCY_TTL_SECONDS = 60;

/**
 * Returns Redis hash-tagged prefix ensuring that all keys for this phone AND role
 * hash to the EXACT SAME Redis hash slot in Redis Cluster:
 * {otp:9876543210:PANDIT}
 */
export function getRedisKeyPrefix(
  normalizedPhone: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
): string {
  return `{otp:${normalizedPhone}}:${role}`;
}

export function normalizePhone(phone: string): string {
  const cleaned = phone.replace(/\s+/g, "").trim();
  if (cleaned.startsWith("+91") && cleaned.length === 13) {
    return cleaned.slice(3);
  }
  if (cleaned.startsWith("91") && cleaned.length === 12) {
    return cleaned.slice(2);
  }
  return cleaned;
}

function generateOtp(): string {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

/**
 * Computes a secure server-side HMAC fingerprint of the verification request.
 * Never stores or returns the raw OTP code.
 */
export function computeRequestFingerprint(
  phone: string,
  role: "YAJMAN" | "PANDIT",
  challengeId: string,
  otp: string,
  idempotencyKey: string,
): string {
  return crypto
    .createHmac("sha256", env.jwtSecret)
    .update(`${phone}:${role}:${challengeId}:${otp.trim()}:${idempotencyKey}`)
    .digest("hex");
}

/**
 * Creates and stores a fresh role-bound OTP challenge.
 * Atomically purges all past challenges, in-flight locks, sessions, and idempotency states for this role.
 */
export async function createOtp(
  phone: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
): Promise<string> {
  const res = await createOtpChallenge(phone, role);
  return res.otp;
}

export async function createOtpChallenge(
  phone: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
): Promise<{ otp: string; challengeId: string }> {
  const normalizedPhone = normalizePhone(phone);
  const otp = generateOtp();
  const challengeId = crypto.randomUUID();
  const now = Date.now();
  const expiresAt = now + env.otpExpirySeconds * 1000;
  const tag = getRedisKeyPrefix(normalizedPhone, role);

  const challenge: OtpChallenge = {
    challengeId,
    phone: normalizedPhone,
    role,
    otp,
    createdAt: now,
    expiresAt,
  };

  try {
    const redis = await getRedis();
    if (redis) {
      const pipeline = redis.pipeline();
      // Set the active challenge with TTL
      pipeline.set(`${tag}:challenge`, JSON.stringify(challenge), "EX", env.otpExpirySeconds);
      // Invalidate any existing in-flight lease and session
      pipeline.del(`${tag}:in_flight`);
      pipeline.del(`${tag}:session`);

      // Invalidate all active idempotency keys for this role challenge
      const idempKeys = await redis.smembers(`${tag}:idemp_keys`).catch(() => []);
      for (const k of idempKeys) {
        pipeline.del(k);
      }
      pipeline.del(`${tag}:idemp_keys`);
      await pipeline.exec();
    }
  } catch {
    // Redis unavailable, fallback to memory
  }

  // Sync memory store
  const memKey = `${normalizedPhone}:${role}`;
  otpStore.set(memKey, challenge);
  inFlightStore.delete(memKey);
  cachedSessionStore.delete(memKey);
  activeInFlightPromises.delete(memKey);

  // Invalidate in-memory idempotency keys for this role
  for (const [key] of idempotencyStore.entries()) {
    if (key.startsWith(`${memKey}:`)) {
      idempotencyStore.delete(key);
    }
  }

  return { otp, challengeId };
}

export type BeginVerificationResult =
  | { status: "ACQUIRED_PRIMARY"; flightId: string; challengeId: string }
  | { status: "JOINED_IN_FLIGHT"; flightId: string; challengeId: string }
  | { status: "CACHED_IDEMPOTENT"; response: VerifyOtpResponse }
  | { status: "INVALID"; reason?: string };

/**
 * Atomic initiation of OTP verification:
 * 1. Validates idempotency request fingerprint: strictly requires matching OTP before returning any cached JWT!
 * 2. Confirms that submitted challengeId (if provided), phone, role, and OTP all match.
 * 3. Enforces single-use challenge lease:
 *    - Same-role concurrent duplicate -> JOINED_IN_FLIGHT.
 *    - Another role challenge cannot be consumed.
 * 4. Acquires ACQUIRED_PRIMARY lease with 10s TTL without deleting the challenge yet.
 */
export async function beginOtpVerification(
  phone: string,
  otp: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
  idempotencyKey?: string,
  challengeId?: string,
): Promise<BeginVerificationResult> {
  const normalizedPhone = normalizePhone(phone);
  const cleanOtp = otp.trim();
  const tag = getRedisKeyPrefix(normalizedPhone, role);
  const oppositeRole = role === "YAJMAN" ? "PANDIT" : "YAJMAN";
  const oppTag = getRedisKeyPrefix(normalizedPhone, oppositeRole);
  const flightId = crypto.randomUUID();

  // 1. Strict Idempotency Check: Validate submitted OTP & request fingerprint!
  if (idempotencyKey) {
    const cached = await getCachedSession(normalizedPhone, role, idempotencyKey);
    if (cached) {
      // Recompute server-side request fingerprint
      const expectedFingerprint = computeRequestFingerprint(
        normalizedPhone,
        role,
        cached.challengeId,
        cleanOtp,
        idempotencyKey,
      );

      // Security Check: Does the submitted request match the original authorized request?
      if (cached.requestFingerprint !== expectedFingerprint) {
        return { status: "INVALID", reason: "FINGERPRINT_OR_OTP_MISMATCH" };
      }

      // Security Check: Does the challenge ID match if supplied?
      if (challengeId && cached.challengeId !== challengeId) {
        return { status: "INVALID", reason: "CHALLENGE_MISMATCH" };
      }

      // Security Check: Does the role match?
      if (cached.role !== role) {
        return { status: "INVALID", reason: "ROLE_MISMATCH" };
      }

      return { status: "CACHED_IDEMPOTENT", response: cached.response };
    }
  }

  try {
    const redis = await getRedis();
    if (redis) {
      // Redis Lua Script: Ensures atomic get, compare, role isolation, and in-flight lease acquisition
      // KEYS[1]: {otp:phone}:role:challenge
      // KEYS[2]: {otp:phone}:role:in_flight
      // KEYS[3]: {otp:phone}:role:session
      // KEYS[4]: {otp:phone}:oppRole:challenge
      // KEYS[5]: {otp:phone}:oppRole:in_flight
      const luaScript = `
        local challengeKey = KEYS[1]
        local inFlightKey = KEYS[2]
        local sessionKey = KEYS[3]
        local oppChallengeKey = KEYS[4]
        local oppInFlightKey = KEYS[5]

        local inputOtp = ARGV[1]
        local flightId = ARGV[2]
        local expectedChallengeId = ARGV[3]
        local leaseTtl = tonumber(ARGV[4])

        -- 1. Read primary role challenge
        local challengeJson = redis.call('get', challengeKey)
        if not challengeJson then
          -- If not found, check if this OTP was issued for the opposite role
          if oppChallengeKey and oppChallengeKey ~= "" then
            local oppJson = redis.call('get', oppChallengeKey)
            if oppJson then
              local opp = cjson.decode(oppJson)
              if opp.otp == inputOtp then
                return { 0, "ROLE_MISMATCH_AT_GENERATION" }
              end
            end
          end

          -- If challenge is gone, check if an in-flight flight is active right now for this role
          local inFlightJson = redis.call('get', inFlightKey)
          if inFlightJson then
            local flight = cjson.decode(inFlightJson)
            return { 2, flight.flightId, flight.challengeId or "" }
          end
          return { 0, "CHALLENGE_EXPIRED_OR_NOT_FOUND" }
        end

        local challenge = cjson.decode(challengeJson)

        -- 2. Verify mandatory challenge ID
        if not expectedChallengeId or expectedChallengeId == "" or challenge.challengeId ~= expectedChallengeId then
          return { 0, "CHALLENGE_ID_MISMATCH" }
        end

        -- 3. Verify OTP
        if challenge.otp ~= inputOtp then
          return { 0, "WRONG_OTP" }
        end

        -- 4. Check if an in-flight lease is ALREADY active for this role challenge
        local inFlightJson = redis.call('get', inFlightKey)
        if inFlightJson then
          local flight = cjson.decode(inFlightJson)
          return { 2, flight.flightId, challenge.challengeId } -- JOINED_IN_FLIGHT
        end

        -- 5. No active lease. Acquire lease ownership!
        local newLease = {
          flightId = flightId,
          challengeId = challenge.challengeId,
          role = challenge.role
        }
        redis.call('set', inFlightKey, cjson.encode(newLease), 'EX', leaseTtl)
        return { 1, flightId, challenge.challengeId } -- ACQUIRED_PRIMARY
      `;

      const result = (await redis.eval(
        luaScript,
        5,
        `${tag}:challenge`,
        `${tag}:in_flight`,
        `${tag}:session`,
        `${oppTag}:challenge`,
        `${oppTag}:in_flight`,
        cleanOtp,
        flightId,
        challengeId || "",
        IN_FLIGHT_TIMEOUT_SECONDS,
      )) as [number, string, string?];

      const status = result[0];
      const returnedFlightId = result[1];
      const returnedChallengeId = result[2] || "";

      if (status === 1) {
        return { status: "ACQUIRED_PRIMARY", flightId: returnedFlightId, challengeId: returnedChallengeId };
      }
      if (status === 2) {
        return { status: "JOINED_IN_FLIGHT", flightId: returnedFlightId, challengeId: returnedChallengeId };
      }
      return { status: "INVALID", reason: returnedFlightId };
    }
  } catch {
    // Redis unavailable, fallback to memory
  }

  // In-Memory Fallback
  const now = Date.now();
  const memKey = `${normalizedPhone}:${role}`;
  const oppMemKey = `${normalizedPhone}:${oppositeRole}`;
  const challenge = otpStore.get(memKey);
  const activeLease = inFlightStore.get(memKey);

  if (!challenge || now > challenge.expiresAt) {
    const oppChallenge = otpStore.get(oppMemKey);
    if (oppChallenge && now <= oppChallenge.expiresAt && oppChallenge.otp === cleanOtp) {
      return { status: "INVALID", reason: "ROLE_MISMATCH_AT_GENERATION" };
    }
    if (activeLease && now <= activeLease.expiresAt) {
      return { status: "JOINED_IN_FLIGHT", flightId: activeLease.flightId, challengeId: activeLease.challengeId };
    }
    return { status: "INVALID", reason: "CHALLENGE_EXPIRED_OR_NOT_FOUND" };
  }

  if (!challengeId || challenge.challengeId !== challengeId) {
    return { status: "INVALID", reason: "CHALLENGE_ID_MISMATCH" };
  }

  if (challenge.otp !== cleanOtp) {
    return { status: "INVALID", reason: "WRONG_OTP" };
  }

  if (activeLease && now <= activeLease.expiresAt) {
    return { status: "JOINED_IN_FLIGHT", flightId: activeLease.flightId, challengeId: challenge.challengeId };
  }

  inFlightStore.set(memKey, {
    flightId,
    challengeId: challenge.challengeId,
    role,
    startedAt: now,
    expiresAt: now + IN_FLIGHT_TIMEOUT_SECONDS * 1000,
  });

  return { status: "ACQUIRED_PRIMARY", flightId, challengeId: challenge.challengeId };
}

/**
 * Commits OTP challenge consumption with strict lease ownership check.
 * - Prevents stale workers from committing after their lease has expired.
 * - Atomically deletes the primary OTP challenge (single-use guarantee).
 * - Stores authoritative session with request fingerprint for secure idempotency.
 */
export async function commitOtpConsumption(
  phone: string,
  role: "YAJMAN" | "PANDIT",
  response: VerifyOtpResponse,
  otp: string,
  challengeId: string,
  flightId: string,
  idempotencyKey?: string,
): Promise<boolean> {
  const normalizedPhone = normalizePhone(phone);
  const tag = getRedisKeyPrefix(normalizedPhone, role);
  const cleanOtp = otp.trim();

  const requestFingerprint = idempotencyKey
    ? computeRequestFingerprint(normalizedPhone, role, challengeId, cleanOtp, idempotencyKey)
    : undefined;

  const sessionData: CachedAuthSession = {
    challengeId,
    phone: normalizedPhone,
    role,
    requestFingerprint,
    idempotencyKey,
    response,
    expiresAt: Date.now() + SESSION_CACHE_TTL_SECONDS * 1000,
  };
  const sessionPayload = JSON.stringify(sessionData);

  try {
    const redis = await getRedis();
    if (redis) {
      // Redis Lua Script: Atomic ownership check & commit
      // KEYS[1]: in_flight
      // KEYS[2]: challenge
      // KEYS[3]: session
      // KEYS[4]: idemp_keys
      const luaCommit = `
        local inFlightKey = KEYS[1]
        local challengeKey = KEYS[2]
        local sessionKey = KEYS[3]
        local idempKeysKey = KEYS[4]

        local expectedFlightId = ARGV[1]
        local sessionPayload = ARGV[2]
        local sessionTtl = tonumber(ARGV[3])
        local idempotencyKey = ARGV[4]
        local idempKey = ARGV[5]
        local idempTtl = tonumber(ARGV[6])

        -- 1. Check lease ownership (fencing token check)
        local inFlightJson = redis.call('get', inFlightKey)
        if not inFlightJson then
          -- Lease expired! Stale worker rejected!
          return 0
        end

        local flight = cjson.decode(inFlightJson)
        if flight.flightId ~= expectedFlightId then
          -- Lock owned by a different flight! Stale worker rejected!
          return 0
        end

        -- 2. Lease verified! Atomically commit:
        redis.call('del', challengeKey)
        redis.call('del', inFlightKey)
        redis.call('set', sessionKey, sessionPayload, 'EX', sessionTtl)

        if idempotencyKey and idempotencyKey ~= "" and idempKey and idempKey ~= "" then
          redis.call('set', idempKey, sessionPayload, 'EX', idempTtl)
          redis.call('sadd', idempKeysKey, idempKey)
        end

        return 1
      `;

      const idempKey = idempotencyKey ? `${tag}:idemp:${idempotencyKey}` : "";

      const res = (await redis.eval(
        luaCommit,
        4,
        `${tag}:in_flight`,
        `${tag}:challenge`,
        `${tag}:session`,
        `${tag}:idemp_keys`,
        flightId,
        sessionPayload,
        SESSION_CACHE_TTL_SECONDS,
        idempotencyKey || "",
        idempKey,
        IDEMPOTENCY_TTL_SECONDS,
      )) as number;

      if (res !== 1) {
        return false;
      }
    }
  } catch {
    // Redis unavailable
  }

  // Memory fallback with lease ownership check
  const memKey = `${normalizedPhone}:${role}`;
  const activeLease = inFlightStore.get(memKey);
  if (activeLease && activeLease.flightId !== flightId) {
    return false; // Stale worker rejected in memory!
  }

  otpStore.delete(memKey);
  inFlightStore.delete(memKey);
  cachedSessionStore.set(memKey, sessionData);
  if (idempotencyKey) {
    idempotencyStore.set(`${memKey}:${idempotencyKey}`, sessionData);
  }

  return true;
}

/**
 * Rollback OTP verification if downstream database or JWT operation fails.
 * - Checks lease ownership before deleting in-flight lock.
 * - Preserves the primary OTP challenge so the user can retry once DB recovers.
 */
export async function rollbackOtpVerification(
  phone: string,
  role: "YAJMAN" | "PANDIT",
  flightId: string,
): Promise<boolean> {
  const normalizedPhone = normalizePhone(phone);
  const tag = getRedisKeyPrefix(normalizedPhone, role);

  try {
    const redis = await getRedis();
    if (redis) {
      const luaRollback = `
        local inFlightKey = KEYS[1]
        local expectedFlightId = ARGV[1]

        local inFlightJson = redis.call('get', inFlightKey)
        if inFlightJson then
          local flight = cjson.decode(inFlightJson)
          if flight.flightId == expectedFlightId then
            redis.call('del', inFlightKey)
            return 1
          end
        end
        return 0
      `;

      await redis.eval(luaRollback, 1, `${tag}:in_flight`, flightId);
    }
  } catch {
    // Redis unavailable
  }

  const memKey = `${normalizedPhone}:${role}`;
  const activeLease = inFlightStore.get(memKey);
  if (activeLease && activeLease.flightId === flightId) {
    inFlightStore.delete(memKey);
    activeInFlightPromises.delete(memKey);
    return true;
  }

  return false;
}

/**
 * Retrieve cached session, strictly validated.
 */
export async function getCachedSession(
  phone: string,
  role: "YAJMAN" | "PANDIT",
  idempotencyKey?: string,
): Promise<CachedAuthSession | null> {
  const normalizedPhone = normalizePhone(phone);
  const tag = getRedisKeyPrefix(normalizedPhone, role);

  try {
    const redis = await getRedis();
    if (redis) {
      if (idempotencyKey) {
        const idempData = await redis.get(`${tag}:idemp:${idempotencyKey}`);
        if (idempData) {
          return JSON.parse(idempData) as CachedAuthSession;
        }
      }
      const data = await redis.get(`${tag}:session`);
      if (data) {
        return JSON.parse(data) as CachedAuthSession;
      }
    }
  } catch {
    // Redis unavailable
  }

  const memKey = `${normalizedPhone}:${role}`;
  if (idempotencyKey) {
    const idempEntry = idempotencyStore.get(`${memKey}:${idempotencyKey}`);
    if (idempEntry && Date.now() <= idempEntry.expiresAt) {
      return idempEntry;
    }
  }

  const entry = cachedSessionStore.get(memKey);
  if (entry && Date.now() <= entry.expiresAt) {
    return entry;
  }

  return null;
}

/**
 * Waits for in-flight session from the primary leader.
 * Fails closed if timeout is reached.
 */
export async function waitForInFlightSession(
  phone: string,
  role: "YAJMAN" | "PANDIT",
  challengeId: string,
  maxWaitMs: number = 1500,
): Promise<VerifyOtpResponse | null> {
  const normalizedPhone = normalizePhone(phone);
  const memKey = `${normalizedPhone}:${role}`;

  // Check in-process promise first if available
  const existingPromise = activeInFlightPromises.get(memKey);
  if (existingPromise) {
    try {
      const result = await Promise.race([
        existingPromise,
        new Promise<null>((resolve) => setTimeout(() => resolve(null), maxWaitMs)),
      ]);
      if (result) return result;
    } catch {
      return null;
    }
  }

  // Poll Redis / cached session store with interval
  const pollIntervalMs = 50;
  const maxAttempts = Math.ceil(maxWaitMs / pollIntervalMs);

  for (let i = 0; i < maxAttempts; i++) {
    const cached = await getCachedSession(normalizedPhone, role);
    if (cached) {
      if (cached.role === role && cached.challengeId === challengeId) {
        return cached.response;
      }
      return null;
    }
    await new Promise((resolve) => setTimeout(resolve, pollIntervalMs));
  }

  return null;
}

export function registerInFlightPromise(
  phone: string,
  role: "YAJMAN" | "PANDIT",
  promise: Promise<VerifyOtpResponse>,
): void {
  const key = `${normalizePhone(phone)}:${role}`;
  activeInFlightPromises.set(key, promise);
  promise
    .catch(() => {})
    .finally(() => {
      activeInFlightPromises.delete(key);
    });
}

export type OtpVerificationResult = "VALID_PRIMARY" | "VALID_BURST_DUPLICATE" | "INVALID";

/** Backwards-compatible verifyOtpDetailed */
export async function verifyOtpDetailed(
  phone: string,
  otp: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
): Promise<OtpVerificationResult> {
  const result = await beginOtpVerification(phone, otp, role);
  if (result.status === "ACQUIRED_PRIMARY") return "VALID_PRIMARY";
  if (result.status === "JOINED_IN_FLIGHT" || result.status === "CACHED_IDEMPOTENT") {
    return "VALID_BURST_DUPLICATE";
  }
  return "INVALID";
}

/** Backwards-compatible verifyOtp */
export async function verifyOtp(phone: string, otp: string): Promise<boolean> {
  const result = await verifyOtpDetailed(phone, otp);
  return result !== "INVALID";
}

/** Backwards-compatible cacheAuthSession */
export async function cacheAuthSession(
  phone: string,
  response: VerifyOtpResponse,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
): Promise<void> {
  await commitOtpConsumption(phone, role, response, "legacy-otp", "legacy-challenge", "legacy-flight");
}

/** Backwards-compatible getCachedAuthSession */
export async function getCachedAuthSession(
  phone: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
): Promise<VerifyOtpResponse | null> {
  const cached = await getCachedSession(phone, role);
  return cached ? cached.response : null;
}

export function getOtpExpirySeconds(): number {
  return env.otpExpirySeconds;
}
