import { Router } from "express";
import { asyncHandler, validateQuery } from "../middleware/async-handler.js";
import {
  getDailyPanchangHandler,
  getMonthPanchangHandler,
  getUpcomingFestivalsHandler,
} from "../controllers/panchang.controller.js";
import {
  getPanchangQuerySchema,
  getMonthPanchangQuerySchema,
  getUpcomingFestivalsQuerySchema,
} from "../validators/panchang.validator.js";

const panchangRouter = Router();

// GET /api/v1/panchang or /api/v1/panchang/daily
panchangRouter.get(
  "/",
  validateQuery(getPanchangQuerySchema),
  asyncHandler(getDailyPanchangHandler),
);

panchangRouter.get(
  "/daily",
  validateQuery(getPanchangQuerySchema),
  asyncHandler(getDailyPanchangHandler),
);

// GET /api/v1/panchang/month
panchangRouter.get(
  "/month",
  validateQuery(getMonthPanchangQuerySchema),
  asyncHandler(getMonthPanchangHandler),
);

// GET /api/v1/panchang/festivals
panchangRouter.get(
  "/festivals",
  validateQuery(getUpcomingFestivalsQuerySchema),
  asyncHandler(getUpcomingFestivalsHandler),
);

export default panchangRouter;
