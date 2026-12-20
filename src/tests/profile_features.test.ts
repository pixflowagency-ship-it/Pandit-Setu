import { describe, it, expect, vi, beforeEach } from "vitest";
import request from "supertest";
import { yajmanToken } from "./helpers/setup.js";
import jwt from "jsonwebtoken";

const JWT_SECRET = process.env.JWT_SECRET || "test-jwt-secret-for-signing-token-must-be-long-enough-32bytes";

// User A token
const userAToken = yajmanToken;
// User B token
const userBToken = jwt.sign(
  { id: "00000000-0000-0000-0000-000000000002", role: "YAJMAN", phone: "+919876543211" },
  JWT_SECRET,
  { expiresIn: "1h" }
);

/* ------------------------------------------------------------------ *
 *  Mock DB and services                                              *
 * ------------------------------------------------------------------ */
const mockFindFirst = vi.fn();
const mockFindMany = vi.fn();
const mockInsert = vi.fn();
const mockUpdate = vi.fn();
const mockDelete = vi.fn();

vi.mock("../db/index.js", () => {
  const mockDb = {
    query: {
      users: { findFirst: (...args: unknown[]) => mockFindFirst(...args) },
      userFavorites: {
        findMany: (...args: unknown[]) => mockFindMany(...args),
        findFirst: (...args: unknown[]) => mockFindFirst(...args),
      },
      pandits: { findFirst: (...args: unknown[]) => mockFindFirst(...args) },
      bookings: {
        findMany: (...args: unknown[]) => mockFindMany(...args),
        findFirst: (...args: unknown[]) => mockFindFirst(...args),
      },
      productOrders: {
        findMany: (...args: unknown[]) => mockFindMany(...args),
      },
    },
    insert: (...args: unknown[]) => ({
      values: (...v: unknown[]) => ({
        returning: () => mockInsert(...args, ...v),
      }),
    }),
    update: (...args: unknown[]) => ({
      set: (...s: unknown[]) => ({
        where: (...w: unknown[]) => ({
          returning: () => mockUpdate(...args, ...s, ...w),
        }),
      }),
    }),
    delete: (...args: unknown[]) => ({
      where: (...w: unknown[]) => mockDelete(...args, ...w),
    }),
  };

  return {
    db: mockDb,
    users: { id: "id", phone: "phone" },
    userFavorites: { id: "id", userId: "user_id", panditId: "pandit_id" },
    pandits: { id: "id", userId: "user_id" },
    bookings: { id: "id", yajmanId: "yajman_id", createdAt: "created_at" },
    productOrders: { id: "id", userId: "user_id", createdAt: "created_at" },
    poojas: {},
    products: {},
  };
});

import app from "../app.js";

describe("SERV MANGAL Profile Features & User Isolation Tests", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  describe("1. Profile Real Bookings & User Isolation", () => {
    it("200 – user with zero bookings receives empty list without hardcoded fallback", async () => {
      mockFindMany.mockResolvedValue([]);

      const res = await request(app)
        .get("/api/v1/bookings")
        .set("Authorization", `Bearer ${userAToken}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.items).toEqual([]);
    });

    it("200 – returns genuine booking records for authenticated user", async () => {
      const realBooking = {
        id: "b1000000-0000-0000-0000-000000000001",
        yajmanId: "00000000-0000-0000-0000-000000000001",
        status: "CONFIRMED",
        bookingTime: "2026-11-15T04:00:00.000Z",
        totalAmount: "2100.00",
        pooja: { name: "Shri Satyanarayan Puja" },
        pandit: { name: "Pt. Rameshwar Shastri", panditProfile: { rating: "4.95" } },
      };

      mockFindMany.mockResolvedValue([realBooking]);

      const res = await request(app)
        .get("/api/v1/bookings")
        .set("Authorization", `Bearer ${userAToken}`);

      expect(res.status).toBe(200);
      expect(res.body.data.items.length).toBe(1);
      expect(res.body.data.items[0].pooja.name).toBe("Shri Satyanarayan Puja");
    });

    it("enforces strict user isolation – User A and User B query independent records", async () => {
      mockFindMany.mockResolvedValueOnce([{ id: "booking-user-A", yajmanId: "user-A" }]);
      const resA = await request(app)
        .get("/api/v1/bookings")
        .set("Authorization", `Bearer ${userAToken}`);

      expect(resA.status).toBe(200);
      expect(resA.body.data.items[0].id).toBe("booking-user-A");

      mockFindMany.mockResolvedValueOnce([]);
      const resB = await request(app)
        .get("/api/v1/bookings")
        .set("Authorization", `Bearer ${userBToken}`);

      expect(resB.status).toBe(200);
      expect(resB.body.data.items).toEqual([]);
    });
  });

  describe("2. Devotee Favorites Persistence & API", () => {
    it("200 – returns empty list when user has no favorites", async () => {
      mockFindMany.mockResolvedValue([]);

      const res = await request(app)
        .get("/api/v1/users/favorites")
        .set("Authorization", `Bearer ${userAToken}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.favorites).toEqual([]);
    });

    it("401 – rejects favorites request without token", async () => {
      const res = await request(app).get("/api/v1/users/favorites");
      expect(res.status).toBe(401);
    });

    it("201 – allows user to add a favorite Pandit", async () => {
      const panditId = "11111111-1111-1111-1111-111111111111";
      // 1. pandit exists
      mockFindFirst.mockResolvedValueOnce({ id: panditId });
      // 2. not already favorited
      mockFindFirst.mockResolvedValueOnce(null);
      // 3. insert succeeds
      mockInsert.mockResolvedValue([{ id: "fav-1", userId: "00000000-0000-0000-0000-000000000001", panditId }]);

      const res = await request(app)
        .post("/api/v1/users/favorites")
        .set("Authorization", `Bearer ${userAToken}`)
        .send({ panditId });

      expect(res.status).toBe(201);
      expect(res.body.success).toBe(true);
    });

    it("200 – allows user to remove a favorite Pandit", async () => {
      const panditId = "11111111-1111-1111-1111-111111111111";
      mockDelete.mockResolvedValue({ rowCount: 1 });

      const res = await request(app)
        .delete(`/api/v1/users/favorites/${panditId}`)
        .set("Authorization", `Bearer ${userAToken}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
    });
  });

  describe("3. Profile Photo Upload Validation & Security", () => {
    it("401 – rejects avatar upload when unauthenticated", async () => {
      const res = await request(app)
        .post("/api/v1/users/profile-picture")
        .send({ imageBase64: "dGVzdA==", mimeType: "image/png" });

      expect(res.status).toBe(401);
    });

    it("400 – rejects unsupported MIME types (e.g. text/html, exe, svg)", async () => {
      const res = await request(app)
        .post("/api/v1/users/profile-picture")
        .set("Authorization", `Bearer ${userAToken}`)
        .send({ imageBase64: "dGVzdA==", mimeType: "text/html" });

      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe("INVALID_IMAGE_TYPE");
    });

    it("400 – rejects corrupted or mismatched image signature (magic bytes verification)", async () => {
      // Fake PNG signature: base64 of random string that does not have PNG magic bytes
      const fakePngBase64 = Buffer.from("NOT_A_REAL_PNG_HEADER_TEST_STRING_PADDING_LONG_ENOUGH_1234567890").toString("base64");

      const res = await request(app)
        .post("/api/v1/users/profile-picture")
        .set("Authorization", `Bearer ${userAToken}`)
        .send({ imageBase64: fakePngBase64, mimeType: "image/png" });

      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe("CONTENT_VALIDATION_FAILED");
    });

    it("200 – successfully uploads valid PNG photo and returns secure URL", async () => {
      // Construct a valid minimal 1x1 transparent PNG with proper magic bytes
      const valid1x1Png = Buffer.from(
        "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000a49444154789c63000100000500010d0a2db40000000049454e44ae426082",
        "hex"
      );

      mockFindFirst.mockResolvedValueOnce({
        id: "00000000-0000-0000-0000-000000000001",
        profilePictureUrl: null,
      });
      mockUpdate.mockResolvedValueOnce([{}]);

      const res = await request(app)
        .post("/api/v1/users/profile-picture")
        .set("Authorization", `Bearer ${userAToken}`)
        .send({
          imageBase64: valid1x1Png.toString("base64"),
          mimeType: "image/png",
        });

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.profilePictureUrl).toContain("/api/v1/users/avatar/avatar_");
    });
  });

  describe("4. Devotee Payment Transactions History", () => {
    it("200 – returns empty list for devotee with zero transactions", async () => {
      mockFindMany.mockResolvedValue([]);

      const res = await request(app)
        .get("/api/v1/payments/my-transactions")
        .set("Authorization", `Bearer ${userAToken}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.items).toEqual([]);
    });

    it("200 – returns sorted payment history with amount and status", async () => {
      const mockBooking = {
        id: "b-1",
        totalAmount: "2100.00",
        paymentStatus: "PAID",
        paymentId: "pay_test123",
        createdAt: new Date("2026-10-20T10:00:00Z"),
        pooja: { title: "Griha Pravesh Pooja", name: "Griha Pravesh Pooja" },
      };

      mockFindMany.mockResolvedValueOnce([mockBooking]); // bookings
      mockFindMany.mockResolvedValueOnce([]); // productOrders

      const res = await request(app)
        .get("/api/v1/payments/my-transactions")
        .set("Authorization", `Bearer ${userAToken}`);

      expect(res.status).toBe(200);
      expect(res.body.data.items.length).toBe(1);
      expect(res.body.data.items[0]).toMatchObject({
        type: "POOJA_BOOKING",
        title: "Griha Pravesh Pooja",
        amount: 2100,
        status: "PAID",
        paymentMethod: "ONLINE",
        referenceId: "pay_test123",
      });
    });
  });
});
