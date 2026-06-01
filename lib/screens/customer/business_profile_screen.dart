import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/listing_model.dart';
import '../../models/review_model.dart';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import 'qr_code_screen.dart';

/// Müşterilerin bir esnafın profilini (bilgiler + ilanlar + yorumlar) gördüğü ekran.
/// Yorum tek seferlik — zaten yorum bıraktıysa form gizlenir.
class CustomerBusinessProfileScreen extends StatefulWidget {
  final String businessId;
  final String businessName;

  const CustomerBusinessProfileScreen({
    super.key,
    required this.businessId,
    required this.businessName,
  });

  @override
  State<CustomerBusinessProfileScreen> createState() =>
      _CustomerBusinessProfileScreenState();
}

class _CustomerBusinessProfileScreenState
    extends State<CustomerBusinessProfileScreen>
    with SingleTickerProviderStateMixin {
  final _dbService = DatabaseService();
  final _authService = AuthService();
  final _commentController = TextEditingController();

  late TabController _tabController;

  Map<String, dynamic>? _businessInfo;
  List<ListingModel> _listings = [];
  List<ReviewModel> _reviews = [];
  double _avgRating = 0;

  bool _isLoading = true;
  bool _alreadyReviewed = false;
  bool _isSaving = false;
  bool _submitted = false;
  int _selectedRating = 5;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    try {
      final info = await _dbService.getBusinessProfile(widget.businessId);
      final listings = await _dbService.getMerchantListings(widget.businessId);
      final reviews = await _dbService.getBusinessReviews(widget.businessId);
      final summary =
          await _dbService.getBusinessRatingSummary(widget.businessId);

      final user = _authService.currentUser;
      bool alreadyReviewed = false;
      if (user != null) {
        alreadyReviewed = await _dbService.hasUserReviewed(
          businessId: widget.businessId,
          userId: user.id,
        );
      }

      if (!mounted) return;
      setState(() {
        _businessInfo = info;
        _listings = listings.where((l) => l.isActive && !l.isExpired).toList();
        _reviews = reviews;
        _avgRating = (summary['average'] as num).toDouble();
        _alreadyReviewed = alreadyReviewed;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitReview() async {
    final user = _authService.currentUser;
    if (user == null) return;
    setState(() => _isSaving = true);

    await _dbService.addReview(
      businessId: widget.businessId,
      userId: user.id,
      rating: _selectedRating,
      comment: _commentController.text.trim().isEmpty
          ? null
          : _commentController.text.trim(),
    );

    await _loadAll();

    if (mounted) {
      setState(() {
        _isSaving = false;
        _submitted = true;
        _alreadyReviewed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : NestedScrollView(
              headerSliverBuilder: (_, __) => [_buildSliverHeader()],
              body: TabBarView(
                controller: _tabController,
                children: [
                  _buildInfoTab(),
                  _buildListingsTab(),
                  _buildReviewsTab(),
                ],
              ),
            ),
    );
  }

  // ─── SLIVER HEADER ───────────────────────────────────────

  SliverAppBar _buildSliverHeader() {
    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                // İşletme avatarı
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(30),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withAlpha(80), width: 2),
                  ),
                  child: Center(
                    child: Text(
                      widget.businessName.isNotEmpty
                          ? widget.businessName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.businessName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                // Puan özeti
                if (_avgRating > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFC107), size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${_avgRating.toStringAsFixed(1)} · ${_reviews.length} yorum',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                            fontSize: 13),
                      ),
                    ],
                  )
                else
                  const Text('Henüz değerlendirme yok',
                      style:
                          TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white60,
        indicatorColor: Colors.white,
        tabs: const [
          Tab(icon: Icon(Icons.info_outline_rounded), text: 'Bilgiler'),
          Tab(icon: Icon(Icons.local_offer_rounded), text: 'İlanlar'),
          Tab(icon: Icon(Icons.star_outline_rounded), text: 'Yorumlar'),
        ],
      ),
    );
  }

  // ─── BİLGİLER TAB ────────────────────────────────────────

  Widget _buildInfoTab() {
    final info = _businessInfo;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoCard(
            icon: Icons.category_rounded,
            label: 'Kategori',
            value: info?['category'] ?? '-',
          ),
          if (info?['address'] != null && (info!['address'] as String).isNotEmpty)
            _InfoCard(
              icon: Icons.location_on_rounded,
              label: 'Adres',
              value: info['address'],
            ),
          if (info?['province'] != null)
            _InfoCard(
              icon: Icons.map_rounded,
              label: 'Bölge',
              value: '${info!['province']}${info['district'] != null ? ' · ${info['district']}' : ''}',
            ),
          if (info?['phone'] != null && (info!['phone'] as String).isNotEmpty)
            _InfoCard(
              icon: Icons.phone_rounded,
              label: 'Telefon',
              value: info['phone'],
            ),
          if (info?['description'] != null &&
              (info!['description'] as String).isNotEmpty) ...[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withAlpha(8),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hakkında',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text(
                    info['description'],
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.5),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          // Puan özeti kutusu
          _buildRatingSummaryCard(),
        ],
      ),
    );
  }

  Widget _buildRatingSummaryCard() {
    if (_reviews.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider)),
        child: const Column(
          children: [
            Text('⭐', style: TextStyle(fontSize: 32)),
            SizedBox(height: 8),
            Text('Henüz değerlendirme yok',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                _avgRating.toStringAsFixed(1),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w900),
              ),
              Row(
                children: List.generate(
                    5,
                    (i) => Icon(
                          i < _avgRating.round()
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: const Color(0xFFFFC107),
                          size: 18,
                        )),
              ),
              const SizedBox(height: 4),
              Text('${_reviews.length} yorum',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: List.generate(5, (i) {
                final star = 5 - i;
                final count = _reviews.where((r) => r.rating == star).length;
                final ratio = _reviews.isEmpty ? 0.0 : count / _reviews.length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Text('$star',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: Colors.white.withAlpha(50),
                            valueColor: const AlwaysStoppedAnimation(
                                Color(0xFFFFC107)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('$count',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ─── İLANLAR TAB ─────────────────────────────────────────

  Widget _buildListingsTab() {
    if (_listings.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🏷️', style: TextStyle(fontSize: 40)),
            SizedBox(height: 12),
            Text('Aktif ilan yok',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            SizedBox(height: 4),
            Text('Bu işletmenin şu anda aktif kampanyası bulunmuyor.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _listings.length,
      itemBuilder: (_, i) => _buildListingCard(_listings[i]),
    );
  }

  Widget _buildListingCard(ListingModel l) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CustomerQrScreen(listing: l)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 10,
                offset: const Offset(0, 3))
          ],
        ),
        child: Row(
          children: [
            // İndirim rozeti
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  '%${l.discountPercentage}',
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    '${l.daysLeft} gün kaldı · ${l.category}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.qr_code_scanner_rounded,
                color: AppColors.primary, size: 22),
          ],
        ),
      ),
    );
  }

  // ─── YORUMLAR TAB ─────────────────────────────────────────

  Widget _buildReviewsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Yorum formu (tek seferlik)
          if (_submitted)
            _buildSuccessBanner()
          else if (_alreadyReviewed)
            _buildAlreadyReviewedBanner()
          else
            _buildReviewForm(),

          const SizedBox(height: 20),

          // Yorumlar listesi
          const Text('Müşteri Yorumları',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 12),

          if (_reviews.isEmpty)
            _buildEmptyReviews()
          else
            ..._reviews.map((r) => _buildReviewCard(r)),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildReviewForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 12,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.rate_review_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Değerlendirin',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: AppColors.textPrimary)),
                  Text('Her işletmeye 1 kez yorum yapabilirsiniz',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Yıldız seçimi
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = i + 1;
              return GestureDetector(
                onTap: () => setState(() => _selectedRating = star),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    star <= _selectedRating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: star <= _selectedRating ? 42 : 36,
                    color: star <= _selectedRating
                        ? const Color(0xFFFFC107)
                        : AppColors.divider,
                  ),
                ),
              );
            }),
          ),
          Center(
            child: Text(
              _ratingLabel(_selectedRating),
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textSecondary),
            ),
          ),

          const SizedBox(height: 14),

          TextField(
            controller: _commentController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Deneyiminizi paylaşın... (isteğe bağlı)',
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 14),

          ElevatedButton.icon(
            onPressed: _isSaving ? null : _submitReview,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : const Icon(Icons.send_rounded, color: Colors.white),
            label: Text(
              _isSaving ? 'Gönderiliyor...' : 'Yorumu Gönder',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: const Column(
        children: [
          Text('🌟', style: TextStyle(fontSize: 32)),
          SizedBox(height: 8),
          Text('Teşekkürler!',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.green)),
          SizedBox(height: 4),
          Text('Yorumunuz başarıyla kaydedildi.',
              style: TextStyle(
                  color: Colors.green, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildAlreadyReviewedBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, color: Colors.blue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bu işletmeye daha önce yorum bıraktınız. Teşekkürler!',
              style:
                  TextStyle(color: Colors.blue, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(ReviewModel r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  (r.userName ?? 'A')[0].toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 14),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.userName ?? 'Anonim',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppColors.textPrimary)),
                    Text(
                      '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint),
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(
                    5,
                    (i) => Icon(
                          i < r.rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: const Color(0xFFFFC107),
                          size: 16,
                        )),
              ),
            ],
          ),
          if (r.comment != null && r.comment!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(r.comment!,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                    height: 1.4)),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyReviews() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: const Column(
        children: [
          Text('💬', style: TextStyle(fontSize: 32)),
          SizedBox(height: 8),
          Text('Henüz yorum yok',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          SizedBox(height: 4),
          Text('İlk yorumu siz yapın!',
              style:
                  TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  String _ratingLabel(int r) {
    const labels = {
      1: 'Kötü 😞',
      2: 'İdare eder 😐',
      3: 'İyi 🙂',
      4: 'Çok iyi 😊',
      5: 'Mükemmel 🤩'
    };
    return labels[r] ?? '';
  }
}

// ─── Yardımcı Widget ─────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoCard({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
