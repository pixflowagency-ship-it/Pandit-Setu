import fs from "fs";
import path from "path";
import crypto from "crypto";
import { eq } from "drizzle-orm";
import { db } from "../db/index.js";
import { users } from "../db/schema/users.js";
import { AppError } from "../utils/api-error.js";

const AVATAR_STORAGE_DIR = path.resolve(process.cwd(), "storage", "profiles");

// Ensure secure storage directory exists
if (!fs.existsSync(AVATAR_STORAGE_DIR)) {
  fs.mkdirSync(AVATAR_STORAGE_DIR, { recursive: true });
}

function validateImageMagicBytes(buffer: Buffer, mime: string): boolean {
  if (buffer.length < 4) return false;

  // JPEG: FF D8 FF
  if (mime === "image/jpeg" || mime === "image/jpg") {
    return buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff;
  }

  // PNG: 89 50 4E 47 (0x89 'P' 'N' 'G')
  if (mime === "image/png") {
    return (
      buffer[0] === 0x89 &&
      buffer[1] === 0x50 &&
      buffer[2] === 0x4e &&
      buffer[3] === 0x47
    );
  }

  // WEBP: RIFF at 0..3, WEBP at 8..11
  if (mime === "image/webp") {
    if (buffer.length < 12) return false;
    const riff = buffer.toString("ascii", 0, 4);
    const webp = buffer.toString("ascii", 8, 12);
    return riff === "RIFF" && webp === "WEBP";
  }

  return false;
}

export async function saveUserAvatar(
  userId: string,
  base64Data: string,
  rawMimeType: string
) {
  const mimeType = rawMimeType.toLowerCase().trim();
  const allowedMimes = ["image/jpeg", "image/png", "image/jpg", "image/webp"];

  if (!allowedMimes.includes(mimeType)) {
    throw new AppError(
      400,
      "INVALID_IMAGE_TYPE",
      "Only JPG, PNG, and WebP images are supported."
    );
  }

  // Decode base64
  let fileBuffer: Buffer;
  try {
    const cleanBase64 = base64Data.replace(/^data:[^;]+;base64,/, "");
    fileBuffer = Buffer.from(cleanBase64, "base64");
  } catch {
    throw new AppError(400, "INVALID_FILE_DATA", "Failed to decode base64 image data");
  }

  const maxBytes = 5 * 1024 * 1024; // 5 MB
  if (fileBuffer.length > maxBytes) {
    throw new AppError(400, "FILE_TOO_LARGE", "Profile photo exceeds 5MB limit");
  }

  if (fileBuffer.length < 50) {
    throw new AppError(400, "INVALID_FILE", "Image file is empty or corrupted");
  }

  if (!validateImageMagicBytes(fileBuffer, mimeType)) {
    throw new AppError(
      400,
      "CONTENT_VALIDATION_FAILED",
      "File content does not match the image header signature"
    );
  }

  // Find existing user to get old avatar filename for cleanup
  const existingUser = await db.query.users.findFirst({
    where: eq(users.id, userId),
  });

  if (!existingUser) {
    throw new AppError(404, "NOT_FOUND", "User not found");
  }

  const ext = mimeType === "image/png" ? ".png" : mimeType === "image/webp" ? ".webp" : ".jpg";
  const uniqueName = `avatar_${userId}_${Date.now()}_${crypto.randomBytes(4).toString("hex")}${ext}`;
  const targetFilePath = path.join(AVATAR_STORAGE_DIR, uniqueName);

  // Write new file
  fs.writeFileSync(targetFilePath, fileBuffer);

  const relativeUrl = `/api/v1/users/avatar/${uniqueName}`;

  // Update DB
  await db
    .update(users)
    .set({
      profilePictureUrl: relativeUrl,
      updatedAt: new Date(),
    })
    .where(eq(users.id, userId));

  // Clean up old avatar file if it was locally stored
  if (existingUser.profilePictureUrl && existingUser.profilePictureUrl.includes("/avatar/")) {
    try {
      const oldFilename = path.basename(existingUser.profilePictureUrl);
      if (oldFilename && oldFilename !== uniqueName) {
        const oldPath = path.join(AVATAR_STORAGE_DIR, oldFilename);
        if (fs.existsSync(oldPath)) {
          fs.unlinkSync(oldPath);
        }
      }
    } catch {
      // Non-critical cleanup failure
    }
  }

  return { profilePictureUrl: relativeUrl };
}

export function getAvatarFilePath(filename: string): { filePath: string; mimeType: string } {
  // Prevent directory traversal
  const safeFilename = path.basename(filename);
  if (safeFilename !== filename || filename.includes("..")) {
    throw new AppError(400, "INVALID_PATH", "Invalid file name");
  }

  const filePath = path.join(AVATAR_STORAGE_DIR, safeFilename);
  if (!fs.existsSync(filePath)) {
    throw new AppError(404, "NOT_FOUND", "Profile photo not found");
  }

  const ext = path.extname(safeFilename).toLowerCase();
  const mimeType = ext === ".png" ? "image/png" : ext === ".webp" ? "image/webp" : "image/jpeg";

  return { filePath, mimeType };
}
