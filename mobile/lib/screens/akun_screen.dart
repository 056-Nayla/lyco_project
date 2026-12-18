import 'package:flutter/material.dart';

import '../session.dart';
import '../theme.dart';

/// Tab Akun: profil, ganti nomor, keluar. Tema abu-hitam.
class AkunScreen extends StatefulWidget {
  const AkunScreen({super.key, required this.session, required this.onLogout});
  final Session session;
  final VoidCallback onLogout;

  @override
  State<AkunScreen> createState() => _AkunScreenState();
}

class _AkunScreenState extends State<AkunScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LycoColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: LycoColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LycoColors.borderSoft),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.notifications_outlined, color: LycoColors.ink),
                      SizedBox(width: 10),
                      Text('Notifikasi pesanan',
                          style: TextStyle(
                              color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Aktifkan agar perubahan status pesanan tetap muncul di aplikasi Lyco.',
                    style: TextStyle(color: LycoColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.person_outline, color: LycoColors.ink),
                SizedBox(width: 10),
                Text('Akun & WhatsApp',
                    style: TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
              ],
            ),
            const SizedBox(height: 2),
            const Text('Identitas akun dan nomor penerima notifikasi.',
                style: TextStyle(color: LycoColors.muted, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: LycoColors.surface2,
                  child: Text(
                    widget.session.name.isEmpty ? '?' : widget.session.name[0].toUpperCase(),
                    style: const TextStyle(
                        color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.session.name,
                          style: const TextStyle(
                              color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
                      Text('+${widget.session.phone}',
                          style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _kv('WhatsApp', '+${widget.session.phone}'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () async {
                  await widget.session.clear();
                  widget.onLogout();
                },
                style: lycoOutlineBtn(),
                child: const Text('Ganti nomor WhatsApp'),
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.logout_outlined, color: LycoColors.ink),
                SizedBox(width: 10),
                Text('Sesi',
                    style: TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
              ],
            ),
            const SizedBox(height: 2),
            const Text('Keluar dari akun di perangkat ini.',
                style: TextStyle(color: LycoColors.muted, fontSize: 13)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () async {
                  await widget.session.clear();
                  widget.onLogout();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: LycoColors.danger,
                  side: const BorderSide(color: LycoColors.danger),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                ),
                child: const Text('Keluar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: const TextStyle(color: LycoColors.muted, fontSize: 14)),
        Text(v,
            style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    ),
  );
}
