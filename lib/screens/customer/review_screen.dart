import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/review_model.dart';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';

/// Müşteri yorum ve puan bırakma ekranı.
/// QR kullanıldıktan sonra otomatik açılır.
class ReviewScreen extends StatefulWidget {
  final String businessId;
  final String businessName;
  final String? listingId;

  const ReviewScreen({
    super.key,
    required this.businessId,
    required this.businessName,
    this.listingId,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _dbService = DatabaseService();
  final _authService = AuthService();
  final _commentController = TextEditingController();

  int _selectedRating = 5;
  bool _isSaving = false;
  bool _alreadyReviewed = false;
  bool _submitted = false;
  List<ReviewModel> _reviews = [];
  double _avgRating = 0;
  bool _isLoadingReviews = true;

  @override
  void initState() {
    super.initState();
    _checkAndLoad();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _checkAndLoad() async {
    final user = _authService.currentUser;
    if (user != null) {
      final reviewed = await _dbService.hasUserReviewed(
        businessId: widget.businessId,
        userId: user.id,
      );
      setState(() => _alreadyReviewed = reviewed);
    }
    await _loadReviews();
  }

  Future<void> _loadReviews() async {
    setState(() => _isLoadingReviews = true);
    final reviews = await _dbService.getBusinessReviews(widget.businessId);
    final summary = await _dbService.getBusinessRatingSummary(widget.businessId);
    if (mounted) {
      setState(() {
        _reviews = reviews;
        _avgRating = (summary['average'] as num).toDouble();
        _isLoadingReviews = false;
      });
    }
  }

  Future<void> _submitReview() async {
    final user = _authService.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    await _dbService.addReview(
      businessId: widget.businessId,
      listingId: widget.listingId,
      userId: user.id,
      rating: _selectedRating,
      comment: _commentController.text.trim().isEmpty
          ? null
          : _commentController.text.trim(),
    );

    await _loadReviews();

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
      appBar: AppBar(
        title: const Text('Değerlendirme'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başarı mesajı
            if (_submitted)
              _buildSuccessBanner()
            else if (_alreadyReviewed)
              _buildAlreadyReviewedBanner()
            else
              _buildReviewForm(),

            const SizedBox(height: 24),

            // Ortalama puan
            _buildRatingSummary(),

            const SizedBox(height: 20),

            // Yorumlar listesi
            const Text(
              'Müşteri Yorumları',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),

            if (_isLoadingReviews)
              const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
            else if (_reviews.isEmpty)
              _buildEmptyReviews()
            else
              ..._reviews.map((r) => _buildReviewCard(r)),

            const SizedBox(height: 30),
          ],
        ),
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.store_rounded,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Deneyimin Nasıldı?',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    Text(widget.businessName,
                        style: TextStyle(
                            fontSize: 14,
                            color: AppColors.primary.withOpacity(0.8),
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 32, thickness: 1),

          const SizedBox(height: 20),

          // Yıldız seçimi
          const Text('Puanınız',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 10),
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

          const SizedBox(height: 16),

          // Yorum alanı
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

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: _isSaving ? null : _submitReview,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Column(
        children: [
          const Text('🌟', style: TextStyle(fontSize: 36)),
          const SizedBox(height: 10),
          const Text(
            'Teşekkürler!',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.green),
          ),
          const SizedBox(height: 4),
          const Text(
            'Yorumunuz başarıyla kaydedildi.',
            style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildAlreadyReviewedBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: Colors.blue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bu işletmeye daha önce yorum bıraktınız.',
              style: TextStyle(
                  color: Colors.blue, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSummary() {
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
                final count =
                    _reviews.where((r) => r.rating == star).length;
                final ratio =
                    _reviews.isEmpty ? 0.0 : count / _reviews.length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Text('$star',
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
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
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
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
                      fontSize: 15),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.userName ?? 'Anonim Kullanıcı',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint, fontWeight: FontWeight.w500),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Text('💬', style: TextStyle(fontSize: 32)),
          SizedBox(height: 8),
          Text('Henüz yorum yok',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          SizedBox(height: 4),
          Text('İlk yorumu siz yapın!',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  String _ratingLabel(int r) {
    const labels = {1: 'Kötü 😞', 2: 'İdare eder 😐', 3: 'İyi 🙂', 4: 'Çok iyi 😊', 5: 'Mükemmel 🤩'};
    return labels[r] ?? '';
  }
}
