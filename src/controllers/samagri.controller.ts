import type { RequestHandler } from "express";
import { db, samagriItems } from "../db/index.js";
import { eq, and, or, ilike, count, asc } from "drizzle-orm";
import { sendSuccess, sendError } from "../utils/response.js";
import {
  paginationMeta,
  paginatedResponse,
} from "../utils/pagination.js";
import type { ListSamagriQuery } from "../validators/samagri.validator.js";

export const listSamagriItemsHandler: RequestHandler = async (req, res) => {
  const query = (req.validatedQuery || {}) as ListSamagriQuery;
  const { page, limit, offset } = paginationMeta({
    page: query.page ?? 1,
    limit: query.limit ?? 50,
  });

  const conditions = [eq(samagriItems.isActive, true)];

  if (query.category && query.category !== "All") {
    conditions.push(ilike(samagriItems.category, `%${query.category.trim()}%`));
  }

  if (query.search && query.search.trim()) {
    const term = `%${query.search.trim()}%`;
    conditions.push(
      or(
        ilike(samagriItems.name, term),
        ilike(samagriItems.nameEnglish, term),
        ilike(samagriItems.category, term),
        ilike(samagriItems.description, term),
      )!,
    );
  }

  const whereClause = conditions.length === 1 ? conditions[0] : and(...conditions);

  const [items, [{ total }]] = await Promise.all([
    db
      .select()
      .from(samagriItems)
      .where(whereClause)
      .orderBy(asc(samagriItems.sNo))
      .limit(limit)
      .offset(offset),
    db
      .select({ total: count() })
      .from(samagriItems)
      .where(whereClause),
  ]);

  sendSuccess(res, paginatedResponse(items, total, page, limit));
};

export const getSamagriItemByIdHandler: RequestHandler = async (req, res) => {
  const rawId = (req.validatedParams as { id?: string } | undefined)?.id || req.params.id;
  const id = Array.isArray(rawId) ? rawId[0] : String(rawId);

  const item = await db.query.samagriItems.findFirst({
    where: eq(samagriItems.id, id),
  });

  if (!item || !item.isActive) {
    return sendError(res, 404, {
      code: "NOT_FOUND",
      message: `Samagri item with identifier '${id}' not found`,
    });
  }

  sendSuccess(res, item);
};
