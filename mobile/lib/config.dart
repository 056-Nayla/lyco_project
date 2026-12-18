// Konfigurasi base URL backend + web Lyco.
// Ganti dengan --dart-define saat run/build, cth:
//   flutter run -d chrome --dart-define=API_BASE=http://192.168.1.5:3001 --dart-define=WEB_BASE=http://192.168.1.5:5173
// Bawaan = IP WiFi laptop saat ini (untuk HP fisik satu jaringan).
const String _apiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'http://192.168.100.40:3001',
);
const String _webBase = String.fromEnvironment(
  'WEB_BASE',
  defaultValue: 'http://192.168.100.40:5173',
);

class Config {
  static String get apiBase => _apiBase;
  static String get webBase => _webBase;

  /// Titik outlet Lyco (Jl. Syamsul Arifin, Polagan, Sampang) untuk peta.
  static const double outletLat = -7.2026;
  static const double outletLng = 113.2452;

  /// Ubah path image DB menjadi URL penuh yang bisa dibuka HP/browser.
  static String resolveImage(String src) {
    final s = src.trim();
    if (s.isEmpty) return s;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('/uploads/')) return '$apiBase$s';
    return '$webBase$s';
  }
}
