// server.js (ESM)
import express from "express";
import cors from "cors";
import sqlite3 from "sqlite3";
import { open } from "sqlite";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { v4 as uuidv4 } from "uuid";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

async function createDb() {
  const dbPath = path.join(__dirname, "app.db");
  console.log("[DB] Opening:", dbPath);

  const db = await open({
    filename: dbPath,
    driver: sqlite3.Database,
  });

  await db.exec(`
    CREATE TABLE IF NOT EXISTS expenses (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      amount REAL NOT NULL,
      date_epoch_ms INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      category TEXT NOT NULL
    );
  `);
  await db.exec(
    `CREATE INDEX IF NOT EXISTS idx_expenses_updated_at ON expenses(updated_at);`
  );
  await db.exec(
    `CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date_epoch_ms);`
  );
  await db.exec(
    `CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses(category);`
  );

  const { count } = await db.get(`SELECT COUNT(*) AS count FROM expenses`);
  console.log("[DB] Ready, rows:", count);
  return db;
}

async function start() {
  const db = await createDb(); // <-- wait for DB before routes

  const app = express();
  app.use(cors());
  app.use(express.json());

  app.use((req, _res, next) => {
    console.log(`[REQ] ${req.method} ${req.url}`);
    next();
  });

  // Routes registered only AFTER db exists
  app.get("/expenses", async (_req, res) => {
    try {
      const rows = await db.all(
        `SELECT * FROM expenses ORDER BY updated_at DESC`
      );
      res.json(rows);
    } catch (e) {
      console.error(e);
      res.status(500).send(String(e));
    }
  });

  app.post("/expenses", async (req, res) => {
    try {
      const body = req.body || {};
      const id = body.id || uuidv4();
      const title = String(body.title || "").trim();
      const amount = Number(body.amount);
      const category = String(body.category || "uncategorized").trim();
      const date_epoch_ms = Number.isFinite(Number(body.date_epoch_ms))
        ? Number(body.date_epoch_ms)
        : Date.now();
      const updated_at = Date.now();

      if (!title) return res.status(400).send("title is required");
      if (!Number.isFinite(amount) || amount <= 0)
        return res.status(400).send("amount must be > 0");

      const result = await db.run(
        `INSERT OR REPLACE INTO expenses
        (id, title, amount, date_epoch_ms, updated_at, category)
       VALUES (?, ?, ?, ?, ?, ?)`,
        [id, title, amount, date_epoch_ms, updated_at, category]
      );

      // 👇 Add this log
      console.log("[DB] insert changes:", result.changes);

      res
        .status(201)
        .json({ id, title, amount, date_epoch_ms, updated_at, category });
    } catch (e) {
      console.error(e);
      res.status(500).send(String(e));
    }
  });

  app.put("/expenses/:id", async (req, res) => {
    try {
      const id = req.params.id;
      const existing = await db.get(`SELECT * FROM expenses WHERE id = ?`, [
        id,
      ]);
      if (!existing) return res.status(404).send("not found");

      const body = req.body || {};
      const title =
        typeof body.title === "string" && body.title.trim()
          ? body.title.trim()
          : existing.title;
      const amount =
        Number.isFinite(Number(body.amount)) && Number(body.amount) > 0
          ? Number(body.amount)
          : existing.amount;
      const category =
        typeof body.category === "string" && body.category.trim()
          ? body.category.trim()
          : existing.category;
      const date_epoch_ms = Number.isFinite(Number(body.date_epoch_ms))
        ? Number(body.date_epoch_ms)
        : existing.date_epoch_ms;
      const updated_at = Date.now();

      const result = await db.run(
        `UPDATE expenses
            SET title = ?, amount = ?, category = ?, date_epoch_ms = ?, updated_at = ?
          WHERE id = ?`,
        [title, amount, category, date_epoch_ms, updated_at, id]
      );

      console.log("[DB] update changes:", result.changes);
      res.json({ id, title, amount, category, date_epoch_ms, updated_at });
    } catch (e) {
      console.error(e);
      res.status(500).send(String(e));
    }
  });

  app.delete("/expenses/:id", async (req, res) => {
    try {
      const id = req.params.id;
      const result = await db.run(`DELETE FROM expenses WHERE id = ?`, [id]);
      console.log("[DB] delete changes:", result.changes);
      res.json({ ok: true });
    } catch (e) {
      console.error(e);
      res.status(500).send(String(e));
    }
  });

  const PORT = process.env.PORT || 3000;
  app.listen(PORT, "0.0.0.0", () => {
    console.log(`API running on http://0.0.0.0:${PORT}`);
  });

  // Debug route (for development only!)
  app.get("/debug/db", async (_req, res) => {
    try {
      const rows = await db.all(
        "SELECT * FROM expenses ORDER BY updated_at DESC"
      );
      res.json({
        count: rows.length,
        rows,
      });
    } catch (e) {
      console.error("[DEBUG] error:", e);
      res.status(500).send(String(e));
    }
  });
}

start().catch((e) => {
  console.error("Fatal start error:", e);
  process.exit(1);
});
