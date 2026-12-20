import { z } from "zod";

export const getPanchangQuerySchema = z.object({
  date: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, "Date must be in YYYY-MM-DD format")
    .optional(),
  latitude: z.coerce.number().min(-90).max(90).optional(),
  longitude: z.coerce.number().min(-180).max(180).optional(),
  city: z.string().max(100).optional(),
  timezone: z.coerce.number().min(-12).max(14).optional().default(5.5),
});

export const getMonthPanchangQuerySchema = z.object({
  year: z.coerce.number().int().min(1900).max(2100),
  month: z.coerce.number().int().min(1).max(12),
  latitude: z.coerce.number().min(-90).max(90).optional(),
  longitude: z.coerce.number().min(-180).max(180).optional(),
  city: z.string().max(100).optional(),
  timezone: z.coerce.number().min(-12).max(14).optional().default(5.5),
});

export const getUpcomingFestivalsQuerySchema = z.object({
  fromDate: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, "Date must be in YYYY-MM-DD format")
    .optional(),
  limit: z.coerce.number().int().min(1).max(50).optional().default(10),
});

export type GetPanchangQuery = z.infer<typeof getPanchangQuerySchema>;
export type GetMonthPanchangQuery = z.infer<typeof getMonthPanchangQuerySchema>;
export type GetUpcomingFestivalsQuery = z.infer<typeof getUpcomingFestivalsQuerySchema>;
