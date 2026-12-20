import { Router } from "express";
import { verifyToken } from "../middleware/verify-token.js";
import { asyncHandler, validateBody } from "../middleware/async-handler.js";
import {
  getProfileHandler,
  updateProfileHandler,
  updateFcmTokenHandler,
  uploadAvatarHandler,
  getAvatarHandler,
  getUserFavoritesHandler,
  addFavoriteHandler,
  removeFavoriteHandler,
} from "../controllers/users.controller.js";
import {
  updateProfileSchema,
  fcmTokenSchema,
  uploadAvatarSchema,
  addFavoriteSchema,
} from "../validators/users.validator.js";
import { strictLimiter, apiLimiter } from "../middleware/rate-limit.js";

const usersRouter = Router();

// Profile endpoints
usersRouter.get("/me", verifyToken, asyncHandler(getProfileHandler));
usersRouter.get("/profile", verifyToken, asyncHandler(getProfileHandler));

usersRouter.patch(
  "/me",
  verifyToken,
  validateBody(updateProfileSchema),
  asyncHandler(updateProfileHandler)
);
usersRouter.put(
  "/me",
  verifyToken,
  validateBody(updateProfileSchema),
  asyncHandler(updateProfileHandler)
);
usersRouter.patch(
  "/profile",
  verifyToken,
  validateBody(updateProfileSchema),
  asyncHandler(updateProfileHandler)
);
usersRouter.put(
  "/profile",
  verifyToken,
  validateBody(updateProfileSchema),
  asyncHandler(updateProfileHandler)
);

// Profile photo upload and retrieval
usersRouter.post(
  "/profile-picture",
  strictLimiter,
  verifyToken,
  validateBody(uploadAvatarSchema),
  asyncHandler(uploadAvatarHandler)
);
usersRouter.post(
  "/avatar",
  strictLimiter,
  verifyToken,
  validateBody(uploadAvatarSchema),
  asyncHandler(uploadAvatarHandler)
);
usersRouter.get(
  "/avatar/:filename",
  asyncHandler(getAvatarHandler)
);

// Devotee Favorite Pandits
usersRouter.get(
  "/favorites",
  apiLimiter,
  verifyToken,
  asyncHandler(getUserFavoritesHandler)
);
usersRouter.post(
  "/favorites",
  strictLimiter,
  verifyToken,
  validateBody(addFavoriteSchema),
  asyncHandler(addFavoriteHandler)
);
usersRouter.delete(
  "/favorites/:panditId",
  strictLimiter,
  verifyToken,
  asyncHandler(removeFavoriteHandler)
);

// Notifications FCM Token
usersRouter.post(
  "/fcm-token",
  verifyToken,
  validateBody(fcmTokenSchema),
  asyncHandler(updateFcmTokenHandler)
);

export { usersRouter };
