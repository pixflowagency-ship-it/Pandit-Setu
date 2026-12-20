import { eq } from "drizzle-orm";
import { db, users, pandits } from "../db/index.js";
import { AppError } from "../utils/api-error.js";
import {
  beginOtpVerification,
  commitOtpConsumption,
  createOtpChallenge,
  getOtpExpirySeconds,
  normalizePhone,
  registerInFlightPromise,
  rollbackOtpVerification,
  waitForInFlightSession,
} from "./otp.service.js";
import { sendSmsOtp } from "./sms.service.js";
import { signToken } from "./jwt.service.js";
import { env } from "../config/env.js";
import { logger } from "../utils/logger.js";
import type { SendOtpResponse, VerifyOtpResponse } from "../types/auth.js";

export async function sendOtp(
  phone: string,
  role?: "YAJMAN" | "PANDIT",
): Promise<SendOtpResponse> {
  const normalizedPhone = normalizePhone(phone);
  const { otp, challengeId } = await createOtpChallenge(normalizedPhone, role);

  logger.info({ phone: normalizedPhone }, "OTP generated");

  await sendSmsOtp(normalizedPhone, otp);

  const response: SendOtpResponse = {
    message: "OTP sent successfully",
    expiresInSeconds: getOtpExpirySeconds(),
    challengeId,
  };

  if (env.nodeEnv !== "production") {
    response.mockOtp = otp;
  }

  return response;
}

export async function verifyOtpAndLogin(
  phone: string,
  otp: string,
  name?: string,
  role: "YAJMAN" | "PANDIT" = "YAJMAN",
  idempotencyKey?: string,
  challengeId?: string,
): Promise<VerifyOtpResponse> {
  const normalizedPhone = normalizePhone(phone);

  const verification = await beginOtpVerification(
    normalizedPhone,
    otp,
    role,
    idempotencyKey,
    challengeId,
  );

  if (verification.status === "INVALID") {
    const errorMsg =
      verification.reason === "CROSS_ROLE_CONCURRENT_CONFLICT"
        ? "This OTP challenge is already being verified by another session"
        : verification.reason === "ROLE_MISMATCH_AT_GENERATION"
          ? "This OTP was issued for a different portal"
          : "The OTP provided is invalid or has expired";

    throw new AppError(401, "INVALID_OTP", errorMsg);
  }

  if (verification.status === "CACHED_IDEMPOTENT") {
    return verification.response;
  }

  // If this is an in-flight duplicate, wait for the authoritative flight to complete
  if (verification.status === "JOINED_IN_FLIGHT") {
    const session = await waitForInFlightSession(
      normalizedPhone,
      role,
      verification.challengeId,
      1500,
    );

    if (!session) {
      // Polling timeout reached without session. Fail closed! Never fall through!
      throw new AppError(
        429,
        "CONCURRENT_VERIFICATION_IN_PROGRESS",
        "Authentication is already in progress for this request. Please wait a moment and retry.",
      );
    }

    // Role isolation assert: Yajman never gets Pandit token and vice-versa
    if (role === "PANDIT" && !session.isPandit && !session.requiresApplication) {
      throw new AppError(403, "ROLE_MISMATCH", "Cannot access Pandit portal with Yajman credentials");
    }

    return session;
  }

  // status === "ACQUIRED_PRIMARY"
  const activeChallengeId = verification.challengeId;
  const flightId = verification.flightId;

  // Wrap downstream DB & JWT execution in an in-process registered promise
  const executeAuth = async (): Promise<VerifyOtpResponse> => {
    try {
      const existingUser = await db.query.users.findFirst({
        where: eq(users.phone, normalizedPhone),
      });

      let user = existingUser;

      if (!user) {
        const finalName = name?.trim() || (role === "PANDIT" ? "Vedic Acharya" : "");
        if (!finalName) {
          throw new AppError(
            400,
            "NAME_REQUIRED",
            "Name is required for new user registration",
          );
        }

        const [createdUser] = await db
          .insert(users)
          .values({
            phone: normalizedPhone,
            name: finalName,
            role: role,
          })
          .returning();

        user = createdUser;

        if (role === "PANDIT") {
          const [initialPandit] = await db
            .insert(pandits)
            .values({
              userId: createdUser.id,
              vedicSpecialization: "Vedic Rituals & Karmakand",
              experienceYears: 1,
              verificationStatus: "PENDING",
              verificationStage: "STAGE_1_COMPLETE",
              isVerified: false,
            })
            .returning();

          const token = signToken({
            id: user.id,
            phone: user.phone,
            role: "PANDIT",
          });

          const response: VerifyOtpResponse = {
            token,
            isPandit: true,
            user: {
              id: user.id,
              phone: user.phone,
              name: user.name,
              fullName: user.name,
              role: "PANDIT",
              dob: user.dob,
              tob: user.tob,
              pob: user.pob,
              gotra: user.gotra,
              zodiac: user.zodiac,
              city: user.city,
              email: user.email,
            },
            pandit: {
              id: initialPandit.id,
              verificationStatus: initialPandit.verificationStatus,
              verificationStage: initialPandit.verificationStage,
              isVerified: initialPandit.isVerified,
            },
          };

          await commitOtpConsumption(
            normalizedPhone,
            role,
            response,
            otp,
            activeChallengeId,
            flightId,
            idempotencyKey,
          );
          return response;
        }
      }

      // User exists - check Pandit profile existence
      const existingPandit = await db.query.pandits.findFirst({
        where: eq(pandits.userId, user.id),
      });

      if (role === "PANDIT") {
        // If user exists but has no pandit profile (Case A & E: Yajman trying to login to Pandit portal)
        if (!existingPandit) {
          const token = signToken({
            id: user.id,
            phone: user.phone,
            role: "YAJMAN",
          });

          const response: VerifyOtpResponse = {
            token,
            isPandit: false,
            requiresApplication: true,
            user: {
              id: user.id,
              phone: user.phone,
              name: user.name,
              fullName: user.name,
              role: "YAJMAN",
              dob: user.dob,
              tob: user.tob,
              pob: user.pob,
              gotra: user.gotra,
              zodiac: user.zodiac,
              city: user.city,
              email: user.email,
            },
          };

          await commitOtpConsumption(
            normalizedPhone,
            role,
            response,
            otp,
            activeChallengeId,
            flightId,
            idempotencyKey,
          );
          return response;
        }

        // Existing Pandit logging in (Case B)
        const token = signToken({
          id: user.id,
          phone: user.phone,
          role: "PANDIT",
        });

        const response: VerifyOtpResponse = {
          token,
          isPandit: true,
          user: {
            id: user.id,
            phone: user.phone,
            name: user.name,
            fullName: user.name,
            role: "PANDIT",
            dob: user.dob,
            tob: user.tob,
            pob: user.pob,
            gotra: user.gotra,
            zodiac: user.zodiac,
            city: user.city,
            email: user.email,
          },
          pandit: {
            id: existingPandit.id,
            verificationStatus: existingPandit.verificationStatus,
            verificationStage: existingPandit.verificationStage,
            isVerified: existingPandit.isVerified,
          },
        };

        await commitOtpConsumption(
          normalizedPhone,
          role,
          response,
          otp,
          activeChallengeId,
          flightId,
          idempotencyKey,
        );
        return response;
      }

      // Yajman / Admin Portal Login Context (Case C & E)
      const roleToIssue = user.role === "ADMIN" ? "ADMIN" : "YAJMAN";
      const token = signToken({
        id: user.id,
        phone: user.phone,
        role: roleToIssue,
      });

      const response: VerifyOtpResponse = {
        token,
        hasPanditProfile: !!existingPandit,
        user: {
          id: user.id,
          phone: user.phone,
          name: user.name,
          fullName: user.name,
          role: roleToIssue,
          dob: user.dob,
          tob: user.tob,
          pob: user.pob,
          gotra: user.gotra,
          zodiac: user.zodiac,
          city: user.city,
          email: user.email,
        },
      };

      await commitOtpConsumption(
        normalizedPhone,
        role,
        response,
        otp,
        activeChallengeId,
        flightId,
        idempotencyKey,
      );
      return response;
    } catch (err) {
      // Downstream failure: Rollback in-flight lock, preserve OTP challenge so user can retry!
      await rollbackOtpVerification(normalizedPhone, role, flightId);
      throw err;
    }
  };

  const authPromise = executeAuth();
  registerInFlightPromise(normalizedPhone, role, authPromise);
  return await authPromise;
}

export async function applyForPandit(userId: string) {
  const user = await db.query.users.findFirst({
    where: eq(users.id, userId),
  });

  if (!user) {
    throw new AppError(404, "NOT_FOUND", "User identity not found");
  }

  let pandit = await db.query.pandits.findFirst({
    where: eq(pandits.userId, userId),
  });

  if (!pandit) {
    const [newPandit] = await db
      .insert(pandits)
      .values({
        userId: user.id,
        vedicSpecialization: "Vedic Rituals & Karmakand",
        experienceYears: 1,
        verificationStatus: "PENDING",
        verificationStage: "STAGE_1_COMPLETE",
        isVerified: false,
      })
      .returning();

    pandit = newPandit;
  }

  const token = signToken({
    id: user.id,
    phone: user.phone,
    role: "PANDIT",
  });

  return {
    token,
    pandit: {
      id: pandit.id,
      verificationStatus: pandit.verificationStatus,
      verificationStage: pandit.verificationStage,
      isVerified: pandit.isVerified,
    },
  };
}
