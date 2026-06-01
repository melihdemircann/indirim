import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../config/theme.dart';
import '../../models/listing_model.dart';
import '../../services/database_service.dart';
import '../../services/gemini_service.dart';
import 'merchant_qr_screen.dart';

class MerchantAnalyticsScreen extends StatefulWidget {
  final String businessId;
  final List<ListingModel> listings;

  const MerchantAnalyticsScreen({
    super.key,
    required this.businessId,
    required this.listings,
  });

  @override
  State<MerchantAnalyticsScreen> createState() => _MerchantAnalyticsScreenState();
}

class _MerchantAnalyticsScreenState extends State<MerchantAnalyticsScreen> {
  final _dbService = DatabaseService();
  final _geminiService = GeminiService();

  int _totalScans = 0;
  Map<String, int> _scansByListing = {};
  List<Map<String, dynamic>> _weeklyScans = [];
  bool _isLoading = true;
  String? _aiInsight;
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final total = await _dbService.getTotalQrScans(widget.businessId);
      final byListing = await _dbService.getBusinessQrStats(widget.businessId);
      final weekly = await _dbService.getWeeklyQrScans(widget.businessId);
      if (mounted) {
        setState(() {
          _totalScans = total;
          _scansByListing = byListing;
          _weeklyScans = weekly;
          _isLoading = false;
        });
        _generateAIInsight();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generateAIInsight() async {
    if (widget.listings.isEmpty) return;
    setState(() => _isAnalyzing = true);
    final insight = await _geminiService.getAIAnalyticsInsight(
      listings: widget.listings,
      scanStats: _scansByListing,
    );
    if (mounted) {
      setState(() {
        _aiInsight = insight;
        _isAnalyzing = false;
      });
    }
  }

  List<_DayData> get _weeklyBarData {
    final now = DateTime.now();
    final days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    return days.map((day) {
      final count = _weeklyScans.where((s) {
        final dt = DateTime.parse(s['scanned_at']);
        return dt.year == day.year && dt.month == day.month && dt.day == day.day;
      }).length;
      return _DayData(day: day, count: count);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.merchantPrimary));
    }

    final barData = _weeklyBarData;
    final maxVal = barData.isEmpty ? 0 : barData.map((d) => d.count).reduce((a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: _loadStats,
      color: AppColors.merchantPrimary,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.merchantPrimary,
            title: const Text(
              'İlan Analizleri',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                onPressed: _loadStats,
              ),
            ],
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildAICard(),
                const SizedBox(height: 20),
                _buildStatCards(),
                const SizedBox(height: 20),
                _buildWeeklyChart(barData, maxVal),
                const SizedBox(height: 20),
                const Text(
                  'İlan Bazlı QR Okutma',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                if (widget.listings.isEmpty)
                  _buildEmptyState()
                else
                  ...widget.listings.map((listing) {
                    final count = _scansByListing[listing.id] ?? 0;
                    return _ListingStatRow(
                      listing: listing,
                      scanCount: count,
                      onQrTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => MerchantQrScreen(listing: listing)),
                      ),
                    );
                  }),
                const SizedBox(height: 100),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAICard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1A237E).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFFFFD54F), size: 24),
              const SizedBox(width: 10),
              const Text('AI Strateji Merkezi', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              const Spacer(),
              if (_isAnalyzing) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
            ],
          ),
          const SizedBox(height: 16),
          if (_isAnalyzing)
            const Text('Verileriniz analiz ediliyor...', style: TextStyle(color: Colors.white70, fontSize: 13))
          else if (_aiInsight != null)
            MarkdownBody(
              data: _aiInsight!,
              styleSheet: MarkdownStyleSheet(
                p: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5),
                strong: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.bold),
              ),
            )
          else
            const Text('Veri toplandıkça AI tavsiyeler verecek.', style: TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildStatCards() {
    return Row(
      children: [
        _StatBigCard(
          icon: Icons.qr_code_scanner_rounded,
          label: 'Toplam QR\nOkutma',
          value: _totalScans.toString(),
          color: AppColors.merchantPrimary,
          bgColor: AppColors.merchantLight,
        ),
        const SizedBox(width: 12),
        _StatBigCard(
          icon: Icons.local_offer_rounded,
          label: 'Aktif\nİlan',
          value: widget.listings.where((l) => l.isActive && !l.isExpired).length.toString(),
          color: const Color(0xFF00897B),
          bgColor: const Color(0xFFE0F2F1),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(List<_DayData> barData, int maxVal) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Son 7 Gün QR Okutma', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: barData.map((d) {
                final ratio = maxVal > 0 ? d.count / maxVal : 0.0;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (d.count > 0) Text('${d.count}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Container(
                        height: 80 * ratio + (d.count > 0 ? 6 : 3),
                        decoration: BoxDecoration(color: AppColors.merchantPrimary, borderRadius: BorderRadius.circular(6)),
                      ),
                      const SizedBox(height: 4),
                      Text(['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][d.day.weekday - 1], style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(child: Text('Henüz ilan yok.'));
  }
}

class _DayData {
  final DateTime day;
  final int count;
  _DayData({required this.day, required this.count});
}

class _StatBigCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bgColor;
  const _StatBigCard({required this.icon, required this.label, required this.value, required this.color, required this.bgColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _ListingStatRow extends StatelessWidget {
  final ListingModel listing;
  final int scanCount;
  final VoidCallback onQrTap;
  const _ListingStatRow({required this.listing, required this.scanCount, required this.onQrTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(listing.title),
      subtitle: Text('$scanCount okutma'),
      trailing: IconButton(icon: const Icon(Icons.qr_code), onPressed: onQrTap),
    );
  }
}
