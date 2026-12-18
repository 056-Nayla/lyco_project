import 'package:flutter/material.dart';

import '../session.dart';
import '../theme.dart';

/// Layar awal ala "Mulai Pesanan": Nama + No. WA lalu Lanjutkan. Tema abu-hitam.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.session, required this.onDone, this.onBack});
  final Session session;
  final VoidCallback onDone;
  final VoidCallback? onBack;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.text = widget.session.name;
    _phone.text = widget.session.phone;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Nama wajib diisi.');
      return;
    }
    if (!Session.validPhone(_phone.text)) {
      setState(() => _error = 'No. WA tidak valid (cth. 088989834160).');
      return;
    }
    await widget.session.save(_name.text, _phone.text);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LycoColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.onBack != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back, size: 16, color: LycoColors.muted),
                  label: const Text('Kembali',
                      style: TextStyle(color: LycoColors.muted, fontWeight: FontWeight.w700)),
                ),
              ),
            const Text(
              'LYCO COFFEE AND PLACE',
              style: TextStyle(
                  color: LycoColors.muted, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1.2),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mulai Pesanan',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: LycoColors.ink),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masukkan nama dan nomor WhatsApp untuk memesan.',
              style: TextStyle(color: LycoColors.muted, fontSize: 15),
            ),
            const SizedBox(height: 16),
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
                  Text('Pesan cepat dari outlet aktif.',
                      style: TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w700, fontSize: 15)),
                  SizedBox(height: 4),
                  Text(
                    'Nomor WhatsApp dipakai untuk status pesanan dan notif.',
                    style: TextStyle(color: LycoColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: LycoColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LycoColors.borderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama kamu',
                      style: TextStyle(color: LycoColors.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(color: LycoColors.ink),
                    decoration: lycoField('cth. Nayla'),
                  ),
                  const SizedBox(height: 12),
                  const Text('Nomor WhatsApp',
                      style: TextStyle(color: LycoColors.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: LycoColors.ink),
                    decoration: lycoField('08xxxxxxxxxx'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: LycoColors.danger, fontSize: 13)),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: lycoPrimaryBtn().copyWith(
                        textStyle: WidgetStateProperty.all(
                            const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      child: const Text('Lanjutkan'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF262C3D), Color(0xFF12151D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: LycoColors.border),
              ),
              padding: const EdgeInsets.all(20),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('LYCO MEMBER',
                      style: TextStyle(
                          color: LycoColors.warm, letterSpacing: 2, fontSize: 12, fontWeight: FontWeight.w700)),
                  SizedBox(height: 8),
                  Text(
                    'Satu kartu, poin & diskon di outlet Lyco.',
                    style: TextStyle(color: LycoColors.ink, fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Pesananmu juga dapat poin. Login pakai nomor WA yang sama.',
                    style: TextStyle(color: LycoColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
