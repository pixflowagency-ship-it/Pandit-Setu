import type { RequestHandler } from "express";
import { sendSuccess } from "../utils/response.js";
import {
  calculatePanchang,
  getMonthPanchangSummary,
  getUpcomingFestivals,
} from "../services/panchang.service.js";
import type {
  GetPanchangQuery,
  GetMonthPanchangQuery,
  GetUpcomingFestivalsQuery,
} from "../validators/panchang.validator.js";

/**
 * GET /api/v1/panchang/daily
 * Computes verified Vedic Panchang for a given date and location.
 * Defaults to today's local date if not specified.
 */
export const getDailyPanchangHandler: RequestHandler = async (req, res) => {
  const query = (req.validatedQuery || req.query || {}) as GetPanchangQuery;

  const panchang = await calculatePanchang(
    query.date,
    query.latitude,
    query.longitude,
    query.city,
    query.timezone ?? 5.5,
  );

  return sendSuccess(res, panchang);
};

/**
 * GET /api/v1/panchang/month
 * Provides high-speed month grid data with Tithi, Paksha, and festival markers
 * for monthly calendar rendering.
 */
export const getMonthPanchangHandler: RequestHandler = async (req, res) => {
  const query = (req.validatedQuery || req.query || {}) as GetMonthPanchangQuery;

  const days = await getMonthPanchangSummary(
    query.year,
    query.month,
    query.latitude,
    query.longitude,
    query.city,
    query.timezone ?? 5.5,
  );

  return sendSuccess(res, {
    year: query.year,
    month: query.month,
    days,
  });
};

/**
 * GET /api/v1/panchang/festivals
 * Returns verified upcoming Hindu festivals, Ekadashis, and Vrats.
 */
export const getUpcomingFestivalsHandler: RequestHandler = async (req, res) => {
  const query = (req.validatedQuery || req.query || {}) as GetUpcomingFestivalsQuery;

  const festivals = getUpcomingFestivals(query.fromDate, query.limit ?? 10);

  return sendSuccess(res, { festivals });
};
