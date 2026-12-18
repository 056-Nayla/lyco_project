import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiError implements Exception {
  ApiError(this.message, [this.status = 0]);
  final String message;
  final int status;
  @override
  String toString() => message;
}

class Product {
  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.category,
    required this.description,
    required this.featured,
  });
  final int id;
  final String name;
  final int price;
  final String image;
  final String category;
  final String description;
  final bool featured;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: (j['id'] as num).toInt(),
    name: '${j['name']}',
    price: (j['price'] as num).toInt(),
    image: '${j['image'] ?? ''}',
    category: '${j['category'] ?? ''}',
    description: '${j['description'] ?? ''}',
    featured: j['featured'] == true,
  );
}

class ProductPage {
  ProductPage({required this.total, required this.items});
  final int total;
  final List<Product> items;
}

class OrderItem {
  OrderItem({required this.name, required this.price, required this.qty, this.image = ''});
  final String name;
  final int price;
  final int qty;
  final String image;

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
    name: '${j['name']}',
    price: (j['price'] as num).toInt(),
    qty: (j['qty'] as num).toInt(),
    image: '${j['image'] ?? ''}',
  );
}

class Order {
  Order({
    required this.id,
    required this.code,
    required this.buyerName,
    required this.tableNo,
    required this.orderType,
    required this.address,
    required this.lat,
    required this.lng,
    required this.payment,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
  });
  final int id;
  final String code;
  final String buyerName;
  final String tableNo;
  final String orderType;
  final String address;
  final double? lat;
  final double? lng;
  final String payment;
  final List<OrderItem> items;
  final int total;
  final String status;
  final String createdAt;

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    id: (j['id'] as num).toInt(),
    code: '${j['code']}',
    buyerName: '${j['buyer_name'] ?? ''}',
    tableNo: '${j['table_no'] ?? ''}',
    orderType: '${j['order_type'] ?? 'takeaway'}',
    address: '${j['address'] ?? ''}',
    lat: (j['lat'] as num?)?.toDouble(),
    lng: (j['lng'] as num?)?.toDouble(),
    payment: '${j['payment'] ?? 'qris'}',
    items: ((j['items'] as List?) ?? [])
        .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    total: (j['total'] as num).toInt(),
    status: '${j['status']}',
    createdAt: '${j['created_at']}',
  );

  bool get active => status == 'baru' || status == 'diproses';
}

class TableInfo {
  TableInfo({required this.code, required this.name, required this.active});
  final String code;
  final String name;
  final bool active;

  factory TableInfo.fromJson(Map<String, dynamic> j) => TableInfo(
    code: '${j['code']}',
    name: '${j['name'] ?? ''}',
    active: j['active'] == true,
  );
}

class SiteSettings {
  SiteSettings({
    required this.addressName,
    required this.addressLines,
    required this.mapsUrl,
    required this.phoneDisplay,
    required this.email,
    required this.hoursWeekdayLabel,
    required this.hoursWeekdayTime,
    required this.hoursWeekendLabel,
    required this.hoursWeekendTime,
    required this.promoTitle,
    required this.promoSubtitle,
    required this.qrisImage,
    required this.qrisMerchant,
  });
  final String addressName;
  final String addressLines;
  final String mapsUrl;
  final String phoneDisplay;
  final String email;
  final String hoursWeekdayLabel;
  final String hoursWeekdayTime;
  final String hoursWeekendLabel;
  final String hoursWeekendTime;
  final String promoTitle;
  final String promoSubtitle;
  final String qrisImage;
  final String qrisMerchant;

  factory SiteSettings.fromJson(Map<String, dynamic> j) => SiteSettings(
    addressName: '${j['addressName'] ?? ''}',
    addressLines: '${j['addressLines'] ?? ''}',
    mapsUrl: '${j['mapsUrl'] ?? ''}',
    phoneDisplay: '${j['phoneDisplay'] ?? ''}',
    email: '${j['email'] ?? ''}',
    hoursWeekdayLabel: '${j['hoursWeekdayLabel'] ?? ''}',
    hoursWeekdayTime: '${j['hoursWeekdayTime'] ?? ''}',
    hoursWeekendLabel: '${j['hoursWeekendLabel'] ?? ''}',
    hoursWeekendTime: '${j['hoursWeekendTime'] ?? ''}',
    promoTitle: '${j['promoTitle'] ?? ''}',
    promoSubtitle: '${j['promoSubtitle'] ?? ''}',
    qrisImage: '${j['qrisImage'] ?? ''}',
    qrisMerchant: '${j['qrisMerchant'] ?? ''}',
  );
}

class LycoApi {
  static const _timeout = Duration(seconds: 15);

  static Future<dynamic> _get(String path) async {
    try {
      final res = await http.get(Uri.parse('${Config.apiBase}$path')).timeout(_timeout);
      if (res.statusCode != 200) throw ApiError('Server ${res.statusCode}', res.statusCode);
      return jsonDecode(res.body);
    } catch (e) {
      if (e is ApiError) rethrow;
      throw ApiError('Backend tidak terjangkau. Pastikan IP & backend benar.');
    }
  }

  static Future<List<Product>> products() async {
    final page = await productsPage(limit: 200);
    return page.items;
  }

  /// Satu halaman produk dari server (search + filter kategori di backend).
  static Future<ProductPage> productsPage({
    String? category,
    String? search,
    bool? featured,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final uri = Uri.parse('${Config.apiBase}/api/products').replace(queryParameters: {
        'limit': '$limit',
        'offset': '$offset',
        if (category != null && category.isNotEmpty) 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
        if (featured != null) 'featured': featured ? 'true' : 'false',
      });
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode != 200) throw ApiError('Server ${res.statusCode}', res.statusCode);
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      return ProductPage(
        total: (j['total'] as num?)?.toInt() ?? 0,
        items: ((j['items'] as List?) ?? [])
            .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
    } catch (e) {
      if (e is ApiError) rethrow;
      throw ApiError('Backend tidak terjangkau. Pastikan IP & backend benar.');
    }
  }

  static Future<SiteSettings> settings() async {
    final j = await _get('/api/settings') as Map<String, dynamic>;
    return SiteSettings.fromJson(j);
  }

  static Future<List<TableInfo>> tables() async {
    final j = await _get('/api/tables') as Map<String, dynamic>;
    return ((j['items'] as List?) ?? []).map((e) => TableInfo.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  /// Urutan kategori kanonis dari backend (sama seperti web Lyco).
  static Future<List<String>> categories() async {
    final j = await _get('/api/categories') as Map<String, dynamic>;
    return [
      for (final e in ((j['items'] as List?) ?? []))
        '${(Map<String, dynamic>.from(e as Map))['name'] ?? ''}',
    ].where((c) => c.isNotEmpty).toList();
  }

  static Future<Order> createOrder({
    required String buyerName,
    required String buyerSession,
    required String buyerPhone,
    required String tableNo,
    required String note,
    required String orderType,
    required String address,
    double? lat,
    double? lng,
    required String payment,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final payload = <String, dynamic>{
        'buyer_name': buyerName,
        'buyer_session': buyerSession,
        'buyer_phone': buyerPhone,
        'table_no': tableNo,
        'note': note,
        'order_type': orderType,
        'address': address,
        'payment': payment,
        'items': items,
      };
      if (lat != null) payload['lat'] = lat;
      if (lng != null) payload['lng'] = lng;
      final res = await http
          .post(
            Uri.parse('${Config.apiBase}/api/orders'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
      final j = jsonDecode(res.body);
      if (res.statusCode != 201) throw ApiError('${(j as Map)['error'] ?? 'Gagal membuat pesanan'}', res.statusCode);
      return Order.fromJson(Map<String, dynamic>.from(j as Map));
    } catch (e) {
      if (e is ApiError) rethrow;
      throw ApiError('Backend tidak terjangkau. Pastikan IP & backend benar.');
    }
  }

  static Future<List<Order>> myOrders(String session) async {
    final j = await _get('/api/orders/mine?session=${Uri.encodeComponent(session)}&limit=20');
    return (((j as Map)['items'] as List?) ?? [])
        .map((e) => Order.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
