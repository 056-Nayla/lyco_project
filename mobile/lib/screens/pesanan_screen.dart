import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';

/// Tab Pesanan: sapaan + tabs Aktif/Riwayat + kartu expandable. Tema abu-hitam.
class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key, required this.session, required this.onLogout, this.refreshTick = 0});
  final Session session;
  final VoidCallback onLogout;
  final int refreshTick;

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen> {
  late Future<List<Order>> _future = _load();
  int _tab = 0; // 0 aktif, 1 riwayat, 2 ringkasan
  final _open = <int>{};

  Future<List<Order>> _load() => LycoApi.myOrders(widget.session.sessionId());

  void _refresh() {
    setState(() {
      _future = _load();
    });
  }

  @override
  void didUpdateWidget(covariant PesananScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick) _refresh();
  }

  String _fmt(String iso) {
    try {
      final d = DateTime.parse('${iso.replaceFirst(' ', 'T')}Z').toLocal();
      const mon = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      return '${d.day} ${mon[d.month - 1]}, $hh.$mm';
    } catch (_) {
      return iso;
    }
  }

  String _statusId(String s) => switch (s) {
    'baru' => 'Baru',
    'diproses' => 'Diproses',
    'selesai' => 'Selesai',
    'batal' => 'Batal',
    _ => s,
  };

  Color _statusColor(String s) => switch (s) {
    'baru' => LycoColors.warm,
    'diproses' => const Color(0xFF7DD3FC),
    'selesai' => LycoColors.ok,
    'batal' => LycoColors.danger,
    _ => LycoColors.muted,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LycoColors.bg,
      body: SafeArea(
        child: FutureBuilder<List<Order>>(
          future: _future,
          builder: (context, snap) {
            final orders = snap.data ?? [];
            final active = orders.where((o) => o.active).toList();
            final done = orders.where((o) => !o.active).toList();
            final shown = _tab == 0 ? active : done;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                          const Text('Selamat datang',
                              style: TextStyle(color: LycoColors.muted, fontSize: 13)),
                          Text(widget.session.name,
                              style: const TextStyle(
                                  color: LycoColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
                          Text('+${widget.session.phone}',
                              style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        await widget.session.clear();
                        widget.onLogout();
                      },
                      style: lycoOutlineBtn().copyWith(
                        padding: WidgetStateProperty.all(
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                        textStyle: WidgetStateProperty.all(
                            const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.logout_outlined, size: 14),
                          SizedBox(width: 4),
                          Text('Keluar'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Pesananmu',
                    style: TextStyle(color: LycoColors.ink, fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Pantau yang sedang berjalan, buka kembali yang sudah selesai.',
                    style: TextStyle(color: LycoColors.muted, fontSize: 14)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (snap.connectionState == ConnectionState.waiting)
                      const Text('Memuat…', style: TextStyle(color: LycoColors.muted, fontSize: 13))
                    else
                      Text(
                        _tab == 0
                            ? (active.isEmpty
                                ? 'Tidak ada pesanan berjalan'
                                : '${active.length} pesanan berjalan')
                            : (done.isEmpty ? 'Belum ada riwayat' : '${done.length} pesanan terakhir'),
                        style: const TextStyle(color: LycoColors.muted, fontSize: 13),
                      ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh, size: 16, color: LycoColors.ink),
                      label: const Text('Perbarui',
                          style: TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _tabBtn(0, 'Aktif'),
                    _tabBtn(1, 'Riwayat'),
                    _tabBtn(2, 'Ringkasan'),
                  ],
                ),
                const SizedBox(height: 12),
                if (snap.hasError)
                  Text('${snap.error}', style: const TextStyle(color: LycoColors.danger, fontSize: 13))
                else if (_tab == 2)
                  _ringkasan(orders)
                else if (shown.isEmpty)
                  _empty()
                else
                  ...[for (final o in shown) ...[_orderCard(context, o), const SizedBox(height: 10)]],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tabBtn(int i, String label) {
    final on = _tab == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = i),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: on ? Colors.white : Colors.transparent, width: 2.5)),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: on ? LycoColors.ink : LycoColors.muted,
                  fontWeight: FontWeight.w800,
                  fontSize: 15)),
        ),
      ),
    );
  }

  Widget _ringkasan(List<Order> orders) {
    final done = orders.where((o) => o.status == 'selesai').toList();
    final omzet = done.fold<int>(0, (a, o) => a + o.total);
    final counts = <String, int>{};
    for (final o in orders) {
      counts[o.status] = (counts[o.status] ?? 0) + 1;
    }
    return _card([
      const Text('Ringkasan',
          style: TextStyle(color: LycoColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('${orders.length} total pesanan dari perangkat ini.',
          style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
      const Divider(color: LycoColors.borderSoft, height: 24),
      _row('Selesai', '${done.length} pesanan'),
      _row('Total belanja (selesai)', rupiah(omzet), bold: true),
      if ((counts['baru'] ?? 0) > 0) _row('Menunggu diproses', '${counts['baru']}'),
      if ((counts['diproses'] ?? 0) > 0) _row('Sedang diproses', '${counts['diproses']}'),
      if ((counts['batal'] ?? 0) > 0) _row('Dibatalkan', '${counts['batal']}'),
    ]);
  }

  Widget _empty() => _card([
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: LycoColors.surface2, borderRadius: BorderRadius.circular(16)),
      child: const Icon(Icons.shopping_bag_outlined, color: LycoColors.muted, size: 30),
    ),
    const SizedBox(height: 12),
    Text(_tab == 0 ? 'Belum ada pesanan aktif' : 'Belum ada riwayat',
        style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 16)),
    const SizedBox(height: 4),
    const Text('Yuk pesan menu favoritmu di Lyco.',
        style: TextStyle(color: LycoColors.muted, fontSize: 13)),
  ], centered: true);

  String _orderTypeLabel(String t) => switch (t) {
    'dinein' => 'Makan di Tempat',
    'delivery' => 'Delivery',
    _ => 'Bawa Pulang',
  };

  String _payLabel(String p) => p == 'cashier' ? 'Kasir' : 'QRIS';

  String _orderPlaceLine(Order o) => switch (o.orderType) {
    'dinein' => o.tableNo.isEmpty ? 'Makan di Tempat' : 'Meja ${o.tableNo}',
    'delivery' => 'Diantar ke alamat',
    _ => 'Bawa Pulang',
  };

  Future<void> _openGps(BuildContext context, double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak bisa membuka Google Maps.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak bisa membuka Google Maps.')));
      }
    }
  }

  Widget _orderCard(BuildContext context, Order o) {
    final open = _open.contains(o.id);
    final subtotal = o.items.fold<int>(0, (a, it) => a + it.price * it.qty);
    final sc = _statusColor(o.status);
    return _card([
      Row(
        children: [
          Expanded(
            child: Text(o.code,
                style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: sc.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: sc.withValues(alpha: 0.4)),
            ),
            child: Text(_statusId(o.status),
                style: TextStyle(color: sc, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(rupiah(o.total),
          style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 2),
      Text('${_orderTypeLabel(o.orderType)} • ${_orderPlaceLine(o)} • ${_payLabel(o.payment)}',
          style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
      if (o.orderType == 'delivery' && o.address.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, color: LycoColors.muted, size: 13),
              const SizedBox(width: 4),
              Expanded(
                child: Text(o.address,
                    style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
              ),
            ],
          ),
        ),
      if (o.orderType == 'delivery' && o.lat != null && o.lng != null)
        GestureDetector(
          onTap: () => _openGps(context, o.lat!, o.lng!),
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${o.lat!.toStringAsFixed(6)}, ${o.lng!.toStringAsFixed(6)}  •  Lihat titik di Maps',
              style: const TextStyle(
                  color: LycoColors.ok, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      Text(_fmt(o.createdAt), style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
      if (open) ...[
        const Divider(color: LycoColors.borderSoft, height: 24),
        if (o.orderType == 'delivery' && o.lat != null && o.lng != null) ...[
          GestureDetector(
            onTap: () => _openGps(context, o.lat!, o.lng!),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(o.lat!, o.lng!),
                    initialZoom: 16,
                    interactionOptions:
                        const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.lyco.lyco_mobile',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(o.lat!, o.lng!),
                          width: 44,
                          height: 44,
                          child: const Icon(Icons.location_on,
                              color: Colors.redAccent, size: 36),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        for (final it in o.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                    child: Text('${it.qty}x ${it.name}',
                        style: const TextStyle(color: LycoColors.ink, fontSize: 14))),
                Text(rupiah(it.qty * it.price),
                    style: const TextStyle(
                        color: LycoColors.ink, fontWeight: FontWeight.w600, fontSize: 14)),
              ],
            ),
          ),
        const Divider(color: LycoColors.borderSoft, height: 24),
        _row('Subtotal', rupiah(subtotal)),
        _row('Total', rupiah(o.total), bold: true),
        _row('Pembayaran', 'QRIS'),
      ],
    ], onTap: () => setState(() => open ? _open.remove(o.id) : _open.add(o.id)));
  }

  Widget _card(List<Widget> children, {VoidCallback? onTap, bool centered = false}) {
    final body = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: children,
      ),
    );
    final card = Container(
      decoration: BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      child: body,
    );
    if (onTap == null) return card;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(20), child: card);
  }

  Widget _row(String l, String v, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l,
            style: TextStyle(
                color: bold ? LycoColors.ink : LycoColors.muted,
                fontSize: 14,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w400)),
        Text(v,
            style: TextStyle(
                color: LycoColors.ink, fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w400)),
      ],
    ),
  );
}
