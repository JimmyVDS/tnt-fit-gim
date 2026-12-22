import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'core/tema.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  runApp(const TntFitApp());
}

class TntFitApp extends StatelessWidget {
  const TntFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TNT-FIT',
      debugShowCheckedModeBanner: false,
      theme: temaTntFit(),
      home: const AuthGate(),
    );
  }
}