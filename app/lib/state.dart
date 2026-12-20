import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'config.dart';

final tabIndex = ValueNotifier<int>(0);

const statusFr = {
  'pending': 'En attente', 'accepted': 'AcceptÃ©e', 'preparing': 'En prÃ©paration', 'ready': 'PrÃªte',
  'picked_up': 'Chez le livreur', 'on_the_way': 'En route', 'delivered': 'LivrÃ©e', 'cancelled': 'AnnulÃ©e',
};

Color _hex(String h) {
  try {
    return Color(int.parse('FF${h.replaceAll('#', '')}', radix: 16));
  } catch (_) {
    return kPrimary;
  }
}

class Session extends ChangeNotifier {
  String? token;
  Map? user;
  Map<String, dynamic> config = {};
  List<dynamic> addresses = [];
  Map? selectedAddress;
  bool ready = false;

  String get appName => '${config['app_name'] ?? 'Delivery'}';
  Color get primary => _hex('${config['primary_color'] ?? ''}');
  String? get logo {
    final l = config['logo_url'];
    return (l == null || '$l'.isEmpty) ? null : '$l';
  }

  Future<void> init() async {
    try {
      config = Map<String, dynamic>.from(await Api.get('/config'));
    } catch (_) {}
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    if (token != null) {
      Api.setToken(token);
      try {
        user = (await Api.get('/me'))['user'];
        await loadAddresses();
      } catch (_) {
        token = null;
        Api.setToken(null);
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _auth(String path, Map<String, dynamic> body) async {
    final r = await Api.post(path, body);
    token = r['token'];
    user = r['user'];
    Api.setToken(token);
    (await SharedPreferences.getInstance()).setString('token', token!);
    await loadAddresses();
    notifyListeners();
  }

  Future<void> login(String phone, String pw) => _auth('/login', {'phone': phone, 'password': pw});
  Future<void> register(String name, String phone, String pw) =>
      _auth('/register', {'name': name, 'phone': phone, 'password': pw});

  Future<void> loadAddresses() async {
    addresses = await Api.get('/addresses');
    if (addresses.isNotEmpty) selectedAddress ??= addresses.last;
  }

  Future<void> addAddress(String label, String text, double lat, double lng) async {
    final a = await Api.post('/addresses', {'label': label, 'address_text': text, 'latitude': lat, 'longitude': lng});
    addresses = [...addresses, a];
    selectedAddress = a;
    notifyListeners();
  }

  void select(Map a) {
    selectedAddress = a;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await Api.post('/logout');
    } catch (_) {}
    token = null;
    user = null;
    addresses = [];
    selectedAddress = null;
    Api.setToken(null);
    (await SharedPreferences.getInstance()).remove('token');
    tabIndex.value = 0;
    notifyListeners();
  }
}

class CartLine {
  final int storeId, productId, discount;
  final String storeName, name, optionsText;
  final double unitPrice;
  final List<int> optionIds;
  int qty;
  CartLine({required this.storeId, required this.storeName, required this.productId, required this.name,
    required this.unitPrice, required this.discount, required this.optionIds, required this.optionsText, required this.qty});
  String get key => '$productId-${(List<int>.from(optionIds)..sort()).join(',')}';
  double get total => unitPrice * (1 - discount / 100) * qty;
}

class Cart extends ChangeNotifier {
  final List<CartLine> lines = [];
  String coupon = '', note = '';
  bool usePoints = false, useWallet = false;

  int get count => lines.fold(0, (s, l) => s + l.qty);

  void add(CartLine l) {
    final i = lines.indexWhere((x) => x.key == l.key);
    if (i >= 0) {
      lines[i].qty += l.qty;
    } else {
      lines.add(l);
    }
    notifyListeners();
  }

  void change(CartLine l, int d) {
    l.qty += d;
    if (l.qty <= 0) lines.remove(l);
    notifyListeners();
  }

  void update(void Function() f) {
    f();
    notifyListeners();
  }

  void clear() {
    lines.clear();
    coupon = '';
    note = '';
    usePoints = false;
    useWallet = false;
    notifyListeners();
  }

  List<Map<String, dynamic>> payloadStores() {
    final by = <int, List<CartLine>>{};
    for (final l in lines) {
      by.putIfAbsent(l.storeId, () => []).add(l);
    }
    return by.entries
        .map((e) => {
              'store_id': e.key,
              'items': e.value.map((l) => {'product_id': l.productId, 'quantity': l.qty, 'option_ids': l.optionIds}).toList(),
            })
        .toList();
  }
}