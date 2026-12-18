import 'package:flutter/material.dart';

/// Tema abu-hitam mengikuti web Lyco.
/// lyco-950 #12151D (bg), lyco-900 #1E2330, lyco-800 #262C3D, aksen putih.
class LycoColors {
  static const bg = Color(0xFF12151D);
  static const surface = Color(0xFF1E2330);
  static const surface2 = Color(0xFF262C3D);
  static const border = Color(0x33FFFFFF); // putih 20%
  static const borderSoft = Color(0x1FFFFFFF); // putih ~12%
  static const ink = Colors.white;
  static const muted = Color(0xFF9AA3BD);
  static const accent = Colors.white; // CTA utama ala web Lyco
  static const accentInk = Color(0xFF12151D);
  static const warm = Color(0xFFE8A15C); // aksen hemat: badge/harga
  static const ok = Color(0xFF34D399);
  static const danger = Color(0xFFF87171);
}

String rupiah(num n) {
  final s = n.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final rev = s.length - i;
    buf.write(s[i]);
    if (rev > 1 && rev % 3 == 1) buf.write('.');
  }
  return 'Rp$buf';
}

InputDecoration lycoField(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: Color(0xFF6B7690)),
  filled: true,
  fillColor: LycoColors.surface2,
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: LycoColors.borderSoft),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Colors.white, width: 1.2),
  ),
);

CardThemeData lycoCardTheme() => const CardThemeData(
  color: LycoColors.surface,
  elevation: 0,
  margin: EdgeInsets.zero,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(20)),
    side: BorderSide(color: LycoColors.borderSoft),
  ),
);

/// Tombol utama ala web Lyco: pil putih, teks gelap.
ButtonStyle lycoPrimaryBtn() => ElevatedButton.styleFrom(
  backgroundColor: LycoColors.accent,
  foregroundColor: LycoColors.accentInk,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
  textStyle: const TextStyle(fontWeight: FontWeight.w700),
);

/// Tombol sekunder: outline putih.
ButtonStyle lycoOutlineBtn() => OutlinedButton.styleFrom(
  foregroundColor: LycoColors.ink,
  side: const BorderSide(color: LycoColors.border),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
);
