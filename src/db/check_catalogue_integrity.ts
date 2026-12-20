import pool from "../config/db.js";

async function checkCatalogue() {
  console.log("=== CHECKING POOJA & PRODUCT CATALOGUE INTEGRITY ===");

  // 1. Poojas
  const poojaRes = await pool.query(`
    SELECT 
      count(*) as total,
      count(*) FILTER (WHERE base_price::numeric <= 0) as invalid_price,
      count(*) FILTER (WHERE NOT is_active) as inactive,
      count(*) FILTER (WHERE slug IS NULL OR slug = '') as invalid_slug,
      count(*) FILTER (WHERE title IS NULL OR title = '') as invalid_title,
      min(base_price::numeric) as min_price,
      max(base_price::numeric) as max_price
    FROM poojas;
  `);
  console.log("Poojas Catalogue Integrity:", poojaRes.rows[0]);

  // 2. Products
  const prodRes = await pool.query(`
    SELECT 
      count(*) as total,
      count(*) FILTER (WHERE price::numeric <= 0) as invalid_price,
      count(*) FILTER (WHERE NOT is_active) as inactive,
      count(*) FILTER (WHERE name IS NULL OR name = '') as invalid_name,
      min(price::numeric) as min_price,
      max(price::numeric) as max_price
    FROM products;
  `);
  console.log("Products Catalogue Integrity:", prodRes.rows[0]);

  // 3. Samagri Items
  const samagriRes = await pool.query(`
    SELECT 
      count(*) as total,
      count(*) FILTER (WHERE price::numeric < 0) as negative_price,
      count(*) FILTER (WHERE NOT is_active) as inactive,
      count(*) FILTER (WHERE name IS NULL OR name = '') as invalid_name
    FROM samagri_items;
  `);
  console.log("Samagri Items Integrity:", samagriRes.rows[0]);

  await pool.end();
}

checkCatalogue().catch(console.error);
