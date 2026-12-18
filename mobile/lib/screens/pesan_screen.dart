import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../cart.dart';
import '../config.dart';
import '../session.dart';
import '../theme.dart';

/// Mini peta OSM (pratinjau non-interaktif, ketuk untuk buka Google Maps).
Widget lycoMiniMap({required double lat, required double lng, required VoidCallback onTap}) {
  return GestureDetector(
    onTap: onTap,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 170,
        width: double.infinity,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(lat, lng),
            initialZoom: 16,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.lyco.lyco_mobile',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(lat, lng),
                  width: 44,
                  height: 44,
                  child: const Icon(Icons.location_on, color: Colors.redAccent, size: 36),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Alur Pesan ala aplikasi delivery: outlet → cari/kategori → menu → checkout.
/// Menu & kategori diambil dari backend yang sama dengan web Lyco.
class PesanScreen extends StatefulWidget {
  const PesanScreen({super.key, required this.session, required this.cart, required this.onOrdered});
  final Session session;
  final Cart cart;
  final VoidCallback onOrdered;

  @override
  State<PesanScreen> createState() => _PesanScreenState();
}

class _PesanScreenState extends State<PesanScreen> {
  static const _pageSize = 20;

  late final Future<_PesanMeta> _metaFuture = _loadMeta();

  /// Produk tampil per halaman (server-side), diakumulasi saat scroll.
  final List<Product> _items = [];

  /// Cache semua produk yang pernah dimuat (untuk total/checkout keranjang).
  final Map<int, Product> _cache = {};
  final ScrollController _scroll = ScrollController();
  final TextEditingController _searchCtl = TextEditingController();
  Timer? _debounce;

  String _query = '';
  String _cat = 'Semua';
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String? _moreError;

  bool get _hasMore => _items.length < _total;

  static Future<_PesanMeta> _loadMeta() async {
    final results = await Future.wait([
      LycoApi.settings(),
      LycoApi.tables(),
      LycoApi.categories(),
    ]);
    return _PesanMeta(
      results[0] as SiteSettings,
      results[1] as List<TableInfo>,
      results[2] as List<String>,
    );
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _fetch(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchCtl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _loading || _loadingMore || !_hasMore) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 600) {
      _fetch();
    }
  }

  /// Ambil satu halaman dari server. `reset` = mulai dari offset 0.
  Future<void> _fetch({bool reset = false}) async {
    if (_loadingMore) return;
    if (!reset && !_loading && !_hasMore && _total != 0) return;
    setState(() {
      if (reset || _items.isEmpty) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
        _moreError = null;
      }
    });
    try {
      final page = await LycoApi.productsPage(
        category: _cat == 'Semua' ? null : _cat,
        search: _query.isEmpty ? null : _query,
        limit: _pageSize,
        offset: reset ? 0 : _items.length,
      );
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        final seen = _items.map((e) => e.id).toSet();
        for (final p in page.items) {
          _cache[p.id] = p;
          if (seen.add(p.id)) _items.add(p);
        }
        _total = page.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset || _items.isEmpty) {
          _error = '$e';
        } else {
          _moreError = '$e';
        }
      });
    }
  }

  /// Search jalan di server (debounce 450ms biar tidak spam request).
  void _onSearchChanged(String v) {
    _debounce?.cancel();
    final value = v.trim();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (value == _query) return;
      setState(() => _query = value);
      _fetch(reset: true);
    });
  }

  void _onCat(String c) {
    if (c == _cat) return;
    setState(() => _cat = c);
    _fetch(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LycoColors.bg,
      body: SafeArea(
        child: FutureBuilder<_PesanMeta>(
          future: _metaFuture,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: Colors.white));
            }
            if (snap.hasError || snap.data == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat menu.\n${snap.error ?? ''}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: LycoColors.muted),
                  ),
                ),
              );
            }
            return _body(context, snap.data!);
          },
        ),
      ),
    );
  }

  /// Urutan kategori: kanonis dari backend, kategori sisa ikut di belakang.
  List<String> _orderedCats(_PesanMeta m) {
    final ordered = <String>[...m.categories];
    for (final p in _cache.values) {
      if (!ordered.contains(p.category)) ordered.add(p.category);
    }
    return ['Semua', ...ordered];
  }

  Widget _body(BuildContext context, _PesanMeta m) {
    return ListenableBuilder(
      listenable: widget.cart,
      builder: (context, _) {
        final cats = _orderedCats(m);

        // Kelompokkan item yang sudah termuat per kategori (urutan kanonis).
        final byCat = <String, List<Product>>{};
        if (_cat == 'Semua') {
          for (final c in cats.skip(1)) {
            final items = _items.where((p) => p.category == c).toList();
            if (items.isNotEmpty) byCat[c] = items;
          }
        } else {
          if (_items.isNotEmpty) byCat[_cat] = List.of(_items);
        }
        final featured = (_cat == 'Semua' && _query.isEmpty)
            ? _items.where((p) => p.featured).toList()
            : <Product>[];
        final catalog = _cache.values.toList();

        final hasCart = widget.cart.isNotEmpty;
        return Stack(
          children: [
            RefreshIndicator(
              color: Colors.white,
              backgroundColor: LycoColors.surface2,
              onRefresh: () => _fetch(reset: true),
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 16, 16, hasCart ? 110 : 24),
                children: [
                  _header(m.settings),
                  const SizedBox(height: 14),
                  _outletCard(m.settings),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchCtl,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(color: LycoColors.ink),
                    decoration: lycoField('Cari menu, kategori, atau deskripsi...').copyWith(
                      prefixIcon: const Icon(Icons.search, color: LycoColors.muted),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: cats.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => _catChip(cats[i]),
                    ),
                  ),
                  if (_loading) ...[
                    const SizedBox(height: 48),
                    const Center(child: CircularProgressIndicator(color: Colors.white)),
                  ] else if (_error != null) ...[
                    const SizedBox(height: 24),
                    Center(
                      child: Column(
                        children: [
                          Text('Gagal memuat menu.\n$_error',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: LycoColors.muted)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => _fetch(reset: true),
                            style: lycoPrimaryBtn(),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    Text(
                      _total == 0
                          ? 'Belum ada menu'
                          : 'Menampilkan ${_items.length} dari $_total menu',
                      style: const TextStyle(color: LycoColors.muted, fontSize: 13),
                    ),
                    if (featured.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _sectionTitle('REKOMENDASI UNTUKMU', '${featured.length}'),
                      const SizedBox(height: 10),
                      for (final p in featured) ...[_productRow(p), const SizedBox(height: 10)],
                    ],
                    for (final e in byCat.entries) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(e.key.toUpperCase(), '${e.value.length}'),
                      const SizedBox(height: 10),
                      for (final p in e.value) ...[_productRow(p), const SizedBox(height: 10)],
                    ],
                    if (_items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text('Menu tidak ditemukan.',
                              style: TextStyle(color: LycoColors.muted)),
                        ),
                      ),
                    if (_moreError != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: TextButton.icon(
                            onPressed: _fetch,
                            icon: const Icon(Icons.refresh, color: LycoColors.ink, size: 16),
                            label: Text('Gagal memuat lanjutan: $_moreError',
                                style: const TextStyle(color: LycoColors.ink)),
                          ),
                        ),
                      ),
                    if (_loadingMore)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator(color: Colors.white)),
                      ),
                    if (!_hasMore && _items.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text('— Semua menu sudah tampil —',
                              style: TextStyle(color: LycoColors.muted, fontSize: 12)),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (hasCart) _cartBar(context, m, catalog),
          ],
        );
      },
    );
  }

  Widget _header(SiteSettings s) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('LYCO COFFEE AND PLACE',
                  style: TextStyle(
                      color: LycoColors.muted, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 1.4)),
              const SizedBox(height: 4),
              const Text('Pesan Sekarang',
                  style: TextStyle(color: LycoColors.ink, fontSize: 28, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _helpDialog(context, s),
          style: IconButton.styleFrom(
            backgroundColor: LycoColors.surface2,
            side: const BorderSide(color: LycoColors.borderSoft),
          ),
          icon: const Icon(Icons.chat_bubble_outline, color: LycoColors.ink, size: 20),
          tooltip: 'Chat admin',
        ),
      ],
    );
  }

  void _helpDialog(BuildContext context, SiteSettings s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: LycoColors.surface,
        title: const Text('Butuh bantuan?', style: TextStyle(color: LycoColors.ink)),
        content: Text(
          'Hubungi admin Lyco di ${s.phoneDisplay.isEmpty ? 'nomor yang tertera di situs' : s.phoneDisplay}.',
          style: const TextStyle(color: LycoColors.muted),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }

  /// Buka tautan Google Maps outlet (sama seperti tombol web).
  Future<void> _openMaps(BuildContext context, String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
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

  Widget _outletCard(SiteSettings s) {
    final hours = [
      '${s.hoursWeekdayLabel} ${s.hoursWeekdayTime}'.trim(),
      '${s.hoursWeekendLabel} ${s.hoursWeekendTime}'.trim(),
    ].where((e) => e.isNotEmpty).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.addressName.isEmpty ? 'Lyco Coffee and Place' : s.addressName,
                  style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: LycoColors.ok.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: LycoColors.ok.withValues(alpha: 0.4)),
                ),
                child: const Text('Buka',
                    style: TextStyle(color: LycoColors.ok, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            hours.isEmpty ? 'Dine-in • Takeaway • Delivery' : hours.join('  •  '),
            style: const TextStyle(color: LycoColors.muted, fontSize: 12),
          ),
          if (s.addressLines.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, color: LycoColors.muted, size: 14),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(s.addressLines,
                      style: const TextStyle(color: LycoColors.muted, fontSize: 12)),
                ),
              ],
            ),
          ],
          if (s.mapsUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            lycoMiniMap(
              lat: Config.outletLat,
              lng: Config.outletLng,
              onTap: () => _openMaps(context, s.mapsUrl),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openMaps(context, s.mapsUrl),
                style: lycoOutlineBtn(),
                icon: const Icon(Icons.map_outlined, size: 16),
                label: const Text('Lihat Lokasi di Google Maps'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _catChip(String c) {
    final on = _cat == c;
    return GestureDetector(
      onTap: () => _onCat(c),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: on ? LycoColors.accent : LycoColors.surface2,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: on ? Colors.white : LycoColors.borderSoft),
        ),
        child: Text(c,
            style: TextStyle(
                color: on ? LycoColors.accentInk : LycoColors.muted,
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      ),
    );
  }

  Widget _sectionTitle(String title, String count) {
    return Row(
      children: [
        Text(title,
            style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 0.6)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
          decoration: BoxDecoration(
            color: LycoColors.surface2,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: LycoColors.borderSoft),
          ),
          child: Text(count, style: const TextStyle(color: LycoColors.muted, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _productRow(Product p) {
    final qty = widget.cart.qtyOf(p.id);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LycoColors.borderSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: _menuImage(p.image),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.featured)
                  const Text('REKOMENDASI',
                      style: TextStyle(
                          color: LycoColors.warm, fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: 1)),
                Text(p.name,
                    style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                if (p.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(p.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: LycoColors.muted, fontSize: 12)),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(rupiah(p.price),
                          style: const TextStyle(
                              color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                    _trailing(p, qty),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Gambar menu: /menu/* di-bundle ke APK (offline, sama seperti web),
  /// selain itu (/uploads/, http) diambil dari server.
  Widget _menuImage(String src) {
    if (src.startsWith('/menu/')) {
      return Image.asset(
        'assets$src',
        width: 76,
        height: 76,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _menuFallback(),
      );
    }
    return Image.network(
      Config.resolveImage(src),
      width: 76,
      height: 76,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _menuFallback(),
    );
  }

  Widget _menuFallback() => Container(
        width: 76,
        height: 76,
        color: LycoColors.surface2,
        child: const Icon(Icons.local_cafe_outlined, color: LycoColors.muted),
      );

  Widget _trailing(Product p, int qty) {
    if (qty == 0) {
      return SizedBox(
        height: 36,
        child: ElevatedButton(
          onPressed: () => widget.cart.setQty(p.id, 1),
          style: lycoPrimaryBtn().copyWith(
            padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 18)),
            textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          child: const Text('Tambah'),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: LycoColors.surface2,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: LycoColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _qtyBtn(Icons.remove, () => widget.cart.setQty(p.id, qty - 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text('$qty',
                style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          _qtyBtn(Icons.add, () => widget.cart.setQty(p.id, qty + 1)),
        ],
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(28),
    child: Container(
      padding: const EdgeInsets.all(7),
      decoration: const BoxDecoration(color: LycoColors.accent, shape: BoxShape.circle),
      child: Icon(icon, size: 15, color: LycoColors.accentInk),
    ),
  );

  /// Bar keranjang sticky ala aplikasi delivery.
  Widget _cartBar(BuildContext context, _PesanMeta m, List<Product> catalog) {
    final total = widget.cart.total(catalog);
    return Positioned(
      left: 16,
      right: 16,
      bottom: 12,
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: () => _openCheckout(context, m, catalog),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: LycoColors.accent,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 6))],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: LycoColors.accentInk,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Text('${widget.cart.count} item',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(rupiah(total),
                      style: const TextStyle(
                          color: LycoColors.accentInk, fontWeight: FontWeight.w800, fontSize: 17)),
                ),
                const Text('Checkout',
                    style: TextStyle(color: LycoColors.accentInk, fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward, color: LycoColors.accentInk, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCheckout(BuildContext context, _PesanMeta m, List<Product> catalog) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CheckoutSheet(
          session: widget.session,
          cart: widget.cart,
          data: _PesanData(catalog, m.settings, m.tables, m.categories)),
    );
    if (ok == true) widget.onOrdered();
  }
}

/// Bottom-sheet checkout: meja → catatan → ringkasan → buat pesanan.
class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet({required this.session, required this.cart, required this.data});
  final Session session;
  final Cart cart;
  final _PesanData data;

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  String _type = 'takeaway'; // dinein | takeaway | delivery
  String _table = '';
  final _addressCtl = TextEditingController();
  final _noteCtl = TextEditingController();
  double? _lat;
  double? _lng;
  bool _sending = false;
  bool _locating = false;

  @override
  void dispose() {
    _addressCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  static const _types = [
    ('dinein', 'Makan di Tempat', Icons.restaurant_outlined),
    ('takeaway', 'Bawa Pulang', Icons.takeout_dining_outlined),
    ('delivery', 'Diantar', Icons.delivery_dining_outlined),
  ];

  static const _payments = [
    ('qris', 'QRIS', Icons.qr_code_2_outlined),
    ('cashier', 'Kasir', Icons.point_of_sale_outlined),
  ];

  String _payment = 'qris';

  /// Ambil titik GPS pembeli untuk alamat delivery.
  Future<void> _useGps() async {
    setState(() => _locating = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw 'GPS mati. Nyalakan lokasi di HP dulu.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) throw 'Izin lokasi ditolak.';
      if (perm == LocationPermission.deniedForever) {
        throw 'Izin lokasi ditolak permanen. Aktifkan di Pengaturan HP.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
      });
      messenger.showSnackBar(const SnackBar(content: Text('Titik GPS terkunci.')));
    } catch (e) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _openGpsMaps() {
    if (_lat == null || _lng == null) return;
    launchUrl(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$_lat,$_lng'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final items = d.products.where((p) => widget.cart.qtyOf(p.id) > 0).toList();
    final total = widget.cart.total(d.products);
    final activeTables = d.tables.where((t) => t.active).toList();
    return Container(
      decoration: const BoxDecoration(
        color: LycoColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: LycoColors.borderSoft)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(color: LycoColors.border, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Checkout', style: TextStyle(color: LycoColors.ink, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${widget.session.name} • +${widget.session.phone}',
                  style: const TextStyle(color: LycoColors.muted, fontSize: 13)),
              const SizedBox(height: 14),
              const Text('Tipe Pesanan', style: TextStyle(color: LycoColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (v, label, icon) in _types)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _typeChip(v, label, icon),
                      ),
                    ),
                ],
              ),
              if (_type == 'dinein') ...[
                const SizedBox(height: 14),
                const Text('Pilih Meja', style: TextStyle(color: LycoColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in activeTables)
                      _mejaChip(
                        t.name.isEmpty ? 'Meja ${t.code}' : '${t.code} • ${t.name}',
                        _table == t.code,
                        () => setState(() => _table = t.code),
                      ),
                  ],
                ),
              ],
              if (_type == 'delivery') ...[
                const SizedBox(height: 14),
                const Text('Alamat Antar', style: TextStyle(color: LycoColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                const Text('Kurir antar ke alamat + titik GPS ini.',
                    style: TextStyle(color: LycoColors.muted, fontSize: 12)),
                const SizedBox(height: 8),
                TextField(
                  controller: _addressCtl,
                  style: const TextStyle(color: LycoColors.ink),
                  maxLines: 2,
                  decoration: lycoField('cth. Jl. Mawar No. 10, Sampang'),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _locating ? null : _useGps,
                    style: lycoOutlineBtn(),
                    icon: _locating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: LycoColors.muted),
                          )
                        : const Icon(Icons.my_location_outlined, size: 16),
                    label: Text(_locating
                        ? 'Mengunci GPS...'
                        : _lat == null
                            ? 'Gunakan Titik GPS Saya'
                            : 'Perbarui Titik GPS'),
                  ),
                ),
                if (_lat != null && _lng != null) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: _openGpsMaps,
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, color: LycoColors.ok, size: 14),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${_lat!.toStringAsFixed(6)}, ${_lng!.toStringAsFixed(6)}  •  Lihat di Maps',
                            style: const TextStyle(
                                color: LycoColors.ok, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  lycoMiniMap(lat: _lat!, lng: _lng!, onTap: _openGpsMaps),
                ],
              ],
              const SizedBox(height: 14),
              const Text('Metode Pembayaran', style: TextStyle(color: LycoColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              const Text('QRIS langsung, atau tunjukkan QR transaksi ke kasir.',
                  style: TextStyle(color: LycoColors.muted, fontSize: 12)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (v, label, icon) in _payments)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _payChip(v, label, icon),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Ringkasan', style: TextStyle(color: LycoColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              for (final p in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${widget.cart.qtyOf(p.id)}x ${p.name}',
                            style: const TextStyle(color: LycoColors.ink, fontSize: 13)),
                      ),
                      Text(rupiah(p.price * widget.cart.qtyOf(p.id)),
                          style: const TextStyle(
                              color: LycoColors.ink, fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                ),
              const Divider(color: LycoColors.borderSoft, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                  Text(rupiah(total),
                      style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtl,
                style: const TextStyle(color: LycoColors.ink),
                decoration: lycoField('Catatan (opsional, cth. es sedikit)'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _sending ? null : () => _checkout(context, total),
                  style: lycoPrimaryBtn(),
                  child: Text(_sending ? 'Memproses...' : 'Buat Pesanan • ${rupiah(total)}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _payChip(String value, String label, IconData icon) {
    final on = _payment == value;
    return GestureDetector(
      onTap: () => setState(() => _payment = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: on ? LycoColors.accent : LycoColors.surface2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? Colors.white : LycoColors.borderSoft),
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 20, color: on ? LycoColors.accentInk : LycoColors.muted),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: on ? LycoColors.accentInk : LycoColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _typeChip(String value, String label, IconData icon) {
    final on = _type == value;
    return GestureDetector(
      onTap: () => setState(() => _type = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: on ? LycoColors.accent : LycoColors.surface2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? Colors.white : LycoColors.borderSoft),
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 20, color: on ? LycoColors.accentInk : LycoColors.muted),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: on ? LycoColors.accentInk : LycoColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _mejaChip(String label, bool on, VoidCallback tap) => GestureDetector(
    onTap: tap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: on ? LycoColors.accent : LycoColors.surface2,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: on ? Colors.white : LycoColors.borderSoft),
      ),
      child: Text(label,
          style: TextStyle(
              color: on ? LycoColors.accentInk : LycoColors.muted,
              fontWeight: FontWeight.w700,
              fontSize: 13)),
    ),
  );

  Future<void> _checkout(BuildContext context, int total) async {
    if (widget.cart.isEmpty) return;
    final address = _addressCtl.text.trim();
    if (_type == 'delivery' && address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Isi alamat antar dulu.')));
      return;
    }
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    Order? order;
    try {
      order = await LycoApi.createOrder(
        buyerName: widget.session.name,
        buyerSession: widget.session.sessionId(),
        buyerPhone: widget.session.phone,
        tableNo: _type == 'dinein' ? _table : '',
        note: _noteCtl.text.trim(),
        orderType: _type,
        address: _type == 'delivery' ? address : '',
        lat: _type == 'delivery' ? _lat : null,
        lng: _type == 'delivery' ? _lng : null,
        payment: _payment,
        items: widget.cart.toOrderItems(widget.data.products),
      );
    } catch (e) {
      if (context.mounted) {
        setState(() => _sending = false);
        messenger.showSnackBar(SnackBar(content: Text('$e')));
      }
      return;
    }
    widget.cart.clear();
    if (!context.mounted) return;
    Navigator.pop(context); // tutup sheet
    final paid = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => QrisScreen(order: order!, settings: widget.data.settings, total: total)),
    );
    if (paid == true && context.mounted) {
      Navigator.pop(context, true);
      messenger.showSnackBar(SnackBar(content: Text('Pesanan ${order.code} diterima! Lacak di tab Pesanan.')));
    }
  }
}

/// Layar bayar (QRIS / tunjukkan QR transaksi ke kasir) lalu sukses.
class QrisScreen extends StatelessWidget {
  const QrisScreen({super.key, required this.order, required this.settings, required this.total});
  final Order order;
  final SiteSettings settings;
  final int total;

  @override
  Widget build(BuildContext context) {
    final isCashier = order.payment == 'cashier';
    final qris = Config.resolveImage(settings.qrisImage);
    return Scaffold(
      backgroundColor: LycoColors.bg,
      appBar: AppBar(
        title: Text(isCashier ? 'Bayar di Kasir' : 'Bayar via QRIS',
            style: const TextStyle(color: LycoColors.ink)),
        backgroundColor: LycoColors.bg,
        iconTheme: const IconThemeData(color: LycoColors.ink),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: LycoColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LycoColors.borderSoft),
            ),
            child: Column(
              children: [
                if (isCashier) ...[
                  const Text('Tunjukkan QR ini ke kasir untuk di-scan',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: LycoColors.muted)),
                  const SizedBox(height: 4),
                  Text('Pesanan ${order.code}',
                      style: const TextStyle(
                          color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 18)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: QrImageView(
                      data: 'LYCO:${order.code}:${order.total}',
                      version: QrVersions.auto,
                      size: 220,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Total ${rupiah(order.total)} — bayar tunai di kasir',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: LycoColors.ink, fontWeight: FontWeight.w600)),
                ] else ...[
                  Text('Scan kode di bawah sebesar ${rupiah(order.total)}',
                      textAlign: TextAlign.center, style: const TextStyle(color: LycoColors.muted)),
                  const SizedBox(height: 4),
                  Text('Pesanan ${order.code}',
                      style: const TextStyle(
                          color: LycoColors.ink, fontWeight: FontWeight.w800, fontSize: 18)),
                  const SizedBox(height: 12),
                  if (settings.qrisImage.isEmpty)
                    const Text('QRIS belum dipasang — tunjukkan kode ke kasir.',
                        textAlign: TextAlign.center, style: TextStyle(color: LycoColors.ink))
                  else
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        qris,
                        width: 240,
                        height: 240,
                        errorBuilder: (_, _, _) => const Text(
                            'Gagal memuat QR. Tunjukkan kode ke kasir.',
                            style: TextStyle(color: LycoColors.ink)),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(settings.qrisMerchant,
                      style: const TextStyle(color: LycoColors.ink, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('Bisa scan pakai GoPay, OVO, DANA, atau m-banking.',
                      style: TextStyle(color: LycoColors.muted, fontSize: 12)),
                ],
                if (order.orderType == 'delivery' && order.address.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: LycoColors.surface2,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.delivery_dining_outlined,
                            color: LycoColors.muted, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('Diantar ke: ${order.address}',
                              style: const TextStyle(color: LycoColors.ink, fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                if (!isCashier)
                  const Text('Bisa scan pakai GoPay, OVO, DANA, atau m-banking.',
                      style: TextStyle(color: LycoColors.muted, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: lycoPrimaryBtn(),
              child: Text(isCashier ? 'Selesai' : 'Saya Sudah Bayar'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Meta kecil (settings/tables/categories). Produk dimuat paginated terpisah.
class _PesanMeta {
  _PesanMeta(this.settings, this.tables, this.categories);
  final SiteSettings settings;
  final List<TableInfo> tables;
  final List<String> categories;
}

class _PesanData {
  _PesanData(this.products, this.settings, this.tables, this.categories);
  final List<Product> products;
  final SiteSettings settings;
  final List<TableInfo> tables;
  final List<String> categories;
}
