import 'package:flutter/material.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/customer/main_screen.dart';
import '../screens/merchant/dashboard_screen.dart';
import '../screens/splash_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String customerMain = '/customer/main';
  static const String merchantDashboard = '/merchant/dashboard';

  static Map<String, WidgetBuilder> get routes => {
    splash: (_) => const SplashScreen(),
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    customerMain: (_) => const CustomerMainScreen(),
    merchantDashboard: (_) => const MerchantDashboardScreen(),
  };
}