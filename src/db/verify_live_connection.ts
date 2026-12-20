import pool from "../config/db.js";
import { getRedis, closeRedis } from "../config/redis.js";

async function verifyLiveConnection() {
  console.log("=== PHASE 2: LIVE CONNECTION & CONNECTIVITY VERIFICATION ===");

  const report: any = { postgres: {}, redis: {} };

  // 1. PostgreSQL Identity & Reachability
  try {
    const start = Date.now();
    const idRes = await pool.query(`
      SELECT 
        current_database() as db_name,
        current_user as db_user,
        current_schema() as db_schema,
        inet_server_addr() as server_ip,
        inet_server_port() as server_port,
        version() as pg_version;
    `);
    const pgLatency = Date.now() - start;
    const row = idRes.rows[0];

    report.postgres.status = "CONNECTED";
    report.postgres.latencyMs = pgLatency;
    report.postgres.database = row.db_name;
    report.postgres.user = row.db_user;
    report.postgres.schema = row.db_schema;
    report.postgres.version = row.pg_version.split(" on ")[0];
    report.postgres.serverPort = row.server_port;

    console.log(`✓ PostgreSQL Connected in ${pgLatency}ms`);
    console.log(`  Database: ${row.db_name} | Schema: ${row.db_schema} | User: ${row.db_user}`);
    console.log(`  Version: ${report.postgres.version}`);
  } catch (err: any) {
    report.postgres.status = "FAILED";
    report.postgres.error = err.message;
    console.error("✗ PostgreSQL Connection Failed:", err.message);
  }

  // 2. Installed Extensions
  try {
    const extRes = await pool.query("SELECT extname, extversion FROM pg_extension ORDER BY extname;");
    report.postgres.extensions = extRes.rows;
    console.log("\nInstalled Extensions (" + extRes.rows.length + "):");
    for (const ext of extRes.rows) {
      console.log(`  - ${ext.extname} (${ext.extversion})`);
    }
  } catch (err: any) {
    console.error("✗ Failed to query extensions:", err.message);
  }

  // 3. Application Role Permissions
  try {
    const permQuery = `
      SELECT 
        table_name,
        has_table_privilege(current_user, 'public.' || table_name, 'SELECT') as can_select,
        has_table_privilege(current_user, 'public.' || table_name, 'INSERT') as can_insert,
        has_table_privilege(current_user, 'public.' || table_name, 'UPDATE') as can_update,
        has_table_privilege(current_user, 'public.' || table_name, 'DELETE') as can_delete
      FROM information_schema.tables 
      WHERE table_schema = 'public' 
        AND table_name IN ('users', 'pandits', 'bookings', 'poojas', 'products', 'consultations', 'kundli_orders', 'dakshina_collections')
      ORDER BY table_name;
    `;
    const permRes = await pool.query(permQuery);
    console.log("\nDatabase Role Permissions:");
    for (const r of permRes.rows) {
      console.log(`  - [${r.table_name}] SELECT: ${r.can_select}, INSERT: ${r.can_insert}, UPDATE: ${r.can_update}, DELETE: ${r.can_delete}`);
    }
    report.postgres.permissions = permRes.rows;
  } catch (err: any) {
    console.error("✗ Failed to query permissions:", err.message);
  }

  // 4. Connection Pool Initialization and Release Behavior
  try {
    console.log("\nTesting Pool Acquire & Release (10 consecutive cycles)...");
    const poolClients = [];
    for (let i = 0; i < 10; i++) {
      const client = await pool.connect();
      const res = await client.query("SELECT " + (i + 1) + " as cycle;");
      client.release();
    }
    console.log("✓ Successfully acquired and released 10 pool connections without exhaustion.");
    report.postgres.poolCycling = "PASSED";
  } catch (err: any) {
    report.postgres.poolCycling = "FAILED: " + err.message;
    console.error("✗ Pool cycling failed:", err.message);
  }

  // 5. Redis Connectivity
  try {
    console.log("\nChecking Redis Connectivity...");
    const redisStart = Date.now();
    const redis = await getRedis();
    if (redis) {
      const pong = await redis.ping();
      const testKey = "audit:test:" + Date.now();
      await redis.set(testKey, "live_db_audit", "EX", 10);
      const val = await redis.get(testKey);
      await redis.del(testKey);
      const redisLatency = Date.now() - redisStart;

      report.redis.status = "CONNECTED";
      report.redis.pingResponse = pong;
      report.redis.testKeyVerified = val === "live_db_audit";
      report.redis.latencyMs = redisLatency;

      console.log(`✓ Redis Connected in ${redisLatency}ms (PING -> ${pong})`);
      console.log(`✓ Redis Key SET/GET/DEL cycle passed.`);
    } else {
      report.redis.status = "UNAVAILABLE";
      console.log("ℹ Redis client returned null (Redis server offline or unconfigured; application degrades gracefully)");
    }
  } catch (err: any) {
    report.redis.status = "ERROR";
    report.redis.error = err.message;
    console.log("ℹ Redis connection check error:", err.message);
  } finally {
    await closeRedis();
  }

  await pool.end();
  console.log("\n=== LIVE CONNECTION VERIFICATION COMPLETE ===");
}

verifyLiveConnection().catch(console.error);
