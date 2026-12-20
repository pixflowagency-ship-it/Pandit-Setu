import type { RequestHandler } from "express";
import { db, users } from "../db/index.js";
import { eq } from "drizzle-orm";
import { sendSuccess } from "../utils/response.js";
import { AppError } from "../utils/api-error.js";
import type { UpdateProfileInput, UploadAvatarInput, AddFavoriteInput } from "../validators/users.validator.js";
import { saveUserAvatar, getAvatarFilePath } from "../services/avatar.service.js";
import {
  getUserFavorites,
  addFavorite,
  removeFavorite,
} from "../services/favorites.service.js";

export const getProfileHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "User not authenticated");
  }

  const user = await db.query.users.findFirst({
    where: eq(users.id, req.user.id),
  });

  if (!user) {
    throw new AppError(404, "USER_NOT_FOUND", "User not found");
  }

  sendSuccess(res, {
    id: user.id,
    phone: user.phone,
    fullName: user.name,
    role: user.role,
    dob: user.dob,
    tob: user.tob,
    pob: user.pob,
    gotra: user.gotra,
    zodiac: user.zodiac,
    city: user.city,
    address: user.address,
    email: user.email,
    profilePictureUrl: user.profilePictureUrl || null,
  });
};

export const updateProfileHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "User not authenticated");
  }

  const { fullName, email, dob, tob, pob, gotra, zodiac, city, address, profilePictureUrl } =
    req.body as UpdateProfileInput;

  const updateObj: Partial<Record<string, string | null>> = {};
  if (fullName) updateObj.name = fullName.trim();
  if (email) updateObj.email = email.trim();
  if (dob) updateObj.dob = dob;
  if (tob) updateObj.tob = tob;
  if (pob) updateObj.pob = pob;
  if (gotra) updateObj.gotra = gotra;
  if (zodiac) updateObj.zodiac = zodiac;
  if (city) updateObj.city = city;
  if (address !== undefined) updateObj.address = address?.trim() || null;
  if (profilePictureUrl !== undefined) updateObj.profilePictureUrl = profilePictureUrl?.trim() || null;

  if (Object.keys(updateObj).length === 0) {
    throw new AppError(400, "NO_FIELDS", "No updatable fields provided");
  }

  const [updatedUser] = await db
    .update(users)
    .set(updateObj)
    .where(eq(users.id, req.user.id))
    .returning();

  sendSuccess(res, { message: "Profile updated", user: updatedUser });
};

export const uploadAvatarHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Authentication required");
  }

  const { imageBase64, mimeType } = req.body as UploadAvatarInput;

  const result = await saveUserAvatar(req.user.id, imageBase64, mimeType);

  sendSuccess(res, {
    message: "Profile photo uploaded successfully",
    profilePictureUrl: result.profilePictureUrl,
  });
};

export const getAvatarHandler: RequestHandler = async (req, res) => {
  const filename = String(req.params.filename);
  const { filePath, mimeType } = getAvatarFilePath(filename);

  res.setHeader("Content-Type", mimeType);
  res.setHeader("Cache-Control", "public, max-age=86400");
  res.sendFile(filePath);
};

export const getUserFavoritesHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Authentication required");
  }

  const favorites = await getUserFavorites(req.user.id);
  sendSuccess(res, { favorites });
};

export const addFavoriteHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Authentication required");
  }

  const { panditId } = req.body as AddFavoriteInput;
  const favorite = await addFavorite(req.user.id, panditId);

  sendSuccess(res, { favorite }, 201);
};

export const removeFavoriteHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Authentication required");
  }

  const panditId = String(req.params.panditId);
  const result = await removeFavorite(req.user.id, panditId);

  sendSuccess(res, result);
};

export const updateFcmTokenHandler: RequestHandler = async (req, res) => {
  if (!req.user) {
    throw new AppError(401, "UNAUTHORIZED", "Authentication required");
  }

  const { token } = req.body as { token: string };

  const [updatedUser] = await db
    .update(users)
    .set({
      fcmToken: token,
      updatedAt: new Date(),
    })
    .where(eq(users.id, req.user.id))
    .returning();

  if (!updatedUser) {
    throw new AppError(404, "NOT_FOUND", "User not found");
  }

  sendSuccess(res, { message: "FCM token updated successfully" });
};
