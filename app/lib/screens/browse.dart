import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../config.dart';
import '../state.dart';
import '../widgets.dart';
import 'checkout.dart';
import 'stores_map.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      body: SafeArea(
        child: Loader(
          load: () => Api.get('/home'),
          builder: (c, data) {
            final types = data['types'] as List, banners = data['banners'] as List;
            return ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const AddressesScreen())),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Livrer Ã ', style: TextStyle(color: Colors.grey)),
                      Row(children: [
                        Icon(Icons.place, color: s.primary),
                        Flexible(child: Text('${s.selectedAddress?['address_text'] ?? 'Choisir une adresse'}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                        const Icon(Icons.expand_more),
                      ]),
                    ]),
                  ),
                ),
                if (s.logo != null) Image.network(s.logo!, height: 36, errorBuilder: (_, __, ___) => const SizedBox()),
              ]),
              const SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Restaurants, plats...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                ),
                onSubmitted: (q) => Navigator.push(c, MaterialPageRoute(builder: (_) => StoresScreen(title: 'RÃ©sultats', query: q))),
              ),
              if (banners.isNotEmpty) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 140,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final b in banners)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: InkWell(
                          onTap: b['link_store_id'] == null ? null : () => Navigator.push(c, MaterialPageRoute(builder: (_) => StoreScreen(id: b['link_store_id']))),
                          child: ClipRRect(borderRadius: BorderRadius.circular(16), child: CachedNetworkImage(imageUrl: '${b['image_url']}', width: 280, height: 140, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox(width: 280))),
                        ),
                      ),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.5,
                children: [
                  for (final t in types)
                    InkWell(
                      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => StoresScreen(title: '${t['name']}', typeId: t['id']))),
                      child: Container(
                        decoration: BoxDecoration(color: const Color(0xFFFCEBDD), borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.all(12),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          t['image_url'] != null ? Img(t['image_url'], 48) : Icon(Icons.storefront, size: 40, color: s.primary),
                          const SizedBox(height: 6),
                          Text('${t['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ]),
                      ),
                    ),
                ],
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class StoresScreen extends StatelessWidget {
  final int? typeId;
  final String? query;
  final String title;
  const StoresScreen({super.key, required this.title, this.typeId, this.query});
  @override
  Widget build(BuildContext context) {
    final a = context.read<Session>().selectedAddress;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: [IconButton(icon: const Icon(Icons.map_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoresMapScreen(title: title, typeId: typeId, query: query))))]),
      body: Loader(
        load: () => Api.get('/stores', q: {
          if (typeId != null) 'type_id': typeId,
          if (query != null && query!.isNotEmpty) 'q': query,
          if (a != null) 'lat': a['latitude'],
          if (a != null) 'lng': a['longitude'],
        }),
        builder: (c, d) {
          final l = d as List;
          if (l.isEmpty) return const Center(child: Text('Aucun rÃ©sultat'));
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final s in l)
              Card(
                child: ListTile(
                  leading: Img(s['logo_url'], 56),
                  title: Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text([
                    '${s['prep_time_min']} min',
                    if (s['distance_km'] != null) '${n(s['distance_km']).toStringAsFixed(1)} km',
                    s['rating_avg'] == null ? 'Nouveau' : 'â˜… ${s['rating_avg']}',
                  ].join(' Â· ')),
                  trailing: '${s['is_open']}' == '0' ? const Text('FermÃ©') : const Icon(Icons.chevron_right),
                  onTap: () { if ('${s['is_partner']}' == '0') { showMsg(c, 'Pas encore partenaire : commande indisponible pour le moment'); return; } Navigator.push(c, MaterialPageRoute(builder: (_) => StoreScreen(id: s['id']))); },
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class StoreScreen extends StatelessWidget {
  final int id;
  const StoreScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context) => Loader(
        load: () => Api.get('/stores/$id'),
        builder: (c, d) {
          final store = d['store'] as Map, products = d['products'] as List;
          return Scaffold(
            appBar: AppBar(title: Text('${store['name']}')),
            body: products.isEmpty
                ? const Center(child: Text('Aucun produit disponible'))
                : ListView(children: [
                    for (final p in products)
                      ListTile(
                        leading: Img(p['image_url'], 56),
                        title: Text('${p['name']}'),
                        subtitle: Text('${p['description'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: _Price(n(p['price']), int.tryParse('${p['discount_percent']}') ?? 0),
                        onTap: () => showModalBottomSheet(
                          context: c, isScrollControlled: true,
                          builder: (_) => ProductSheet(store: store, product: p),
                        ),
                      ),
                  ]),
          );
        },
      );
}

class _Price extends StatelessWidget {
  final double price;
  final int disc;
  const _Price(this.price, this.disc);
  @override
  Widget build(BuildContext context) => disc > 0
      ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(tnd(price), style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey, fontSize: 12)),
          Text(tnd(price * (1 - disc / 100)), style: const TextStyle(fontWeight: FontWeight.bold)),
        ])
      : Text(tnd(price), style: const TextStyle(fontWeight: FontWeight.bold));
}

class ProductSheet extends StatefulWidget {
  final Map store, product;
  const ProductSheet({super.key, required this.store, required this.product});
  @override
  State<ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<ProductSheet> {
  final Map<int, Set<int>> sel = {};
  int qty = 1;

  List get groups => widget.product['option_groups'] as List;
  int _min(Map g) => int.tryParse('${g['min_select']}') ?? 0;
  int _max(Map g) => int.tryParse('${g['max_select']}') ?? 1;
  bool _on(Map g, Map o) => sel[g['id']]?.contains(o['id']) ?? false;

  double get extras {
    double t = 0;
    for (final g in groups) {
      for (final o in g['options']) {
        if (_on(g, o)) t += n(o['extra_price']);
      }
    }
    return t;
  }

  int get disc => int.tryParse('${widget.product['discount_percent']}') ?? 0;
  double get unit => n(widget.product['price']) + extras;
  double get total => unit * (1 - disc / 100) * qty;
  bool get valid => groups.every((g) => (sel[g['id']]?.length ?? 0) >= _min(g));

  void _add() {
    final names = [for (final g in groups) for (final o in g['options']) if (_on(g, o)) '${o['name']}'];
    context.read<Cart>().add(CartLine(
          storeId: widget.store['id'], storeName: '${widget.store['name']}',
          productId: widget.product['id'], name: '${widget.product['name']}',
          unitPrice: unit, discount: disc, qty: qty,
          optionIds: [for (final s in sel.values) ...s], optionsText: names.join(', '),
        ));
    final m = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    m.showSnackBar(const SnackBar(content: Text('AjoutÃ© au panier')));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('${widget.product['name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            for (final g in groups) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('${g['name']}${_min(g) > 0 ? ' *' : ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              for (final o in g['options'])
                if (_max(g) == 1)
                  RadioListTile<int>(
                    dense: true, value: o['id'], groupValue: sel[g['id']]?.firstOrNull,
                    title: Text('${o['name']}${n(o['extra_price']) > 0 ? '  +${tnd(n(o['extra_price']))}' : ''}'),
                    onChanged: (v) => setState(() => sel[g['id']] = {v!}),
                  )
                else
                  CheckboxListTile(
                    dense: true, value: _on(g, o),
                    title: Text('${o['name']}${n(o['extra_price']) > 0 ? '  +${tnd(n(o['extra_price']))}' : ''}'),
                    onChanged: (v) => setState(() {
                      final s = sel.putIfAbsent(g['id'], () => {});
                      if (v == true) {
                        if (s.length < _max(g)) s.add(o['id']);
                      } else {
                        s.remove(o['id']);
                      }
                    }),
                  ),
            ],
            const SizedBox(height: 12),
            Row(children: [
              IconButton(onPressed: qty > 1 ? () => setState(() => qty--) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('$qty', style: const TextStyle(fontSize: 18)),
              IconButton(onPressed: () => setState(() => qty++), icon: const Icon(Icons.add_circle_outline)),
              const SizedBox(width: 8),
              Expanded(child: FilledButton(onPressed: valid ? _add : null, child: Text('Ajouter Â· ${tnd(total)}'))),
            ]),
          ]),
        ),
      ),
    );
  }
}