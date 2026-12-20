import pool from "../config/db.js";

async function explainQueries() {
  console.log("=== PERFORMANCE & QUERY PLAN AUDIT (EXPLAIN) ===");

  const queries = [
    {
      name: "1. PostGIS Nearby Pandit Query Plan",
      sql: `EXPLAIN SELECT id, user_id, ST_Distance(location::geography, ST_SetSRID(ST_MakePoint(77.2090, 28.6139), 4326)::geography) as dist 
            FROM pandits 
            WHERE is_verified = true AND is_available = true 
            ORDER BY location <-> ST_SetSRID(ST_MakePoint(77.2090, 28.6139), 4326) LIMIT 10;`
    },
    {
      name: "2. Product Catalog Filter Query Plan",
      sql: `EXPLAIN SELECT id, name, price, category FROM products WHERE is_active = true AND category = 'Dhoop & Agarbatti' LIMIT 20;`
    },
    {
      name: "3. Bookings Devotee History Query Plan",
      sql: `EXPLAIN SELECT id, pooja_id, total_amount, created_at FROM bookings WHERE yajman_id = '00000000-0000-0000-0000-000000000001' ORDER BY created_at DESC;`
    },
    {
      name: "4. Pandit Dispatch Eligibility with Declines Anti-Join",
      sql: `EXPLAIN SELECT p.id 
            FROM pandits p 
            LEFT JOIN booking_declines bd ON bd.pandit_id = p.user_id AND bd.booking_id = '00000000-0000-0000-0000-000000000001' 
            WHERE p.is_verified = true AND p.is_available = true AND bd.id IS NULL;`
    },
    {
      name: "5. User Phone Authentication Lookup",
      sql: `EXPLAIN SELECT id, phone, full_name, role FROM users WHERE phone = '+919876543210';`
    }
  ];

  for (const q of queries) {
    try {
      console.log(`\n--- ${q.name} ---`);
      const res = await pool.query(q.sql);
      for (const row of res.rows) {
        console.log("  " + row["QUERY PLAN"]);
      }
    } catch (err: any) {
      console.error("  Error running EXPLAIN:", err.message);
    }
  }

  // Measure index coverage on Foreign Keys
  console.log("\n=== FOREIGN KEY INDEX COVERAGE CHECK ===");
  const fkIndexCheckSql = `
    SELECT
      tc.table_name,
      kcu.column_name,
      ccu.table_name AS foreign_table_name,
      EXISTS (
        SELECT 1
        FROM pg_index i
        JOIN pg_attribute a ON a.attrelid = i.indrelid AND a.attnum = ANY(i.indkey)
        WHERE i.indrelid = ('public.' || tc.table_name)::regclass
          AND a.attname = kcu.column_name
      ) as is_indexed
    FROM information_schema.table_constraints tc
    JOIN information_schema.key_column_usage kcu
      ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
    JOIN information_schema.constraint_column_usage ccu
      ON ccu.constraint_name = tc.constraint_name
    WHERE tc.constraint_type = 'FOREIGN KEY' AND tc.table_schema = 'public'
    ORDER BY tc.table_name, kcu.column_name;
  `;
  const fkIdxRes = await pool.query(fkIndexCheckSql);
  const unindexedFks = [];
  for (const row of fkIdxRes.rows) {
    if (!row.is_indexed) {
      unindexedFks.push(`${row.table_name}.${row.column_name} -> ${row.foreign_table_name}`);
      console.warn(`  [MISSING INDEX] FK without index: ${row.table_name}.${row.column_name}`);
    } else {
      console.log(`  [INDEXED] FK indexed: ${row.table_name}.${row.column_name}`);
    }
  }
  console.log(`\nUnindexed Foreign Keys: ${unindexedFks.length} of ${fkIdxRes.rows.length}`);

  await pool.end();
}

explainQueries().catch(console.error);
