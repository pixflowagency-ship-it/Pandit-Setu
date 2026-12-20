import fs from "fs";
import { getTableColumns, getTableName } from "drizzle-orm";
import * as schema from "./schema/index.js";

async function compareDrift() {
  const catalogData = JSON.parse(
    fs.readFileSync(
      "C:/Users/krmta/.gemini/antigravity-ide/brain/7fe45415-d20a-4717-820f-3a5692de3ed3/scratch/catalog_dump.json",
      "utf8"
    )
  );

  const dbTables: string[] = catalogData.tables;
  const dbColumns: any[] = catalogData.columns;

  console.log("=== SCHEMA DRIFT COMPARISON ===");
  
  // Drizzle Tables
  const drizzleTables: Record<string, string[]> = {};
  for (const [key, val] of Object.entries(schema)) {
    try {
      if (val && typeof val === "object" && typeof (val as any)[Symbol.for("drizzle:Name")] === "string") {
        const tblName = getTableName(val as any);
        const colDefs = getTableColumns(val as any);
        const colNames = Object.values(colDefs).map((c: any) => c.name);
        drizzleTables[tblName] = colNames;
      }
    } catch (e) {}
  }

  console.log("\n1. Tables in Drizzle Schema (" + Object.keys(drizzleTables).length + "):", Object.keys(drizzleTables));

  console.log("\n2. Tables in Drizzle Schema but MISSING in DB:");
  for (const t of Object.keys(drizzleTables)) {
    if (!dbTables.includes(t)) {
      console.log(`  - ${t}`);
    }
  }

  console.log("\n3. Tables in DB but MISSING in Drizzle Schema:");
  for (const t of dbTables) {
    if (!drizzleTables[t]) {
      console.log(`  - ${t}`);
    }
  }

  console.log("\n4. Column discrepancies for shared tables:");
  for (const [tblName, dCols] of Object.entries(drizzleTables)) {
    if (!dbTables.includes(tblName)) continue;
    const dbColsForTable = dbColumns
      .filter((c: any) => c.table_name === tblName)
      .map((c: any) => c.column_name);

    const missingInDb = dCols.filter(c => !dbColsForTable.includes(c));
    const extraInDb = dbColsForTable.filter(c => !dCols.includes(c));

    if (missingInDb.length > 0 || extraInDb.length > 0) {
      console.log(`\nTable [${tblName}]:`);
      if (missingInDb.length > 0) {
        console.log(`  - MISSING in DB (defined in Drizzle):`, missingInDb);
      }
      if (extraInDb.length > 0) {
        console.log(`  - EXTRA in DB (not in Drizzle):`, extraInDb);
      }
    } else {
      console.log(`Table [${tblName}]: FULLY SYNCHRONIZED (${dCols.length} columns)`);
    }
  }

  process.exit(0);
}

compareDrift().catch(err => {
  console.error("Drift comparison error:", err);
  process.exit(1);
});
