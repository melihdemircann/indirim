import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/theme.dart';
import 'config/routes.dart';
import 'package:intl/date_symbol_data_local.dart';




void main() async {
  WidgetsFlutterBinding.ensureInitialized();
   await initializeDateFormatting();



  await Supabase.initialize(
    url: 'https://vwsvqeqyedfqdbqrjrar.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZ3c3ZxZXF5ZWRmcWRicXJqcmFyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg0ODg2NzcsImV4cCI6MjA5NDA2NDY3N30.-k7yNvAnqmOPSIHnsF7kJz60zcg7CbpJXV-g_KH4TME',
  );

  runApp(const IndirimMiApp());
}

final supabase = Supabase.instance.client;

class IndirimMiApp extends StatelessWidget {
  const IndirimMiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'indirimMi',
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
    );
  }
}