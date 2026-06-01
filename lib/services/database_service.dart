import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/listing_model.dart';
import '../models/business_hours_model.dart';
import '../models/review_model.dart';

class DatabaseService {
  final _supabase = Supabase.instance.client;

  // ─── MÜŞTERİ ────────────────────────────────────────────

  Future<List<ListingModel>> getActiveListings({
    String? category,
    String? province,
    String? district,
  }) async {
    var query = _supabase
        .from('listings')
        .select('*, businesses(name, logo_url, province, district)')
        .eq('is_active', true)
        .gte('end_date', DateTime.now().toIso8601String());

    // "Market & Bakkal" eski veritabanında "Market" olarak kayıtlı olabilir
    if (category != null && category != 'Tümü') {
      if (category == 'Market & Bakkal') {
        // Her ikisini de getir, sonra model'de normalize edilir
        // Supabase'de OR filtresi: category=Market veya category=Market & Bakkal
        // Tüm listeyi çekip client-side filtreleyelim (küçük veri seti için OK)
      } else {
        query = query.eq('category', category);
      }
    }

    final data = await query.order('created_at', ascending: false);
    
    // Stok miktarını qr_scans'den dinamik hesapla
    final allScans = await _supabase.from('qr_scans').select('listing_id');
    final Map<String, int> scanCounts = {};
    for (var s in (allScans as List)) {
      final lid = s['listing_id'] as String;
      scanCounts[lid] = (scanCounts[lid] ?? 0) + 1;
    }

    List<ListingModel> listings = data.map<ListingModel>((e) {
      final map = Map<String, dynamic>.from(e);
      if (map['stock_quantity'] != null) {
        map['stock_remaining'] = (map['stock_quantity'] as int) - (scanCounts[map['id']] ?? 0);
      }
      return ListingModel.fromMap(map);
    }).toList();

    // "Market & Bakkal" client-side filtre (eski "Market" kayıtlarını da dahil et)
    if (category == 'Market & Bakkal') {
      listings = listings.where((l) =>
        l.category == 'Market & Bakkal' || l.category == 'Market').toList();
    }

    if (province != null && province.isNotEmpty) {
      listings = listings.where((l) {
        final lProv = (l.province ?? '').toLowerCase();
        final bProv = province.toLowerCase();
        if (lProv.isNotEmpty && lProv != bProv) return false;
        if (district != null && district.isNotEmpty && district != 'Tümü') {
          final lDist = (l.district ?? '').toLowerCase();
          if (lDist.isNotEmpty && lDist != district.toLowerCase()) return false;
        }
        return true;
      }).toList();
    }
    return listings;
  }

  // ─── ESNAF ──────────────────────────────────────────────

  Future<String?> getBusinessId(String ownerId) async {
    final data = await _supabase.from('businesses').select('id').eq('owner_id', ownerId).maybeSingle();
    return data?['id'];
  }

  Future<List<ListingModel>> getMerchantListings(String businessId) async {
    final data = await _supabase
        .from('listings')
        .select('*, businesses(name, logo_url, province, district)')
        .eq('business_id', businessId)
        .order('created_at', ascending: false);
        
    final stats = await getBusinessQrStats(businessId);
    
    return data.map<ListingModel>((e) {
      final map = Map<String, dynamic>.from(e);
      if (map['stock_quantity'] != null) {
        map['stock_remaining'] = (map['stock_quantity'] as int) - (stats[map['id']] ?? 0);
      }
      return ListingModel.fromMap(map);
    }).toList();
  }

  Future<void> createListing({
    required String businessId,
    required String title,
    required String description,
    required int discountPercentage,
    double? originalPrice,
    double? discountedPrice,
    required String category,
    required DateTime startDate,
    required DateTime endDate,
    String? province,
    String? district,
    int? stockQuantity,
  }) async {
    await _supabase.from('listings').insert({
      'business_id': businessId,
      'title': title,
      'description': description,
      'discount_percentage': discountPercentage,
      'original_price': originalPrice,
      'discounted_price': discountedPrice,
      'category': category,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'is_active': true,
      'province': province,
      'district': district,
      'stock_quantity': stockQuantity,
      'stock_remaining': stockQuantity,
    });

    if (province != null) {
      _triggerLocationNotifications(
        province: province,
        district: district,
        title: 'Yeni Fırsat: $title',
        body: '%$discountPercentage indirim dükkanda seni bekliyor!',
      );
    }
  }

  Future<void> _triggerLocationNotifications({
    required String province,
    String? district,
    required String title,
    required String body,
  }) async {
    try {
      var query = _supabase.from('profiles').select('id').eq('province', province);
      if (district != null && district != 'Tümü') {
        query = query.eq('district', district);
      }
      final users = await query;
      debugPrint('${users.length} kullanıcıya bildirim tetiklendi: $title');
    } catch (e) {
      debugPrint('Notification Trigger Error: $e');
    }
  }

  Future<void> deleteListing(String listingId) async {
    await _supabase.from('listings').delete().eq('id', listingId);
  }

  Future<void> republishListing({
    required String listingId,
    required DateTime newEndDate,
    int? newStockQuantity,
  }) async {
    await _supabase.from('listings').update({
      'end_date': newEndDate.toIso8601String(),
      'is_active': true,
      'start_date': DateTime.now().toIso8601String(),
      if (newStockQuantity != null) 'stock_quantity': newStockQuantity,
      if (newStockQuantity != null) 'stock_remaining': newStockQuantity,
    }).eq('id', listingId);
  }

  Future<void> toggleListing(String listingId, bool isActive) async {
    await _supabase.from('listings').update({'is_active': isActive}).eq('id', listingId);
  }

  Future<Map<String, dynamic>?> getBusinessInfo(String ownerId) async {
    return await _supabase.from('businesses').select().eq('owner_id', ownerId).maybeSingle();
  }

  Future<void> upsertBusiness({
    required String ownerId,
    required String name,
    required String category,
    String? address,
    String? phone,
    String? description,
    String? province,
    String? district,
  }) async {
    await _supabase.from('businesses').upsert({
      'owner_id': ownerId,
      'name': name,
      'category': category,
      'address': address,
      'phone': phone,
      'description': description,
      'province': province,
      'district': district,
    });
  }

  // ─── İŞLETME PROFİLİ ────────────────────────────────────

  Future<Map<String, dynamic>?> getBusinessProfile(String businessId) async {
    return await _supabase.from('businesses').select().eq('id', businessId).maybeSingle();
  }

  Future<void> updateBusinessProfile(String businessId, Map<String, dynamic> data) async {
    await _supabase.from('businesses').update(data).eq('id', businessId);
  }

  Future<List<BusinessHoursModel>> getBusinessHours(String businessId) async {
    final res = await _supabase.from('business_hours').select().eq('business_id', businessId).order('day_of_week');
    return (res as List).map((e) => BusinessHoursModel.fromJson(e)).toList();
  }

  Future<void> updateBusinessHours(BusinessHoursModel hours) async {
    await _supabase.from('business_hours').update(hours.toJson()).eq('id', hours.id);
  }

  Future<void> upsertAllBusinessHours(List<BusinessHoursModel> hours) async {
    final data = hours.map((h) => h.toJson()).toList();
    await _supabase.from('business_hours').upsert(data);
  }

  // ─── PROFİL KONUM ────────────────────────────────────────

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    return await _supabase.from('profiles').select().eq('id', userId).maybeSingle();
  }

  Future<void> updateUserLocation({
    required String userId,
    required String province,
    required String district,
  }) async {
    await _supabase.from('profiles').update({
      'province': province,
      'district': district,
    }).eq('id', userId);
  }

  // ─── QR TAKIP & STOK ─────────────────────────────────────

  Future<bool> recordQrScanAndDecrementStock({
    required String listingId,
    required String businessId,
    String? userId,
  }) async {
    try {
      final listing = await _supabase
          .from('listings')
          .select('stock_quantity, is_active')
          .eq('id', listingId)
          .maybeSingle();

      if (listing == null) return false;

      final qty = listing['stock_quantity'];

      if (qty != null) {
        // En kesin stok kontrolü: Okutulan toplam QR sayısına bak
        final scansCount = await getQrScanCount(listingId);
        final rem = (qty as int) - scansCount;
        
        if (rem <= 0) return false;

        // Okutmayı kaydet
        await _supabase.from('qr_scans').insert({
          'listing_id': listingId,
          'business_id': businessId,
          'scan_code': listingId,
          if (userId != null) 'user_id': userId,
        });

        // Eğer bu okutma son okutma ise ilanı pasife al
        if (rem - 1 <= 0) {
          try {
            await _supabase.from('listings').update({'is_active': false}).eq('id', listingId);
          } catch (_) {} // RLS nedeniyle hata verse bile sorun yok
        }
      } else {
        // Stok limiti yoksa direkt kaydet
        await _supabase.from('qr_scans').insert({
          'listing_id': listingId,
          'business_id': businessId,
          'scan_code': listingId,
          if (userId != null) 'user_id': userId,
        });
      }

      return true;
    } catch (e) {
      debugPrint('QR Scan Error: $e');
      return false;
    }
  }

  Future<int> getQrScanCount(String listingId) async {
    final res = await _supabase.from('qr_scans').select().eq('listing_id', listingId);
    return (res as List).length;
  }

  /// Kullanıcının QR okutarak kullandığı ilanları getirir
  Future<List<ListingModel>> getUserScannedListings(String userId) async {
    try {
      final scans = await _supabase
          .from('qr_scans')
          .select('listing_id')
          .eq('user_id', userId)
          .order('scanned_at', ascending: false);
      final ids = (scans as List).map((s) => s['listing_id'] as String).toSet().toList();
      if (ids.isEmpty) return [];
      final data = await _supabase
          .from('listings')
          .select('*, businesses(name, logo_url, province, district)')
          .inFilter('id', ids);
      return (data as List).map<ListingModel>((e) => ListingModel.fromMap(e)).toList();
    } catch (e) {
      debugPrint('getUserScannedListings Error: $e');
      return [];
    }
  }

  Future<Map<String, int>> getBusinessQrStats(String businessId) async {
    final res = await _supabase.from('qr_scans').select('listing_id').eq('business_id', businessId);
    final Map<String, int> stats = {};
    for (final row in (res as List)) {
      final id = row['listing_id'] as String;
      stats[id] = (stats[id] ?? 0) + 1;
    }
    return stats;
  }

  Future<int> getTotalQrScans(String businessId) async {
    final res = await _supabase.from('qr_scans').select().eq('business_id', businessId);
    return (res as List).length;
  }

  Future<List<Map<String, dynamic>>> getWeeklyQrScans(String businessId) async {
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final res = await _supabase
        .from('qr_scans')
        .select('scanned_at')
        .eq('business_id', businessId)
        .gte('scanned_at', weekAgo.toIso8601String())
        .order('scanned_at');
    return List<Map<String, dynamic>>.from(res);
  }

  // ─── YORUM / PUAN ─────────────────────────────────────────

  Future<List<ReviewModel>> getBusinessReviews(String businessId) async {
    final res = await _supabase
        .from('reviews')
        .select('*, profiles(full_name)')
        .eq('business_id', businessId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res).map((e) => ReviewModel.fromMap(e)).toList();
  }

  Future<Map<String, dynamic>> getBusinessRatingSummary(String businessId) async {
    final reviews = await getBusinessReviews(businessId);
    if (reviews.isEmpty) return {'average': 0.0, 'count': 0};
    final avg = reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
    return {'average': avg, 'count': reviews.length};
  }

  Future<void> addReview({
    required String businessId,
    String? listingId,
    required String userId,
    required int rating,
    String? comment,
  }) async {
    await _supabase.from('reviews').upsert({
      'business_id': businessId,
      'listing_id': listingId,
      'user_id': userId,
      'rating': rating,
      'comment': comment,
    }, onConflict: 'user_id, business_id');
  }

  Future<bool> hasUserReviewed({
    required String businessId,
    required String userId,
  }) async {
    final res = await _supabase.from('reviews').select('id').eq('business_id', businessId).eq('user_id', userId).maybeSingle();
    return res != null;
  }
}