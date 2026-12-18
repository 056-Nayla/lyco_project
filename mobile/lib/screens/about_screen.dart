import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';

/// Layar pembuka tentang Lyco: banner + info outlet, lalu tombol masuk.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, required this.onEnter});
  final VoidCallback onEnter;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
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
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 8),
                const Text('LYCO COFFEE AND PLACE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: LycoColors.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        letterSpacing: 1.6)),
                const SizedBox(height: 12),
                _hero(s),
                const SizedBox(height: 14),
                if (s != null &&
                    (s.promoTitle.isNotEmpty || s.promoSubtitle.isNotEmpty))
                  _promo(s),
                if (s != null &&
                    (s.promoTitle.isNotEmpty || s.promoSubtitle.isNotEmpty))
                  const SizedBox(height: 14),
                _info(s),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: widget.onEnter,
                    style: lycoPrimaryBtn().copyWith(
                      textStyle: WidgetStateProperty.all(
                          const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Masuk ke Lyco'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pesan kopi favoritmu: dine-in, takeaway, atau pesan dari meja.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: LycoColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 12),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _hero(SiteSettings? s) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF323A52), Color(0xFF12151D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LycoColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: LycoColors.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: LycoColors.border),
            ),
            child: const Icon(Icons.local_cafe_outlined, color: LycoColors.ink, size: 44),
          ),
          const SizedBox(height: 16),
          Text(
            (s?.addressName.isEmpty ?? true) ? 'Lyco Coffee and Place' : s!.addressName,
            textAlign: TextAlign.center,
            style: const TextStyle(color: LycoColors.ink, fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            (s?.promoTitle.isNotEmpty ?? false) ? s!.promoTitle : 'Ngopi lebih nikmat hari ini.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: LycoColors.muted, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _promo(SiteSettings s) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('PROMO',
              style: TextStyle(
                  color: LycoColors.warm, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.4)),
          const SizedBox(height: 6),
          Text(s.promoTitle,
              style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
          if (s.promoSubtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(s.promoSubtitle, style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
          ],
        ],
      ),
    );
  }

  Widget _info(SiteSettings? s) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      child: Column(
        children: [
          _row(Icons.location_on_outlined, 'Alamat',
              s == null || s.addressLines.isEmpty ? 'Lihat di situs Lyco' : s.addressLines),
          const Divider(color: LycoColors.borderSoft, height: 24),
          _row(Icons.access_time_outlined, 'Jam buka', _hours(s)),
          const Divider(color: LycoColors.borderSoft, height: 24),
          _row(Icons.phone_outlined, 'Kontak',
              s == null || s.phoneDisplay.isEmpty ? '-' : s.phoneDisplay),
        ],
      ),
    );
  }

  String _hours(SiteSettings? s) {
    if (s == null) return '-';
    final parts = <String>[];
    if (s.hoursWeekdayLabel.isNotEmpty || s.hoursWeekdayTime.isNotEmpty) {
      parts.add('${s.hoursWeekdayLabel} ${s.hoursWeekdayTime}'.trim());
    }
    if (s.hoursWeekendLabel.isNotEmpty || s.hoursWeekendTime.isNotEmpty) {
      parts.add('${s.hoursWeekendLabel} ${s.hoursWeekendTime}'.trim());
    }
    return parts.isEmpty ? 'Setiap hari' : parts.join(' • ');
  }

  Widget _row(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: LycoColors.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LycoColors.borderSoft),
          ),
          child: Icon(icon, color: LycoColors.ink, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: LycoColors.muted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(value,
                  style: const TextStyle(
                      color: LycoColors.ink, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
