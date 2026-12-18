import fs from 'node:fs';
import path from 'node:path';
import QRCode from 'qrcode';
import { config } from './config.js';
import { readSettings, writeSettings } from './db.js';

/** Payload demo — JELAS bukan QRIS asli yang bisa dibayar. */
export const DEMO_QRIS_PAYLOAD = 'LYCO-QRIS-DEMO::ganti-dengan-string-payload-merchant-asli-dari-bank';

/**
 * Generate PNG QR dari payload string → /uploads/qris-<timestamp>.png.
 * Return url publik. File qris lama dibersihkan biar tidak menumpuk.
 */
export async function generateQrisImage(payload) {
	const name = `qris-${Date.now()}.png`;
	const target = path.join(config.uploadDir, name);
	fs.mkdirSync(config.uploadDir, { recursive: true });
	await QRCode.toFile(target, payload, {
		width: 480,
		margin: 2,
		errorCorrectionLevel: 'M',
		color: { dark: '#000000', light: '#ffffff' }
	});
	try {
		const files = await fs.promises.readdir(config.uploadDir);
		await Promise.all(
			files
				.filter((f) => f !== name && /^qris-\d+\.png$/.test(f))
				.map((f) => fs.promises.unlink(path.join(config.uploadDir, f)).catch(() => {}))
		);
	} catch {
		// abaikan — pembersihan best-effort
	}
	return `/uploads/${name}`;
}

/**
 * Pastikan selalu ada gambar QRIS (dibangkitkan otomatis saat pengaturan kosong).
 * QR demo BUKAN alat bayar sungguhan — ganti via POST /api/settings/qris
 * (admin) dengan string payload QRIS merchant asli dari bank.
 */
export async function ensureQrisImage(db) {
	const s = readSettings(db);
	if (s.qrisImage) return s.qrisImage;
	const url = await generateQrisImage(DEMO_QRIS_PAYLOAD);
	writeSettings(db, { qrisImage: url });
	return url;
}
