import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../config/routes.dart';
import '../../models/listing_model.dart';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/listing_card.dart';
import '../../config/category_utils.dart';
import 'location_settings_screen.dart';
import 'qr_code_screen.dart'; // CustomerQrScreen
import 'business_profile_screen.dart'; // CustomerBusinessProfileScreen
import 'listing_detail_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  final String? province;
  final String? district;
  const CustomerHomeScreen({super.key, this.province, this.district});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final _dbService = DatabaseService();
  final _authService = AuthService();
  String _selectedCategory = 'Tümü';
  List<ListingModel> _listings = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  String? _province;
  String? _district;

  final List<String> _categories = [
    'Tümü',
    ...AppConstants.categories.map((c) => c['name']!),
  ];

  @override
  void initState() {
    super.initState();
    _province = widget.province;
    _district = widget.district;
    _loadListings();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadListings() async {
    setState(() => _isLoading = true);
    try {
      final listings = await _dbService.getActiveListings(
        category: _selectedCategory == 'Tümü' ? null : _selectedCategory,
        province: _province,
        district: _district,
      );
      setState(() => _listings = listings);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<ListingModel> get _filteredListings {
    if (_searchQuery.isEmpty) return _listings;
    return _listings.where((l) =>
        l.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        l.businessName.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  Future<void> _openLocationSettings() async {
    final result = await Navigator.push<Map<String, dynamic?>>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationSettingsScreen(
          currentProvince: _province,
          currentDistrict: _district,
        ),
      ),
    );
    if (result != null) {
      setState(() {
        _province = result['province'] as String?;
        _district = result['district'] as String?;
      });
      _loadListings();
    }
  }

  void _openListingDetail(ListingModel listing) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ListingDetailScreen(listing: listing),
      ),
    );
  }

  void _openBusinessProfile(ListingModel listing) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerBusinessProfileScreen(
          businessId: listing.businessId,
          businessName: listing.businessName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadListings,
          color: AppColors.primary,
          child: CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(child: _buildHeader()),

              // Bölge filtre bandı
              SliverToBoxAdapter(child: _buildLocationBanner()),

              // Arama
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'İlan veya işletme ara...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ),

              // Kategoriler
              SliverToBoxAdapter(child: _buildCategories()),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // İlanlar başlığı
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedCategory == 'Tümü' ? 'Tüm İlanlar' : _selectedCategory,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${_filteredListings.length} ilan',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // İlanlar
              _isLoading
                  ? const SliverFillRemaining(
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.primary),
                      ),
                    )
                  : _filteredListings.isEmpty
                      ? SliverFillRemaining(child: _buildEmpty())
                      : SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (ctx, i) => ListingCard(
                                listing: _filteredListings[i],
                                onTap: () => _openListingDetail(_filteredListings[i]),
                                onProfileTap: () => _openBusinessProfile(_filteredListings[i]),
                              ),
                              childCount: _filteredListings.length,
                            ),
                          ),
                        ),

              const SliverToBoxAdapter(child: SizedBox(height: 90)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('🏷️', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'indirimMi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                _province != null && _province!.isNotEmpty
                    ? 'Mahallendeki fırsatlar'
                    : 'Tüm fırsatlar',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded, color: AppColors.textSecondary),
            tooltip: 'Çıkış Yap',
          ),
        ],
      ),
    );
  }

  Widget _buildLocationBanner() {
    final hasLocation = _province != null && _province!.isNotEmpty;
    return GestureDetector(
      onTap: _openLocationSettings,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: hasLocation ? AppColors.primaryLight : Colors.orange.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasLocation ? AppColors.primary.withOpacity(0.3) : Colors.orange.shade200,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on_rounded,
              color: hasLocation ? AppColors.primary : Colors.orange.shade600,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasLocation
                    ? '📍 $_province${_district != null && _district!.isNotEmpty && _district != "Tümü" ? " • $_district" : ""}'
                    : '📍 Bölge seç → daha iyi fırsatlar',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: hasLocation ? AppColors.primary : Colors.orange.shade700,
                ),
              ),
            ),
            Icon(
              Icons.tune_rounded,
              color: hasLocation ? AppColors.primary : Colors.orange.shade600,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final cat = _categories[i];
          final isSelected = cat == _selectedCategory;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategory = cat);
              _loadListings();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.divider,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cat == 'Tümü')
                    Icon(Icons.star_rounded,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                        size: 16)
                  else
                    Icon(CategoryUtils.getIcon(cat),
                        color: isSelected ? Colors.white : CategoryUtils.getColor(cat),
                        size: 16),
                  const SizedBox(width: 6),
                  Text(
                    cat,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'İlan bulunamadı',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? '"$_searchQuery" için sonuç yok'
                : _province != null && _province!.isNotEmpty
                    ? '$_province bölgesinde aktif ilan yok'
                    : 'Bu kategoride aktif ilan bulunmuyor',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (_province != null && _province!.isNotEmpty) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _openLocationSettings,
              icon: const Icon(Icons.location_on_rounded),
              label: const Text('Bölgeyi Değiştir'),
            ),
          ],
        ],
      ),
    );
  }
}