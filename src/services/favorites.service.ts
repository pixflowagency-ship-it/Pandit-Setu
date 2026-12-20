import { eq, and } from "drizzle-orm";
import { db } from "../db/index.js";
import { userFavorites } from "../db/schema/favorites.js";
import { pandits } from "../db/schema/pandits.js";
import { AppError } from "../utils/api-error.js";

export async function getUserFavorites(userId: string) {
  const favorites = await db.query.userFavorites.findMany({
    where: eq(userFavorites.userId, userId),
    with: {
      pandit: {
        with: {
          user: {
            columns: {
              id: true,
              name: true,
              phone: true,
              profilePictureUrl: true,
            },
          },
        },
      },
    },
  });

  return favorites.map((fav) => ({
    id: fav.id,
    panditId: fav.panditId,
    name: fav.pandit?.user?.name || "Acharya",
    rating: fav.pandit?.rating || "5.00",
    experienceYears: fav.pandit?.experienceYears || 5,
    vedicSpecialization: fav.pandit?.vedicSpecialization || "Vedic Rituals",
    profilePictureUrl: fav.pandit?.user?.profilePictureUrl || null,
    createdAt: fav.createdAt,
  }));
}

export async function addFavorite(userId: string, panditId: string) {
  // 1. Verify that pandit exists
  const pandit = await db.query.pandits.findFirst({
    where: eq(pandits.id, panditId),
  });

  if (!pandit) {
    throw new AppError(404, "NOT_FOUND", "Pandit not found");
  }

  // 2. Check for duplicate favorite (idempotent)
  const existing = await db.query.userFavorites.findFirst({
    where: and(
      eq(userFavorites.userId, userId),
      eq(userFavorites.panditId, panditId)
    ),
  });

  if (existing) {
    return existing;
  }

  // 3. Insert new favorite
  const [created] = await db
    .insert(userFavorites)
    .values({
      userId,
      panditId,
    })
    .returning();

  return created;
}

export async function removeFavorite(userId: string, panditId: string) {
  await db
    .delete(userFavorites)
    .where(
      and(
        eq(userFavorites.userId, userId),
        eq(userFavorites.panditId, panditId)
      )
    );

  return { success: true, message: "Favorite removed successfully" };
}
