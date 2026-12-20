import type { RequestHandler } from "express";
import { sendSuccess } from "../utils/response.js";
import { sendOtp, verifyOtpAndLogin } from "../services/auth.service.js";
import type { SendOtpInput, VerifyOtpInput } from "../validators/auth.validator.js";

export const sendOtpHandler: RequestHandler = async (req, res) => {
  const { phone, role } = req.body as SendOtpInput;
  const result = await sendOtp(phone, role);
  sendSuccess(res, result);
};

export const verifyOtpHandler: RequestHandler = async (req, res) => {
  const { phone, otp, name, role, idempotencyKey, challengeId } = req.body as VerifyOtpInput;
  const headerIdemp = (req.headers["x-idempotency-key"] || req.headers["idempotency-key"]) as string | undefined;
  const headerChallenge = (req.headers["x-challenge-id"] || req.headers["challenge-id"]) as string | undefined;
  const effectiveIdempKey = idempotencyKey || (typeof headerIdemp === "string" ? headerIdemp.trim() : undefined);
  const effectiveChallengeId = challengeId || (typeof headerChallenge === "string" ? headerChallenge.trim() : undefined);
  const result = await verifyOtpAndLogin(phone, otp, name, role, effectiveIdempKey, effectiveChallengeId);
  sendSuccess(res, result);
};
