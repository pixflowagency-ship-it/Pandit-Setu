import { describe, it, expect, vi } from "vitest";
import request from "supertest";

// Mock DB module so app can bootstrap cleanly without active PostgreSQL
vi.mock("../db/index.js", () => {
  return {
    db: {
      select: vi.fn(),
      query: { users: { findFirst: vi.fn() } },
    },
    users: {},
    products: {},
    poojas: {},
    bookings: {},
  };
});

import app from "../app.js";
import {
  calculatePanchang,
  getMonthPanchangSummary,
  getUpcomingFestivals,
  TITHI_NAMES,
  NAKSHATRA_NAMES,
  YOGA_NAMES,
} from "../services/panchang.service.js";

describe("Vedic Panchang Astronomical Engine & Service", () => {
  it("computes accurate panchang with all core fields for a given date and location", async () => {
    const result = await calculatePanchang("2026-11-08", 23.1765, 75.7885, "Ujjain", 5.5);

    // Basic structure
    expect(result).toBeDefined();
    expect(result.date).toBe("2026-11-08");
    expect(result.location.name).toContain("Ujjain");
    expect(result.location.latitude).toBeCloseTo(23.18, 1);
    expect(result.location.longitude).toBeCloseTo(75.79, 1);

    // Sun and Moon Timings
    expect(result.sunMoon.sunrise).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);
    expect(result.sunMoon.sunset).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);
    expect(result.sunMoon.solarNoon).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);
    expect(result.sunMoon.dayDuration).toContain("hours");

    // Tithi
    expect(result.tithi.nameEn).toBeTruthy();
    expect(result.tithi.nameHi).toBeTruthy();
    expect(["Shukla", "Krishna"]).toContain(result.tithi.paksha);
    expect(result.tithi.number).toBeGreaterThanOrEqual(1);
    expect(result.tithi.number).toBeLessThanOrEqual(30);
    expect(result.tithi.endTime).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);

    // Nakshatra
    expect(result.nakshatra.nameEn).toBeTruthy();
    expect(result.nakshatra.nameHi).toBeTruthy();
    expect(result.nakshatra.ruler).toBeTruthy();
    expect(result.nakshatra.deity).toBeTruthy();
    expect(result.nakshatra.endTime).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);

    // Yoga and Karana
    expect(result.yoga.nameEn).toBeTruthy();
    expect(result.yoga.nameHi).toBeTruthy();
    expect(result.karana.nameEn).toBeTruthy();
    expect(result.karana.nameHi).toBeTruthy();

    // Muhurats
    expect(result.muhurat.rahukaal.start).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);
    expect(result.muhurat.rahukaal.end).toMatch(/^\d{2}:\d{2}\s+(AM|PM)$/);
    expect(result.muhurat.rahukaal.isAuspicious).toBe(false);

    expect(result.muhurat.abhijit.isAuspicious).toBe(true);
    expect(result.muhurat.brahmaMuhurat.isAuspicious).toBe(true);
    expect(result.muhurat.gulikaKaal.isAuspicious).toBe(false);
    expect(result.muhurat.yamaganda.isAuspicious).toBe(false);
  });

  it("calculates location-dependent variations between Ujjain and Varanasi", async () => {
    // Varanasi is further east (~82.97° E) than Ujjain (~75.78° E), so sunrise occurs earlier in Varanasi
    const ujjain = await calculatePanchang("2026-10-27", 23.1765, 75.7885, "Ujjain", 5.5);
    const varanasi = await calculatePanchang("2026-10-27", 25.3176, 82.9739, "Varanasi", 5.5);

    const parseToMinutes = (timeStr: string) => {
      const match = timeStr.match(/^(\d{2}):(\d{2})\s*(AM|PM)$/i);
      if (!match) return 0;
      let h = parseInt(match[1], 10);
      const m = parseInt(match[2], 10);
      const isPm = match[3].toUpperCase() === "PM";
      if (h === 12) h = isPm ? 12 : 0;
      else if (isPm) h += 12;
      return h * 60 + m;
    };

    const ujjainSunriseMinutes = parseToMinutes(ujjain.sunMoon.sunrise);
    const varanasiSunriseMinutes = parseToMinutes(varanasi.sunMoon.sunrise);

    expect(varanasiSunriseMinutes).toBeLessThan(ujjainSunriseMinutes);
  });

  it("identifies verified festivals and Vrats correctly", async () => {
    // Diwali in 2026 is on 2026-11-08
    const diwali = await calculatePanchang("2026-11-08", 28.6139, 77.209, "New Delhi", 5.5);
    expect(diwali.festival).not.toBeNull();
    expect(diwali.festival?.nameEn).toContain("Diwali");
    expect(diwali.festival?.nameHi).toContain("दीपावली");
    expect(diwali.festival?.badge).toBe("🪔 Deepawali");

    // Maha Shivratri in 2026 is on 2026-02-15
    const shivratri = await calculatePanchang("2026-02-15", 25.3176, 82.9739, "Varanasi", 5.5);
    expect(shivratri.festival).not.toBeNull();
    expect(shivratri.festival?.nameEn).toContain("Maha Shivratri");
  });

  it("generates month calendar day summaries with accurate weekdays and festival badges", async () => {
    const monthData = await getMonthPanchangSummary(2026, 11, 28.6139, 77.209, "Delhi", 5.5);

    expect(monthData.length).toBe(30); // November has 30 days
    expect(monthData[0].day).toBe(1);
    expect(monthData[0].date).toBe("2026-11-01");
    expect(monthData[29].day).toBe(30);
    expect(monthData[29].date).toBe("2026-11-30");

    // Day 8 (Nov 8 Diwali) should have hasFestival true
    const day8 = monthData.find((d) => d.day === 8);
    expect(day8?.hasFestival).toBe(true);
    expect(day8?.festivalNameEn).toContain("Diwali");
  });

  it("retrieves verified upcoming festivals list", () => {
    const list = getUpcomingFestivals("2026-10-01", 5);

    expect(list.length).toBeGreaterThanOrEqual(1);
    expect(list.length).toBeLessThanOrEqual(5);
    expect(list[0]).toHaveProperty("date");
    expect(list[0]).toHaveProperty("nameEn");
    expect(list[0]).toHaveProperty("nameHi");
    expect(list[0]).toHaveProperty("badge");
  });

  it("verifies Sanskrit definitions completeness (30 Tithis, 27 Nakshatras, 27 Yogas)", () => {
    expect(TITHI_NAMES.length).toBe(30);
    expect(NAKSHATRA_NAMES.length).toBe(27);
    expect(YOGA_NAMES.length).toBe(27);
  });
});

describe("Panchang HTTP API Endpoints", () => {
  it("GET /api/v1/panchang – returns 200 with today's Panchang by default", async () => {
    const res = await request(app).get("/api/v1/panchang");

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data).toHaveProperty("date");
    expect(res.body.data).toHaveProperty("tithi");
    expect(res.body.data).toHaveProperty("nakshatra");
    expect(res.body.data).toHaveProperty("yoga");
    expect(res.body.data).toHaveProperty("karana");
    expect(res.body.data).toHaveProperty("sunMoon");
    expect(res.body.data).toHaveProperty("muhurat");
  });

  it("GET /api/v1/panchang/daily with specific date and city query", async () => {
    const res = await request(app).get(
      "/api/v1/panchang/daily?date=2026-11-08&city=Varanasi",
    );

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.date).toBe("2026-11-08");
    expect(res.body.data.location.name).toContain("Varanasi");
  });

  it("GET /api/v1/panchang/month – returns 200 with monthly calendar days", async () => {
    const res = await request(app).get("/api/v1/panchang/month?year=2026&month=11");

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.year).toBe(2026);
    expect(res.body.data.month).toBe(11);
    expect(Array.isArray(res.body.data.days)).toBe(true);
    expect(res.body.data.days.length).toBe(30);
  });

  it("GET /api/v1/panchang/festivals – returns upcoming Hindu festivals", async () => {
    const res = await request(app).get("/api/v1/panchang/festivals?fromDate=2026-10-01&limit=8");

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(Array.isArray(res.body.data.festivals)).toBe(true);
    expect(res.body.data.festivals.length).toBeLessThanOrEqual(8);
  });

  it("handles invalid query parameters gracefully with 400 validation error", async () => {
    const res = await request(app).get("/api/v1/panchang/daily?date=invalid-date");
    expect(res.status).toBe(400);
    expect(res.body.success).toBe(false);
  });
});
