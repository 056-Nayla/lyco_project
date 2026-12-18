import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';

/// Tab Berita: promo + berita lainnya, tema abu-hitam Lyco.
class BeritaScreen extends StatefulWidget {
  const BeritaScreen({super.key, required this.onShop});
  final VoidCallback onShop;

  @override
  State<BeritaScreen> createState() => _BeritaScreenState();
}

class _BeritaScreenState extends State<BeritaScreen> {
  late final Future<SiteSettings> _future = LycoApi.settings();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LycoColors.bg,
      body: SafeArea(
        child: FutureBuilder<SiteSettings>(
          future: _future,
          builder: (context, snap) {
            final s = snap.data;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _heroCard(s),
                const SizedBox(height: 18),
                const Text('Berita lainnya',
                    style: TextStyle(color: LycoColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _newsCard(
                  'Kopi aja ada pasangannya, masa kamu engga?',
                  'Paket favorit Lyco yang bikin nongkrong makin manis: kopi + chiffon cake pandan.',
                  'Cek di Pesan',
                  Icons.local_cafe_outlined,
                ),
                const SizedBox(height: 12),
                _newsCard(
                  'NEW SEASON DI LYCO: Frappe Series!',
                  'Varian frappe creamy terbaru — Nineteen Frappe paling diburu minggu ini.',
                  'Lihat Menu',
                  Icons.local_drink_outlined,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _heroCard(SiteSettings? s) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF262C3D), Color(0xFF12151D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('LYCO COFFEE AND PLACE',
              style: TextStyle(
                  color: LycoColors.muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
          const SizedBox(height: 8),
          Text(
            (s?.promoTitle.isNotEmpty ?? false) ? s!.promoTitle.toUpperCase() : 'NGOPI LEBIH NIKMAT HARI INI',
            style: const TextStyle(color: LycoColors.ink, fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            (s?.promoSubtitle.isNotEmpty ?? false) ? s!.promoSubtitle : 'Temukan kopi favoritmu di Lyco.',
            style: const TextStyle(color: LycoColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: widget.onShop,
              style: lycoPrimaryBtn(),
              child: const Text('Pesan Sekarang'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _newsCard(String title, String desc, String cta, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 140,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF323A52), Color(0xFF1E2330)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Center(
              child: Icon(icon, color: Colors.white38, size: 56),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(color: LycoColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(desc, style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton(
                    onPressed: widget.onShop,
                    style: lycoOutlineBtn(),
                    child: Text(cta),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
