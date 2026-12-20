import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api.dart';
import '../config.dart';
import '../state.dart';
import '../widgets.dart';
import 'browse.dart';
import 'checkout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final name = TextEditingController(), phone = TextEditingController(), pw = TextEditingController();
  bool register = false, busy = false;

  Future<void> _go() async {
    final s = context.read<Session>();
    final m = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      if (register) {
        await s.register(name.text.trim(), phone.text.trim(), pw.text);
      } else {
        await s.login(phone.text.trim(), pw.text);
      }
    } on ApiError catch (e) {
      m.showSnackBar(SnackBar(content: Text(e.message)));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              if (s.logo != null) Image.network(s.logo!, height: 80, errorBuilder: (_, __, ___) => const SizedBox()),
              const SizedBox(height: 8),
              Text(s.appName, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              if (register) TextField(controller: name, decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder())),
              if (register) const SizedBox(height: 12),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'TÃ©lÃ©phone', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: 'Mot de passe', border: OutlineInputBorder())),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: busy ? null : _go, child: Text(register ? 'CrÃ©er mon compte' : 'Se connecter')),
              ),
              TextButton(
                onPressed: () => setState(() => register = !register),
                child: Text(register ? 'J\'ai dÃ©jÃ  un compte' : 'CrÃ©er un compte'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatelessWidget {
  const Shell({super.key});
  @override
  Widget build(BuildContext context) {
    final cart = context.watch<Cart>();
    return ValueListenableBuilder<int>(
      valueListenable: tabIndex,
      builder: (c, i, _) => Scaffold(
        body: [const HomeScreen(), const CartScreen(), const OrdersScreen(), const ProfileScreen()][i],
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => tabIndex.value = v,
          destinations: [
            const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Accueil'),
            NavigationDestination(
              icon: Badge(isLabelVisible: cart.count > 0, label: Text('${cart.count}'), child: const Icon(Icons.shopping_cart_outlined)),
              label: 'Panier',
            ),
            const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Commandes'),
            const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersState();
}

class _OrdersState extends State<OrdersScreen> {
  final k = GlobalKey<LoaderState>();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mes commandes'), actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => k.currentState?.reload()),
        ]),
        body: Loader(
          key: k,
          load: () => Api.get('/orders'),
          builder: (c, d) {
            final l = d as List;
            if (l.isEmpty) return const Center(child: Text('Aucune commande pour le moment'));
            return ListView(children: [
              for (final o in l)
                ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text('Commande #${o['id']} Â· ${statusFr[o['status']] ?? o['status']}'),
                  subtitle: Text('${o['created_at']}'.length >= 16 ? '${o['created_at']}'.substring(0, 16) : '${o['created_at']}'),
                  trailing: Text(tnd(n(o['total'])), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
            ]);
          },
        ),
      );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<String?> _ask(BuildContext c, String title) {
    final t = TextEditingController();
    return showDialog<String>(
      context: c,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(controller: t, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, t.text.trim()), child: const Text('Envoyer')),
        ],
      ),
    );
  }

  Future<void> _send(BuildContext c, String path, Map<String, dynamic> body) async {
    final m = ScaffoldMessenger.of(c);
    try {
      await Api.post(path, body);
      m.showSnackBar(const SnackBar(content: Text('Candidature envoyÃ©e, elle sera examinÃ©e')));
    } on ApiError catch (e) {
      m.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _stat(String label, String value) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text('${s.user?['name']}'),
          subtitle: Text('${s.user?['phone']}'),
        ),
        SizedBox(
          height: 100,
          child: Loader(
            load: () => Api.get('/wallet'),
            builder: (c, d) => Row(children: [
              Expanded(child: _stat('Portefeuille', tnd(n(d['wallet'])))),
              Expanded(child: _stat('Points', '${d['points']}')),
            ]),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.place_outlined),
          title: const Text('Mes adresses'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressesScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.delivery_dining),
          title: const Text('Devenir livreur'),
          onTap: () async {
            final v = await showDialog<String>(
              context: context,
              builder: (_) => SimpleDialog(title: const Text('Ton vÃ©hicule'), children: [
                for (final x in ['moto', 'velo', 'voiture']) SimpleDialogOption(onPressed: () => Navigator.pop(context, x), child: Text(x)),
              ]),
            );
            if (v != null && context.mounted) _send(context, '/apply/courier', {'vehicle': v});
          },
        ),
        ListTile(
          leading: const Icon(Icons.storefront),
          title: const Text('Devenir partenaire'),
          onTap: () async {
            final v = await _ask(context, 'Nom de ton commerce');
            if (v != null && v.isNotEmpty && context.mounted) _send(context, '/apply/partner', {'business_name': v});
          },
        ),
        ListTile(leading: const Icon(Icons.logout), title: const Text('DÃ©connexion'), onTap: s.logout),
      ]),
    );
  }
}