import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/account.dart';
import 'state.dart';

void main() => runApp(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => Session()..init()),
        ChangeNotifierProvider(create: (_) => Cart()),
      ],
      child: const App(),
    ));

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return MaterialApp(
      title: s.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: s.primary),
        scaffoldBackgroundColor: const Color(0xFFFFFBF8),
      ),
      home: !s.ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : s.token == null
              ? const LoginScreen()
              : const Shell(),
    );
  }
}