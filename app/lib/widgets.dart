import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'config.dart';

void showMsg(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class Img extends StatelessWidget {
  final dynamic url;
  final double size;
  const Img(this.url, this.size, {super.key});
  @override
  Widget build(BuildContext context) {
    final ph = Container(width: size, height: size, color: const Color(0xFFF3E6DC), child: const Icon(Icons.restaurant, color: kPrimary));
    final u = url == null ? '' : '$url';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: u.isEmpty
          ? ph
          : CachedNetworkImage(imageUrl: u, width: size, height: size, fit: BoxFit.cover, errorWidget: (_, __, ___) => ph),
    );
  }
}

class Loader extends StatefulWidget {
  final Future<dynamic> Function() load;
  final Widget Function(BuildContext, dynamic) builder;
  const Loader({super.key, required this.load, required this.builder});
  @override
  State<Loader> createState() => LoaderState();
}

class LoaderState extends State<Loader> {
  late Future<dynamic> f = widget.load();
  void reload() => setState(() => f = widget.load());
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: f,
        builder: (c, snap) {
          if (snap.hasError) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${snap.error}', textAlign: TextAlign.center),
                TextButton(onPressed: reload, child: const Text('RÃ©essayer')),
              ]),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return widget.builder(c, snap.data);
        },
      );
}