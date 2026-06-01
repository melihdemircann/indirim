import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import 'home_screen.dart';
import 'customer_profile_screen.dart';

class CustomerMainScreen extends StatefulWidget {
  const CustomerMainScreen({super.key});

  @override
  State<CustomerMainScreen> createState() => _CustomerMainScreenState();
}

class _CustomerMainScreenState extends State<CustomerMainScreen> {
  final _authService = AuthService();
  final _dbService = DatabaseService();

  int _currentIndex = 0;
  String? _province;
  String? _district;
  bool _locationLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  Future<void> _loadUserLocation() async {
    final user = _authService.currentUser;
    if (user != null) {
      final userData = await _dbService.getUserProfile(user.id);
      if (mounted) {
        setState(() {
          _province = userData?['province'];
          _district = userData?['district'];
          _locationLoaded = true;
        });
      }
    } else {
      if (mounted) setState(() => _locationLoaded = true);
    }
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    if (!_locationLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final screens = [
      CustomerHomeScreen(province: _province, district: _district),
      CustomerProfileScreen(
        onSignOut: _signOut,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: CurvedNavigationBar(
        backgroundColor: Colors.transparent,
        color: AppColors.primary,
        buttonBackgroundColor: AppColors.primary,
        height: 60,
        animationDuration: const Duration(milliseconds: 300),
        index: _currentIndex,
        items: const [
          Icon(Icons.home_rounded, color: Colors.white),
          Icon(Icons.person_rounded, color: Colors.white),
        ],
        onTap: (index) {
          setState(() => _currentIndex = index);
          // Konum değiştiyse anasayfayı güncelle
          if (index == 0) _loadUserLocation();
        },
      ),
    );
  }
}
