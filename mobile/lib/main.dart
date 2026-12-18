import 'package:flutter/material.dart';

import 'cart.dart';
import 'screens/about_screen.dart';
import 'screens/akun_screen.dart';
import 'screens/berita_screen.dart';
import 'screens/login_screen.dart';
import 'screens/pesan_screen.dart';
import 'screens/pesanan_screen.dart';
import 'session.dart';
import 'theme.dart';

void main() => runApp(const LycoApp());

class LycoApp extends StatelessWidget {
  const LycoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lyco Coffee and Place',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: LycoColors.bg,
        cardTheme: lycoCardTheme(),
        colorScheme: const ColorScheme.dark(
          primary: Colors.white,
          surface: LycoColors.surface,
          onSurface: LycoColors.ink,
        ),
      ),
      home: const Gate(),
    );
  }
}

/// Gerbang login: belum login → LoginScreen, sudah → Shell.
class Gate extends StatefulWidget {
  const Gate({super.key});

  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  Session? _session;
  bool _entered = false; // sudah menekan "Masuk ke Lyco"?

  @override
  void initState() {
    super.initState();
    Session.load().then((s) => setState(() => _session = s));
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    if (s == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: Colors.white)));
    }
    if (s.loggedIn) {
      return Shell(session: s);
    }
    if (!_entered) {
      return AboutScreen(onEnter: () => setState(() => _entered = true));
    }
    return LoginScreen(
      session: s,
      onDone: () => setState(() {}),
      onBack: () => setState(() => _entered = false),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.session});
  final Session session;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 3; // mulai di Pesan seperti referensi
  int _orderTick = 0;
  late final Cart cart = Cart();

  @override
  Widget build(BuildContext context) {
    if (!widget.session.loggedIn) {
      return LoginScreen(session: widget.session, onDone: () => setState(() {}));
    }
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          BeritaScreen(onShop: () => setState(() => _tab = 3)),
          PesananScreen(session: widget.session, onLogout: () => setState(() {}), refreshTick: _orderTick),
          AkunScreen(session: widget.session, onLogout: () => setState(() {})),
          PesanScreen(
            session: widget.session,
            cart: cart,
            onOrdered: () => setState(() {
              _tab = 1;
              _orderTick++;
            }),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: LycoColors.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: LycoColors.borderSoft),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 16, offset: Offset(0, 4))],
          ),
          child: Row(
            children: [
              _item(0, Icons.newspaper_outlined, 'Berita'),
              _item(1, Icons.inventory_2_outlined, 'Pesanan'),
              _item(2, Icons.settings_outlined, 'Akun'),
              _item(3, Icons.shopping_bag_outlined, 'Pesan', highlight: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData icon, String label, {bool highlight = false}) {
    final active = _tab == i;
    final bg = highlight
        ? LycoColors.accent
        : active
        ? LycoColors.surface2
        : Colors.transparent;
    final fg = (highlight || active) ? (highlight ? LycoColors.accentInk : LycoColors.ink) : LycoColors.muted;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(22)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
