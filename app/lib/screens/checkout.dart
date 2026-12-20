import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../config.dart';
import '../state.dart';
import '../widgets.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartState();
}

class _CartState extends State<CartScreen> {
  late final coupon = TextEditingController(text: context.read<Cart>().coupon);
  late final note = TextEditingController(text: context.read<Cart>().note);
  Map? quote;
  String? error;
  bool busy = false;
  String _sig = '';

  Map<String, dynamic> _body() {
    final c = context.read<Cart>();
    return {
      'address_id': context.read<Session>().selectedAddress!['id'],
      'stores': c.payloadStores(),
      if (c.coupon.isNotEmpty) 'coupon_code': c.coupon,
      'use_points': c.usePoints,
      'use_wallet': c.useWallet,
      'payment_method': 'cash',
      if (c.note.isNotEmpty) 'note': c.note,
    };
  }

  Future<void> _quote() async {
    final c = context.read<Cart>(), s = context.read<Session>();
    if (c.lines.isEmpty || s.selectedAddress == null) {
      if (mounted) setState(() { quote = null; error = null; });
      return;
    }
    try {
      final q = await Api.post('/orders/quote', _body());
      if (mounted) setState(() { quote = q; error = null; });
    } on ApiError catch (e) {
      if (mounted) setState(() { quote = null; error = e.message; });
    }
  }

  Future<void> _order() async {
    final cart = context.read<Cart>();
    final m = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      await Api.post('/orders', _body());
      cart.clear();
      tabIndex.value = 2;
      m.showSnackBar(const SnackBar(content: Text('Commande envoyÃ©e !')));
    } on ApiError catch (e) {
      m.showSnackBar(SnackBar(content: Text(e.message)));
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _row(String l, String v, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(l, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, color: color))),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, color: color, fontSize: bold ? 18 : null)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<Cart>(), s = context.watch<Session>();
    final sig = '${cart.lines.map((l) => '${l.key}x${l.qty}').join('|')}@${s.selectedAddress?['id']}@${cart.coupon}${cart.usePoints}${cart.useWallet}';
    if (sig != _sig) {
      _sig = sig;
      Future.microtask(_quote);
    }
    final by = <String, List<CartLine>>{};
    for (final l in cart.lines) {
      by.putIfAbsent(l.storeName, () => []).add(l);
    }
    final q = quote;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon panier'), actions: [
        if (cart.lines.isNotEmpty) IconButton(icon: const Icon(Icons.delete_outline), onPressed: cart.clear),
      ]),
      body: cart.lines.isEmpty
          ? const Center(child: Text('Ton panier est vide'))
          : ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: ListTile(
                  leading: Icon(Icons.place, color: s.primary),
                  title: Text('${s.selectedAddress?['address_text'] ?? 'Choisir une adresse de livraison'}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressesScreen())),
                ),
              ),
              for (final e in by.entries) ...[
                Padding(padding: const EdgeInsets.only(top: 12), child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                for (final l in e.value)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.name),
                    subtitle: Text('${l.optionsText.isEmpty ? '' : '${l.optionsText}\n'}${tnd(l.total)}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => cart.change(l, -1)),
                      Text('${l.qty}'),
                      IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => cart.change(l, 1)),
                    ]),
                  ),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: note,
                onChanged: (v) => cart.note = v.trim(),
                decoration: const InputDecoration(labelText: 'Note supplÃ©mentaire', hintText: 'Ex : une serviette en plus', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: coupon, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Code promo', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                FilledButton(onPressed: () => cart.update(() => cart.coupon = coupon.text.trim()), child: const Text('Appliquer')),
              ]),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Utiliser mes points'), value: cart.usePoints, onChanged: (v) => cart.update(() => cart.usePoints = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Utiliser mon solde'), value: cart.useWallet, onChanged: (v) => cart.update(() => cart.useWallet = v)),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(error!, style: const TextStyle(color: Colors.red)),
                    if (cart.coupon.isNotEmpty)
                      TextButton(onPressed: () { coupon.clear(); cart.update(() => cart.coupon = ''); }, child: const Text('Retirer le code')),
                  ]),
                ),
              if (q != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      _row('Sous-total', tnd(n(q['subtotal']))),
                      if (n(q['store_discount']) > 0) _row('Remise', '-${tnd(n(q['store_discount']))}', color: Colors.green),
                      if (n(q['coupon_discount']) > 0) _row('Code ${q['coupon_code']}', '-${tnd(n(q['coupon_discount']))}', color: Colors.green),
                      if (n(q['points_discount']) > 0) _row('Points', '-${tnd(n(q['points_discount']))}', color: Colors.green),
                      if (n(q['wallet_used']) > 0) _row('Solde utilisÃ©', '-${tnd(n(q['wallet_used']))}', color: Colors.green),
                      for (final p in q['pickups']) _row('Livraison Â· ${p['store_name']} (${n(p['distance_km']).toStringAsFixed(1)} km)', tnd(n(p['delivery_fee']))),
                      const Divider(),
                      _row('Total', tnd(n(q['total'])), bold: true),
                    ]),
                  ),
                ),
            ]),
      bottomNavigationBar: cart.lines.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: (q == null || busy) ? null : _order,
                  child: Text(q == null ? 'Passer la commande' : 'Passer la commande Â· ${tnd(n(q['total']))}'),
                ),
              ),
            ),
    );
  }
}

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mes adresses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewAddressScreen())),
        icon: const Icon(Icons.add), label: const Text('Nouvelle adresse'),
      ),
      body: s.addresses.isEmpty
          ? const Center(child: Text('Aucune adresse enregistrÃ©e'))
          : ListView(children: [
              for (final a in s.addresses)
                ListTile(
                  leading: Icon(Icons.place, color: s.primary),
                  title: Text('${a['label'] ?? 'Adresse'}'),
                  subtitle: Text('${a['address_text']}'),
                  trailing: s.selectedAddress?['id'] == a['id'] ? Icon(Icons.check_circle, color: s.primary) : null,
                  onTap: () { s.select(a); Navigator.pop(context); },
                ),
            ]),
    );
  }
}

class NewAddressScreen extends StatefulWidget {
  const NewAddressScreen({super.key});
  @override
  State<NewAddressScreen> createState() => _NewAddressState();
}

class _NewAddressState extends State<NewAddressScreen> {
  final map = MapController();
  final label = TextEditingController(), text = TextEditingController();
  LatLng pos = const LatLng(35.5047, 11.0622);
  bool busy = false;

  Future<void> _locate() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      if (mounted) showMsg(context, 'Autorise la localisation dans les paramÃ¨tres');
      return;
    }
    final p = await Geolocator.getCurrentPosition();
    final ll = LatLng(p.latitude, p.longitude);
    setState(() => pos = ll);
    map.move(ll, 16);
  }

  Future<void> _save() async {
    if (text.text.trim().isEmpty) return showMsg(context, 'Ã‰cris ton adresse (rue, repÃ¨re...)');
    final s = context.read<Session>();
    final nav = Navigator.of(context), m = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      await s.addAddress(label.text.trim().isEmpty ? 'Maison' : label.text.trim(), text.text.trim(), pos.latitude, pos.longitude);
      nav.pop();
    } on ApiError catch (e) {
      m.showSnackBar(SnackBar(content: Text(e.message)));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Nouvelle adresse')),
        body: Column(children: [
          Expanded(
            child: Stack(children: [
              FlutterMap(
                mapController: map,
                options: MapOptions(initialCenter: pos, initialZoom: 14, onTap: (_, p) => setState(() => pos = p)),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'tn.delivery.delivery_app'),
                  MarkerLayer(markers: [Marker(point: pos, width: 40, height: 40, child: const Icon(Icons.location_pin, color: Colors.red, size: 40))]),
                ],
              ),
              Positioned(right: 12, top: 12, child: FloatingActionButton.small(onPressed: _locate, child: const Icon(Icons.my_location))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const Text('Touche la carte pour placer le repÃ¨re', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 8),
              TextField(controller: label, decoration: const InputDecoration(labelText: 'Nom (Maison, Travail...)', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: text, decoration: const InputDecoration(labelText: 'Adresse', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _save, child: const Text('Enregistrer'))),
            ]),
          ),
        ]),
      );
}