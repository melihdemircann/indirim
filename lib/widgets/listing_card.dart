import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../config/constants.dart';
import '../models/listing_model.dart';

class ListingCard extends StatelessWidget {
  final ListingModel listing;
  final VoidCallback? onTap;
  final VoidCallback? onProfileTap;
  final double? avgRating;
  final int? reviewCount;

  const ListingCard({
    super.key,
    required this.listing,
    this.onTap,
    this.onProfileTap,
    this.avgRating,
    this.reviewCount,
  });

  @override
  Widget build(BuildContext context) {
    final outOfStock = listing.isOutOfStock;

    return GestureDetector(
      onTap: outOfStock ? null : onTap,
      child: Opacity(
        opacity: outOfStock ? 0.6 : 1.0,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 10, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Üst kısım
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Emoji / logo
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: outOfStock ? AppColors.background : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(child: Text(_categoryEmoji(listing.category), style: const TextStyle(fontSize: 24))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // Esnaf adı
                        GestureDetector(
                          onTap: onProfileTap,
                          child: Row(children: [
                            Flexible(child: Text(
                              listing.businessName,
                              style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600,
                                color: onProfileTap != null ? AppColors.primary : AppColors.textSecondary,
                                decoration: onProfileTap != null ? TextDecoration.underline : null,
                              ),
                            )),
                            if (onProfileTap != null) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.open_in_new_rounded, size: 12, color: AppColors.primary),
                            ],
                          ]),
                        ),
                        const SizedBox(height: 2),
                        Text(listing.title,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                        // FİYAT GÖSTERIMI
                        if (listing.originalPrice != null || listing.discountedPrice != null) ...[
                          const SizedBox(height: 4),
                          Row(children: [
                            if (listing.discountedPrice != null)
                              Text('${listing.discountedPrice!.toStringAsFixed(0)} ₺',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.primary)),
                            if (listing.originalPrice != null && listing.discountedPrice != null)
                              const SizedBox(width: 6),
                            if (listing.originalPrice != null)
                              Text('${listing.originalPrice!.toStringAsFixed(0)} ₺',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                                  color: AppColors.textHint, decoration: TextDecoration.lineThrough)),
                          ]),
                        ],
                        // Puan
                        if (avgRating != null && avgRating! > 0) ...[
                          const SizedBox(height: 3),
                          Row(children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFFFC107), size: 14),
                            const SizedBox(width: 3),
                            Text(avgRating!.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                            if (reviewCount != null) ...[
                              const SizedBox(width: 3),
                              Text('($reviewCount)', style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                            ],
                          ]),
                        ],
                      ]),
                    ),
                    const SizedBox(width: 8),
                    // İndirim badge
                    outOfStock
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(10)),
                            child: Text('Tükendi', style: TextStyle(color: Colors.red.shade600, fontWeight: FontWeight.w900, fontSize: 12)))
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                            child: Text('%${listing.discountPercentage}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16))),
                  ],
                ),
              ),

              // Alt kısım
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(children: [
                  const Icon(Icons.category_outlined, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(listing.category, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),

                  // Stok göstergesi
                  if (listing.stockQuantity != null) ...[
                    const SizedBox(width: 10),
                    const Icon(Icons.inventory_2_rounded, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 3),
                    Text('${listing.stockRemaining ?? 0} adet',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: (listing.stockRemaining ?? 0) <= 5 ? Colors.orange : AppColors.textSecondary)),
                  ],

                  const Spacer(),

                  const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    listing.daysLeft == 0 ? 'Son gün!' : '${listing.daysLeft} gün kaldı',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                      color: listing.daysLeft <= 1 ? AppColors.primary : AppColors.textSecondary)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _categoryEmoji(String category) {
    for (final c in AppConstants.categories) {
      if (c['name'] == category) return c['emoji'] ?? '🏪';
    }
    // Geriye dönük uyumluluk
    const fallback = {'Market': '🛒', 'Diğer': '🏪'};
    return fallback[category] ?? '🏪';
  }
}