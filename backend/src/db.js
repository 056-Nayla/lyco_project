import { DatabaseSync } from 'node:sqlite';
import bcrypt from 'bcryptjs';
import fs from 'node:fs';
import path from 'node:path';
import { config } from './config.js';
import { defaultSettings } from './seed-settings.js';
import { seedCategories, seedProducts } from './seed-data.js';

/**
 * Buka (atau buat) database SQLite + siapkan skema.
 * @param {string} [dbPath] default dari config. Pakai ':memory:' untuk testing.
 */
export function openDatabase(dbPath = config.dbPath) {
	if (dbPath !== ':memory:') fs.mkdirSync(path.dirname(dbPath), { recursive: true });
	const db = new DatabaseSync(dbPath);
	db.exec('PRAGMA journal_mode = WAL;');
	db.exec('PRAGMA foreign_keys = ON;');
	db.exec(`
		CREATE TABLE IF NOT EXISTS users (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			username TEXT UNIQUE NOT NULL,
			password_hash TEXT NOT NULL,
			role TEXT NOT NULL DEFAULT 'admin',
			created_at TEXT NOT NULL DEFAULT (datetime('now'))
		);
		CREATE TABLE IF NOT EXISTS categories (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			name TEXT UNIQUE NOT NULL,
			position INTEGER NOT NULL DEFAULT 0
		);
		CREATE TABLE IF NOT EXISTS products (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			name TEXT NOT NULL,
			description TEXT NOT NULL DEFAULT '',
			price INTEGER NOT NULL,
			image TEXT NOT NULL DEFAULT '',
			category TEXT NOT NULL,
			featured INTEGER NOT NULL DEFAULT 0,
			created_at TEXT NOT NULL DEFAULT (datetime('now')),
			updated_at TEXT NOT NULL DEFAULT (datetime('now'))
		);
		CREATE INDEX IF NOT EXISTS idx_products_category ON products(category);
		CREATE TABLE IF NOT EXISTS settings (
			id INTEGER PRIMARY KEY CHECK (id = 1),
			data TEXT NOT NULL,
			updated_at TEXT NOT NULL DEFAULT (datetime('now'))
		);
		CREATE TABLE IF NOT EXISTS orders (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			code TEXT UNIQUE NOT NULL,
			buyer_name TEXT NOT NULL,
			buyer_session TEXT NOT NULL,
			buyer_phone TEXT NOT NULL DEFAULT '',
			table_no TEXT NOT NULL DEFAULT '',
			note TEXT NOT NULL DEFAULT '',
			order_type TEXT NOT NULL DEFAULT 'takeaway',
			address TEXT NOT NULL DEFAULT '',
			lat REAL,
			lng REAL,
			payment TEXT NOT NULL DEFAULT 'qris',
			items TEXT NOT NULL,
			total INTEGER NOT NULL,
			status TEXT NOT NULL DEFAULT 'baru',
			created_at TEXT NOT NULL DEFAULT (datetime('now')),
			updated_at TEXT NOT NULL DEFAULT (datetime('now'))
		);
		CREATE INDEX IF NOT EXISTS idx_orders_session ON orders(buyer_session);
		CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
	`);
	// Migrasi ringan: tambah kolom buyer_phone kalau DB lama belum punya.
	try {
		const cols = db.prepare('PRAGMA table_info(orders)').all();
		if (!cols.some((c) => c.name === 'buyer_phone')) {
			db.exec("ALTER TABLE orders ADD COLUMN buyer_phone TEXT NOT NULL DEFAULT '';");
		}
	} catch {
		// abaikan — tabel baru sudah mencakup kolom via CREATE TABLE di bawah ini pada DB fresh
		// (kolom didefinisikan di CREATE TABLE IF NOT EXISTS di atas untuk DB baru via fallback).
	}
	// Migrasi ringan: kolom delivery/online (order_type, address, lat, lng).
	for (const [col, ddl] of [
		['order_type', "ALTER TABLE orders ADD COLUMN order_type TEXT NOT NULL DEFAULT 'takeaway';"],
		['address', "ALTER TABLE orders ADD COLUMN address TEXT NOT NULL DEFAULT '';"],
		['payment', "ALTER TABLE orders ADD COLUMN payment TEXT NOT NULL DEFAULT 'qris';"],
		['lat', 'ALTER TABLE orders ADD COLUMN lat REAL;'],
		['lng', 'ALTER TABLE orders ADD COLUMN lng REAL;']
	]) {
		try {
			const cols = db.prepare('PRAGMA table_info(orders)').all();
			if (!cols.some((c) => c.name === col)) db.exec(ddl);
		} catch {
			// abaikan — DB fresh sudah mencakup kolom via CREATE TABLE
		}
	}
	// Pastikan kolom ada untuk DB fresh yang dibuat sebelum migrasi sempat jalan:
	try {
		db.exec("ALTER TABLE orders ADD COLUMN buyer_phone TEXT NOT NULL DEFAULT '';");
	} catch {
		// sudah ada — abaikan
	}
	db.exec(`
		CREATE TABLE IF NOT EXISTS tables (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			code TEXT UNIQUE NOT NULL,
			name TEXT NOT NULL DEFAULT '',
			active INTEGER NOT NULL DEFAULT 1,
			position INTEGER NOT NULL DEFAULT 0
		);
	`);
	return db;
}

export function rowToProduct(row) {
	if (!row) return null;
	return {
		id: row.id,
		name: row.name,
		description: row.description ?? '',
		price: row.price,
		image: row.image ?? '',
		category: row.category,
		featured: row.featured === 1
	};
}

export function rowToTable(row) {
	if (!row) return null;
	return {
		code: row.code,
		name: row.name ?? '',
		active: row.active === 1
	};
}

/** Meja bawaan saat DB masih kosong. */
export const DEFAULT_TABLES = ['1', '2', '3', '4', '5', '6', '7', '8'];

export function rowToOrder(row) {
	if (!row) return null;
	let items = [];
	try {
		items = JSON.parse(row.items ?? '[]');
	} catch {
		items = [];
	}
	return {
		id: row.id,
		code: row.code,
		buyer_name: row.buyer_name,
		buyer_session: row.buyer_session,
		buyer_phone: row.buyer_phone ?? '',
		table_no: row.table_no ?? '',
		note: row.note ?? '',
		order_type: row.order_type ?? 'takeaway',
		address: row.address ?? '',
		lat: row.lat ?? null,
		lng: row.lng ?? null,
		payment: row.payment ?? 'qris',
		items,
		total: row.total,
		status: row.status,
		created_at: row.created_at,
		updated_at: row.updated_at
	};
}

/** Seed awal: admin + kategori + produk + settings. Idempotent kecuali reset=true. */
export function seedDatabase(db, { reset = false } = {}) {
	if (reset) {
		db.exec('DELETE FROM products; DELETE FROM categories; DELETE FROM settings; DELETE FROM users;');
	}

	const userCols = db.prepare('PRAGMA table_info(users)').all();
	if (!userCols.some((c) => c.name === 'role')) {
		db.exec("ALTER TABLE users ADD COLUMN role TEXT NOT NULL DEFAULT 'admin';");
	}

	const ensureUser = (username, password, role) => {
		if (!username) return;
		const exists = db.prepare('SELECT id FROM users WHERE username = ?').get(username);
		if (!exists) {
			const hash = bcrypt.hashSync(password, 10);
			db.prepare('INSERT INTO users (username, password_hash, role) VALUES (?, ?, ?)').run(
				username,
				hash,
				role
			);
		}
	};
	ensureUser(config.adminUsername, config.adminPassword, 'admin');
	if (config.superadminUsername && config.superadminUsername !== config.adminUsername) {
		ensureUser(config.superadminUsername, config.superadminPassword, 'superadmin');
	}

	const catCount = db.prepare('SELECT COUNT(*) AS n FROM categories').get().n;
	if (catCount === 0) {
		const insert = db.prepare('INSERT INTO categories (name, position) VALUES (?, ?)');
		seedCategories.forEach((name, i) => insert.run(name, i));
	}

	const prodCount = db.prepare('SELECT COUNT(*) AS n FROM products').get().n;
	if (prodCount === 0) {
		const insert = db.prepare(
			'INSERT INTO products (name, description, price, image, category, featured) VALUES (?, ?, ?, ?, ?, ?)'
		);
		for (const p of seedProducts) {
			insert.run(p.name, p.description ?? '', p.price, p.image ?? '', p.category, p.featured ? 1 : 0);
		}
	}

	const settingsCount = db.prepare('SELECT COUNT(*) AS n FROM settings WHERE id = 1').get().n;
	if (settingsCount === 0) {
		db.prepare('INSERT INTO settings (id, data) VALUES (1, ?)').run(JSON.stringify(defaultSettings));
	}

	const tableCount = db.prepare('SELECT COUNT(*) AS n FROM tables').get().n;
	if (tableCount === 0) {
		const insert = db.prepare('INSERT INTO tables (code, position) VALUES (?, ?)');
		DEFAULT_TABLES.forEach((code, i) => insert.run(code, i));
	}
}

export function readSettings(db) {
	const row = db.prepare('SELECT data FROM settings WHERE id = 1').get();
	if (!row) return { ...defaultSettings };
	try {
		return { ...defaultSettings, ...JSON.parse(row.data) };
	} catch {
		return { ...defaultSettings };
	}
}

export function writeSettings(db, next) {
	const merged = { ...defaultSettings, ...next };
	db.prepare("UPDATE settings SET data = ?, updated_at = datetime('now') WHERE id = 1").run(
		JSON.stringify(merged)
	);
	return merged;
}
