class ListingModel {
  final String id;
  final String businessId;
  final String businessName;
  final String? businessLogoUrl;
  final String title;
  final String description;
  final int discountPercentage;
  final double? originalPrice;
  final double? discountedPrice;
  final String category;
  final String? imageUrl;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final DateTime createdAt;
  final String? province;
  final String? district;
  final int? stockQuantity;
  final int? stockRemaining;

  ListingModel({
    required this.id,
    required this.businessId,
    required this.businessName,
    this.businessLogoUrl,
    required this.title,
    required this.description,
    required this.discountPercentage,
    this.originalPrice,
    this.discountedPrice,
    required this.category,
    this.imageUrl,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.createdAt,
    this.province,
    this.district,
    this.stockQuantity,
    this.stockRemaining,
  });

  factory ListingModel.fromMap(Map<String, dynamic> map) {
    final biz = map['businesses'] as Map<String, dynamic>?;
    return ListingModel(
      id: map['id'],
      businessId: map['business_id'],
      businessName: biz?['name'] ?? '',
      businessLogoUrl: biz?['logo_url'],
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      discountPercentage: map['discount_percentage'] ?? 0,
      originalPrice: map['original_price']?.toDouble(),
      discountedPrice: map['discounted_price']?.toDouble(),
      category: map['category'] ?? 'Diğer',
      imageUrl: map['image_url'],
      startDate: DateTime.parse(map['start_date']),
      endDate: DateTime.parse(map['end_date']),
      isActive: map['is_active'] ?? true,
      createdAt: DateTime.parse(map['created_at']),
      province: map['province'] ?? biz?['province'],
      district: map['district'] ?? biz?['district'],
      stockQuantity: map['stock_quantity'],
      stockRemaining: map['stock_remaining'],
    );
  }

  bool get isExpired => DateTime.now().isAfter(endDate);
  bool get isValid => isActive && !isExpired;
  bool get isOutOfStock => stockQuantity != null && (stockRemaining ?? 0) <= 0;

  int get daysLeft {
    final diff = endDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  /// Stok yüzdesi (0.0 - 1.0)
  double get stockRatio {
    if (stockQuantity == null || stockQuantity == 0) return 1.0;
    return ((stockRemaining ?? 0) / stockQuantity!).clamp(0.0, 1.0);
  }
}