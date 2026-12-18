import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Sesi pelanggan (nama + WA + id sesi), tersimpan di HP.
class Session {
  Session._(this.prefs);
  final SharedPreferences prefs;

  static const _name = 'lyco:name';
  static const _phone = 'lyco:phone';
  static const _sid = 'lyco:session';

  static Future<Session> load() async => Session._(await SharedPreferences.getInstance());

  String get name => prefs.getString(_name) ?? '';
  String get phone => prefs.getString(_phone) ?? '';
  bool get loggedIn => name.trim().isNotEmpty && phone.trim().isNotEmpty;

  String sessionId() {
    var s = prefs.getString(_sid);
    if (s == null || s.isEmpty) {
      final r = Random();
      s = 'm-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${r.nextInt(1 << 32).toRadixString(36)}';
      prefs.setString(_sid, s);
    }
    return s;
  }

  Future<void> save(String name, String phone) async {
    await prefs.setString(_name, name.trim());
    await prefs.setString(_phone, normalizePhone(phone));
  }

  Future<void> clear() async {
    await prefs.remove(_name);
    await prefs.remove(_phone);
  }

  /// 08… → 62…, validasi panjang 9–15 digit.
  static String normalizePhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('0')) d = '62${d.substring(1)}';
    if (d.startsWith('8')) d = '62$d';
    return d;
  }

  static bool validPhone(String raw) {
    final d = normalizePhone(raw);
    return d.length >= 9 && d.length <= 15;
  }
}
