import { z } from "zod";

const phoneSchema = z
  .string()
  .trim()
  .regex(/^(\+91)?[6-9]\d{9}$/, "Phone must be a valid 10-digit Indian mobile number");

export const sendOtpSchema = z.object({
  phone: phoneSchema,
  role: z.enum(["YAJMAN", "PANDIT"]).optional(),
}).strict();

export const verifyOtpSchema = z.object({
  phone: phoneSchema,
  otp: z
    .string()
    .trim()
    .regex(/^\d{6}$/, "OTP must be a 6-digit code"),
  name: z.string().trim().min(2).max(255).optional(),
  role: z.enum(["YAJMAN", "PANDIT"]).optional(),
  idempotencyKey: z.string().trim().min(8).max(128).optional(),
  challengeId: z.string().trim().min(8, "Valid challenge ID is required"),
}).strict();

export type SendOtpInput = z.infer<typeof sendOtpSchema>;
export type VerifyOtpInput = z.infer<typeof verifyOtpSchema>;
