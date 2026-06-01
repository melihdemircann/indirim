import 'package:flutter/material.dart';

class CategoryUtils {
  static const Map<String, Map<String, dynamic>> categoryData = {
    'Fırın': {'icon': Icons.bakery_dining_rounded, 'color': Colors.orange},
    'Market & Bakkal': {'icon': Icons.shopping_basket_rounded, 'color': Colors.green},
    'Market': {'icon': Icons.shopping_basket_rounded, 'color': Colors.green}, // geriye dönük uyumluluk
    'Restoran': {'icon': Icons.restaurant_rounded, 'color': Colors.red},
    'Kafe': {'icon': Icons.coffee_rounded, 'color': Colors.brown},
    'Manav': {'icon': Icons.eco_rounded, 'color': Colors.lightGreen},
    'Kasap': {'icon': Icons.kebab_dining_rounded, 'color': Colors.redAccent},
    'Eczane': {'icon': Icons.local_pharmacy_rounded, 'color': Colors.blue},
    'Giyim': {'icon': Icons.checkroom_rounded, 'color': Colors.purple},
    'Elektronik': {'icon': Icons.devices_rounded, 'color': Colors.blueGrey},
    'Beyaz Eşya': {'icon': Icons.kitchen_rounded, 'color': Color(0xFF1976D2)},
    'Kozmetik & Bakım': {'icon': Icons.face_rounded, 'color': Color(0xFFE91E63)},
    'Spor & Outdoor': {'icon': Icons.sports_soccer_rounded, 'color': Color(0xFF43A047)},
    'Kitap & Kırtasiye': {'icon': Icons.menu_book_rounded, 'color': Color(0xFF5D4037)},
    'Çiçekçi': {'icon': Icons.local_florist_rounded, 'color': Color(0xFFE91E63)},
    'Oto & Servis': {'icon': Icons.directions_car_rounded, 'color': Color(0xFF546E7A)},
    'Temizlik & Hizmet': {'icon': Icons.cleaning_services_rounded, 'color': Color(0xFF0288D1)},
    'Petshop': {'icon': Icons.pets_rounded, 'color': Color(0xFFFF8F00)},
    'Oyuncak & Hobi': {'icon': Icons.toys_rounded, 'color': Color(0xFF8E24AA)},
    'Diğer': {'icon': Icons.storefront_rounded, 'color': Colors.grey},
  };

  static IconData getIcon(String category) =>
      categoryData[category]?['icon'] ?? Icons.storefront_rounded;
  static Color getColor(String category) =>
      categoryData[category]?['color'] ?? Colors.grey;
}
