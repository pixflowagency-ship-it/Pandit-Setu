import { z } from "zod";

export const updateProfileSchema = z.object({
  fullName: z.string().min(1).optional(),
  email: z.string().email().optional(),
  dob: z.string().optional(),
  tob: z.string().optional(),
  pob: z.string().optional(),
  gotra: z.string().optional(),
  zodiac: z.string().optional(),
  city: z.string().optional(),
  address: z.string().max(1000).optional().nullable(),
  profilePictureUrl: z.string().max(2000).optional().nullable(),
}).strict();

export type UpdateProfileInput = z.infer<typeof updateProfileSchema>;

export const uploadAvatarSchema = z
  .object({
    imageBase64: z.string().min(1, "Base64 image data is required"),
    mimeType: z.string().min(1, "MIME type is required"),
    fileName: z.string().optional(),
  })
  .strict();

export type UploadAvatarInput = z.infer<typeof uploadAvatarSchema>;

export const addFavoriteSchema = z
  .object({
    panditId: z.string().uuid("panditId must be a valid UUID"),
  })
  .strict();

export type AddFavoriteInput = z.infer<typeof addFavoriteSchema>;

export const fcmTokenSchema = z
  .object({
    token: z.string().max(255, "Token is too long").min(1, "Token is required"),
  })
  .strict();
