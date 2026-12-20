function requireEnv(key: string): string {
  const value = process.env[key];
  if (!value) {
    throw new Error(`${key} environment variable is not set`);
  }
  return value;
}

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  port: Number(process.env.PORT ?? 3000),
  databaseUrl: requireEnv("DATABASE_URL"),
  jwtSecret: requireEnv("JWT_SECRET"),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN ?? "7d",
  otpExpirySeconds: Number(process.env.OTP_EXPIRY_SECONDS ?? 300),
  otpLength: 6,
  redisUrl: process.env.REDIS_URL ?? "redis://localhost:6379",
  corsOrigin: process.env.CORS_ORIGIN ?? "",
  razorpayKeyId: process.env.RAZORPAY_KEY_ID ?? "",
  razorpayKeySecret: process.env.RAZORPAY_KEY_SECRET ?? "",
  razorpayWebhookSecret: process.env.RAZORPAY_WEBHOOK_SECRET ?? "",
} as const;

export function validateProductionConfig(): void {
  if (env.nodeEnv === "production") {
    const missing: string[] = [];
    if (!process.env.RAZORPAY_KEY_ID) missing.push("RAZORPAY_KEY_ID");
    if (!process.env.RAZORPAY_KEY_SECRET) missing.push("RAZORPAY_KEY_SECRET");
    if (!process.env.RAZORPAY_WEBHOOK_SECRET) missing.push("RAZORPAY_WEBHOOK_SECRET");
    if (!process.env.CORS_ORIGIN || process.env.CORS_ORIGIN.trim() === "*" || process.env.CORS_ORIGIN.trim() === "") {
      missing.push("CORS_ORIGIN (must be explicit domain allowlist, wildcard not permitted in production)");
    }
    if (missing.length > 0) {
      throw new Error(`Production configuration error: Missing or invalid required environment variables [${missing.join(", ")}]`);
    }
  }
}

/**
 * Returns allowed CORS origins list.
 * In development/test, provides local safe defaults if CORS_ORIGIN is not provided.
 */
export function getAllowedOrigins(): string[] {
  if (process.env.CORS_ORIGIN && process.env.CORS_ORIGIN !== "*") {
    return process.env.CORS_ORIGIN.split(",").map((o) => o.trim()).filter(Boolean);
  }
  if (env.nodeEnv === "production") {
    throw new Error("CORS_ORIGIN must be explicitly configured in production without wildcards");
  }
  // Safe local development fallbacks
  return [
    "http://localhost:3000",
    "http://localhost:5173",
    "http://127.0.0.1:3000",
    "http://127.0.0.1:5173",
  ];
}

// Automatically validate on startup
validateProductionConfig();

