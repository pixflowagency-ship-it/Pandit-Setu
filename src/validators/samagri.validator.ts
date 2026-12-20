import { z } from "zod";

const MAX_LIMIT = 100;
const DEFAULT_LIMIT = 50;
const DEFAULT_PAGE = 1;

/** GET /samagri query params with filtering and pagination. */
export const listSamagriQuerySchema = z
  .object({
    page: z.coerce.number().int().min(1).default(DEFAULT_PAGE),
    limit: z.coerce.number().int().min(1).max(MAX_LIMIT).default(DEFAULT_LIMIT),
    category: z.string().optional(),
    search: z.string().optional(),
  })
  .strict();

export type ListSamagriQuery = z.infer<typeof listSamagriQuerySchema>;

/** GET /samagri/:id route params. */
export const getSamagriByIdParamsSchema = z.object({
  id: z.string().min(1),
});

export type GetSamagriByIdParams = z.infer<typeof getSamagriByIdParamsSchema>;

