import pool from "../config/db.js";

async function checkReferentialIntegrity() {
  console.log("=== CHECKING REFERENTIAL INTEGRITY ===");

  const fkChecks = [
    { name: "bookings -> users(yajman_id)", sql: "SELECT count(*) FROM bookings b LEFT JOIN users u ON b.yajman_id = u.id WHERE u.id IS NULL;" },
    { name: "bookings -> users(pandit_id)", sql: "SELECT count(*) FROM bookings b LEFT JOIN users u ON b.pandit_id = u.id WHERE b.pandit_id IS NOT NULL AND u.id IS NULL;" },
    { name: "bookings -> poojas(pooja_id)", sql: "SELECT count(*) FROM bookings b LEFT JOIN poojas p ON b.pooja_id = p.id WHERE p.id IS NULL;" },
    { name: "booking_declines -> bookings", sql: "SELECT count(*) FROM booking_declines bd LEFT JOIN bookings b ON bd.booking_id = b.id WHERE b.id IS NULL;" },
    { name: "booking_declines -> users(pandit)", sql: "SELECT count(*) FROM booking_declines bd LEFT JOIN users u ON bd.pandit_id = u.id WHERE u.id IS NULL;" },
    { name: "pandits -> users(user_id)", sql: "SELECT count(*) FROM pandits p LEFT JOIN users u ON p.user_id = u.id WHERE u.id IS NULL;" },
    { name: "pandit_profiles -> users(user_id)", sql: "SELECT count(*) FROM pandit_profiles pp LEFT JOIN users u ON pp.user_id = u.id WHERE u.id IS NULL;" },
    { name: "pandit_documents -> pandits", sql: "SELECT count(*) FROM pandit_documents pd LEFT JOIN pandits p ON pd.pandit_id = p.id WHERE p.id IS NULL;" },
    { name: "pandit_services -> pandits", sql: "SELECT count(*) FROM pandit_services ps LEFT JOIN pandits p ON ps.pandit_id = p.id WHERE p.id IS NULL;" },
    { name: "pandit_services -> poojas", sql: "SELECT count(*) FROM pandit_services ps LEFT JOIN poojas p ON ps.pooja_id = p.id WHERE p.id IS NULL;" },
    { name: "pandit_mantra_recordings -> pandits", sql: "SELECT count(*) FROM pandit_mantra_recordings pmr LEFT JOIN pandits p ON pmr.pandit_id = p.id WHERE p.id IS NULL;" },
    { name: "dakshina_collections -> bookings", sql: "SELECT count(*) FROM dakshina_collections dc LEFT JOIN bookings b ON dc.booking_id = b.id WHERE b.id IS NULL;" },
    { name: "dakshina_collections -> users(pandit)", sql: "SELECT count(*) FROM dakshina_collections dc LEFT JOIN users u ON dc.pandit_id = u.id WHERE u.id IS NULL;" },
    { name: "consultations -> users", sql: "SELECT count(*) FROM consultations c LEFT JOIN users u ON c.user_id = u.id WHERE u.id IS NULL;" },
    { name: "consultations -> pandits", sql: "SELECT count(*) FROM consultations c LEFT JOIN pandits p ON c.assigned_pandit_id = p.id WHERE c.assigned_pandit_id IS NOT NULL AND p.id IS NULL;" },
    { name: "kundli_orders -> users", sql: "SELECT count(*) FROM kundli_orders ko LEFT JOIN users u ON ko.user_id = u.id WHERE u.id IS NULL;" },
    { name: "kundli_orders -> pandits", sql: "SELECT count(*) FROM kundli_orders ko LEFT JOIN pandits p ON ko.assigned_pandit_id = p.id WHERE ko.assigned_pandit_id IS NOT NULL AND p.id IS NULL;" },
    { name: "product_orders -> users(customer_id)", sql: "SELECT count(*) FROM product_orders po LEFT JOIN users u ON po.customer_id = u.id WHERE u.id IS NULL;" },
    { name: "product_order_items -> product_orders", sql: "SELECT count(*) FROM product_order_items poi LEFT JOIN product_orders po ON poi.order_id = po.id WHERE po.id IS NULL;" },
    { name: "product_order_items -> products", sql: "SELECT count(*) FROM product_order_items poi LEFT JOIN products pr ON poi.product_id = pr.id WHERE pr.id IS NULL;" },
    { name: "user_favorites -> users", sql: "SELECT count(*) FROM user_favorites uf LEFT JOIN users u ON uf.user_id = u.id WHERE u.id IS NULL;" },
    { name: "user_favorites -> pandits", sql: "SELECT count(*) FROM user_favorites uf LEFT JOIN pandits p ON uf.pandit_id = p.id WHERE p.id IS NULL;" },
    { name: "subscriptions -> users", sql: "SELECT count(*) FROM subscriptions s LEFT JOIN users u ON s.user_id = u.id WHERE u.id IS NULL;" }
  ];

  for (const check of fkChecks) {
    try {
      const res = await pool.query(check.sql);
      const orphans = parseInt(res.rows[0].count, 10);
      if (orphans > 0) {
        console.warn(`[FAIL] ${check.name}: ${orphans} ORPHANED ROWS!`);
      } else {
        console.log(`[PASS] ${check.name}: 0 orphans`);
      }
    } catch (err: any) {
      console.error(`[ERROR] ${check.name}: ${err.message}`);
    }
  }

  // Check for duplicate phone numbers in users
  const dupUsers = await pool.query("SELECT phone, count(*) FROM users GROUP BY phone HAVING count(*) > 1;");
  console.log(`Duplicate phones in users: ${dupUsers.rows.length}`);

  // Check for duplicate active pandit records per user
  const dupPandits = await pool.query("SELECT user_id, count(*) FROM pandits GROUP BY user_id HAVING count(*) > 1;");
  console.log(`Duplicate pandits per user: ${dupPandits.rows.length}`);

  await pool.end();
}

checkReferentialIntegrity().catch(console.error);
