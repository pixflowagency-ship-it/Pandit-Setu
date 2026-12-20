import { Router } from "express";
import { asyncHandler, validateQuery, validateParams } from "../middleware/async-handler.js";
import {
  listSamagriItemsHandler,
  getSamagriItemByIdHandler,
} from "../controllers/samagri.controller.js";
import {
  listSamagriQuerySchema,
  getSamagriByIdParamsSchema,
} from "../validators/samagri.validator.js";

const samagriRouter = Router();

samagriRouter.get(
  "/",
  validateQuery(listSamagriQuerySchema),
  asyncHandler(listSamagriItemsHandler),
);

samagriRouter.get(
  "/:id",
  validateParams(getSamagriByIdParamsSchema),
  asyncHandler(getSamagriItemByIdHandler),
);

export default samagriRouter;

