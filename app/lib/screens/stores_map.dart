import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../config.dart';
import '../state.dart';
import '../widgets.dart';
import 'browse.dart';

class StoresMapScreen extends StatelessWidget {
  final int? typeId;
  final String? query;
  final String title;
  const StoresMapScreen({super.key, required this.title, this.typeId, this.query});

  void _open(BuildContext c, Map s) {
    final partner = '${s['is_partner']}' != '0';
    showModalBottomSheet(
      context: c,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s['name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (s['address_text'] != null) Text('${s['address_text']}'),
            if (s['phone'] != null) Text('Tél : ${s['phone']}'),
            const SizedBox(height: 12),
            if (partner)
              FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  Navigator.push(c, MaterialPageRoute(builder: (_) => StoreScreen(id: s['id'])));
                },
                child: const Text('Voir le menu'),
              )
            else
              const Text('Pas encore partenaire : commande indisponible pour le moment', style: TextStyle(color: Colors.grey)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = context.read<Session>().selectedAddress;
    final center = a == null ? const LatLng(35.5047, 11.0622) : LatLng(n(a['latitude']), n(a['longitude']));
    return Scaffold(
      appBar: AppBar(title: Text('$title · carte')),
      body: Loader(
        load: () => Api.get('/stores', q: {
          if (typeId != null) 'type_id': typeId,
          if (query != null && query!.isNotEmpty) 'q': query,
          'limit': 500,
        }),
        builder: (c, d) {
          final l = d as List;
          return FlutterMap(
            options: MapOptions(initialCenter: center, initialZoom: 13),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'tn.delivery.delivery_app'),
              MarkerLayer(markers: [
                for (final s in l)
                  Marker(
                    point: LatLng(n(s['latitude']), n(s['longitude'])),
                    width: 36,
                    height: 36,
                    child: GestureDetector(
                      onTap: () => _open(c, s),
                      child: Icon(Icons.location_pin, size: 36, color: '${s['is_partner']}' == '0' ? Colors.grey : kPrimary),
                    ),
                  ),
              ]),
              const RichAttributionWidget(attributions: [TextSourceAttribution('© contributeurs OpenStreetMap')]),
            ],
          );
        },
      ),
    );
  }
}