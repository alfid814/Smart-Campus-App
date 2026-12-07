import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_programming/pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://vgzabbbqdqcdormmpyjk.supabase.co',
    publishableKey: 'sb_publishable_I6-bBdRPtRNF16h9LRzN6A_Se960RIY',
  );
  runApp(const MobileProgrammingApp());
}

class MobileProgrammingApp extends StatelessWidget {
  const MobileProgrammingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mobile Programming',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF006B4F),
        ),
      ),
      home: const LoginPage(),
    );
  }
}