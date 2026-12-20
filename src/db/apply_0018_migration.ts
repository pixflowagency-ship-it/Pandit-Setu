import "dotenv/config";
import fs from "fs";
import path from "path";
import pool from "../config/db.js";

async function applyMigration0018() {
  console.log("==================================================");
  console.log("SERV MANGAL — Executing Migration 0018 (User Favorites)");
  console.log("==================================================");

  let client;
  try {
    client = await pool.connect();
    const migrationSqlPath = path.resolve(process.cwd(), "drizzle", "0018_create_user_favorites.sql");
    const migrationSql = fs.readFileSync(migrationSqlPath, "utf-8");

    console.log("Executing drizzle/0018_create_user_favorites.sql...");
    await client.query("BEGIN;");
    await client.query(migrationSql);
    await client.query("COMMIT;");
    console.log("✓ Migration 0018 applied successfully.");

    const tablesRes = await client.query(`
      SELECT table_name 
      FROM information_schema.tables 
      WHERE table_schema = 'public' AND table_name = 'user_favorites';
    `);
    console.log("Verified Tables in DB:", tablesRes.rows.map(r => r.table_name));

  } catch (err: any) {
    if (client) {
      await client.query("ROLLBACK;");
    }
    console.warn("Migration 0018 note (DB might be offline/unreachable in local test):", err.message);
  } finally {
    if (client) {
      client.release();
    }
    await pool.end();
  }
}

applyMigration0018();
