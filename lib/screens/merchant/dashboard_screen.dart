import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/listing_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import 'create_listing_screen.dart';
import 'business_profile_screen.dart';
import 'merchant_profile_screen.dart';
import 'merchant_analytics_screen.dart';

class MerchantDashboardScreen extends StatefulWidget {
  const MerchantDashboardScreen({super.key});

  @override
  State<MerchantDashboardScreen> createState() => _MerchantDashboardScreenState();
}

class _MerchantDashboardScreenState extends State<MerchantDashboardScreen> {
  final _authService = AuthService();
  final _dbService = DatabaseService();

  int _currentTab = 0;
  List<ListingModel> _listings = [];
  bool _isLoading = true;
  String? _businessId;
  String _merchantName = '';
  String _businessCategory = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final profile = await _authService.getCurrentProfile();
    setState(() => _merchantName = profile?.fullName ?? 'Esnaf');
    final uid = _authService.currentUser?.id;
    if (uid != null) {
      _businessId = await _dbService.getBusinessId(uid);
      if (_businessId != null) {
        final biz = await _dbService.getBusinessProfile(_businessId!);
        if (biz != null) setState(() => _businessCategory = biz['category'] ?? '');
        await _loadListings();
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _loadListings() async {
    if (_businessId == null) return;
    setState(() => _isLoading = true);
    final listings = await _dbService.getMerchantListings(_businessId!);
    setState(() { _listings = listings; _isLoading = false; });
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  Future<void> _goCreateListing() async {
    if (_businessId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('📋 İlan oluşturmadan önce işletme profilinizi tamamlayın.'),
        behavior: SnackBarBehavior.floating,
      ));
      setState(() => _currentTab = 3);
      return;
    }
    final result = await Navigator.push(context, MaterialPageRoute(
      builder: (_) => CreateListingScreen(businessId: _businessId, defaultCategory: _businessCategory),
    ));
    if (result == true) _loadListings();
  }

  Future<void> _deleteListing(String id) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('İlanı sil?'),
      content: const Text('Bu işlem geri alınamaz.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sil', style: TextStyle(color: Colors.red))),
      ],
    ));
    if (ok == true) { await _dbService.deleteListing(id); _loadListings(); }
  }

  Future<void> _toggleListing(String id, bool current) async {
    await _dbService.toggleListing(id, !current);
    _loadListings();
  }

  Future<void> _showRepublishDialog(ListingModel l) async {
    DateTime newEnd = DateTime.now().add(const Duration(days: 7));
    final stockCtrl = TextEditingController(text: l.stockQuantity?.toString() ?? '');
    bool hasStock = l.stockQuantity != null;

    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Yeniden Yayınla', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          const Text('Yeni Bitiş Tarihi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(context: ctx, initialDate: newEnd,
                firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
              if (picked != null) setS(() => newEnd = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.merchantPrimary),
                const SizedBox(width: 8),
                Text(DateFormat('d MMM yyyy', 'tr').format(newEnd), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Text('Stok sınırı', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const Spacer(),
            Switch(value: hasStock, activeColor: AppColors.merchantPrimary, onChanged: (v) => setS(() => hasStock = v)),
          ]),
          if (hasStock) TextField(controller: stockCtrl, keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Adet', isDense: true)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              await _dbService.republishListing(
                listingId: l.id,
                newEndDate: newEnd,
                newStockQuantity: hasStock ? int.tryParse(stockCtrl.text) : null,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _loadListings();
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('✅ İlan yeniden yayınlandı!'), backgroundColor: AppColors.merchantPrimary));
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.merchantPrimary),
            child: const Text('Yayınla', style: TextStyle(color: Colors.white)),
          ),
        ],
      );
    }));
  }

  @override
  Widget build(BuildContext context) {
    // Yeni esnaf: businessId yok → setup ekranı göster
    if (!_isLoading && _businessId == null) {
      return _buildSetupScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.merchantPrimary))
            : IndexedStack(index: _currentTab, children: [
                _buildPanelTab(),
                _buildListingsTab(),
                MerchantAnalyticsScreen(businessId: _businessId!, listings: _listings),
                BusinessProfileScreen(businessId: _businessId!,
                    onCategoryChanged: (cat) => setState(() => _businessCategory = cat)),
                MerchantProfileScreen(merchantName: _merchantName, onSignOut: _signOut),
              ]),
      ),
      bottomNavigationBar: _isLoading ? null : _buildNavBar(),
    );
  }

  // Yeni esnaf kurulum ekranı
  Widget _buildSetupScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(gradient: LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF0D47A1)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            child: Row(children: [
              Container(width: 48, height: 48,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.store_rounded, color: Colors.white, size: 26)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_merchantName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                const Text('Esnaf Paneli', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
              IconButton(onPressed: _signOut, icon: const Icon(Icons.logout_rounded, color: Colors.white60, size: 20)),
            ]),
          ),
          Expanded(child: Center(child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 90, height: 90,
                decoration: BoxDecoration(color: AppColors.merchantLight, shape: BoxShape.circle),
                child: const Icon(Icons.storefront_rounded, size: 44, color: AppColors.merchantPrimary)),
              const SizedBox(height: 24),
              const Text('İşletme Profilinizi Oluşturun', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textPrimary), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              const Text('İlan oluşturabilmek için önce işletme bilgilerinizi girmeniz gerekiyor.', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500, height: 1.5), textAlign: TextAlign.center),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () async {
                  final uid = _authService.currentUser?.id;
                  if (uid == null) return;
                  // İşletme yoksa oluştur
                  await _dbService.upsertBusiness(ownerId: uid, name: _merchantName, category: 'Diğer');
                  _businessId = await _dbService.getBusinessId(uid);
                  if (_businessId != null) await _loadListings();
                  setState(() {});
                },
                icon: const Icon(Icons.add_business_rounded, color: Colors.white),
                label: const Text('İşletme Profili Oluştur', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.merchantPrimary,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ]),
          ))),
        ]),
      ),
    );
  }

  Widget _buildNavBar() {
    return CurvedNavigationBar(
      backgroundColor: Colors.transparent,
      color: AppColors.merchantPrimary,
      buttonBackgroundColor: AppColors.merchantPrimary,
      height: 60,
      index: _currentTab,
      animationDuration: const Duration(milliseconds: 300),
      items: const [
        Icon(Icons.dashboard_rounded, color: Colors.white),
        Icon(Icons.local_offer_rounded, color: Colors.white),
        Icon(Icons.bar_chart_rounded, color: Colors.white),
        Icon(Icons.store_rounded, color: Colors.white),
        Icon(Icons.person_rounded, color: Colors.white),
      ],
      onTap: (index) => setState(() => _currentTab = index),
    );
  }

  Widget _buildPanelTab() {
    return RefreshIndicator(
      onRefresh: _loadListings,
      color: AppColors.merchantPrimary,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: _buildHeader()),
        SliverToBoxAdapter(child: _buildStatsRow()),
        SliverToBoxAdapter(child: _buildQuickActions()),
        SliverToBoxAdapter(child: _buildRecentSection()),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ]),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        colors: [Color(0xFF1565C0), Color(0xFF0D47A1)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      padding: const EdgeInsets.fromLTRB(20, 24, 16, 28),
      child: Row(children: [
        Container(width: 48, height: 48,
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.store_rounded, color: Colors.white, size: 26)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_merchantName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          if (_businessCategory.isNotEmpty)
            Text(_businessCategory, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
        ])),
        IconButton(onPressed: _signOut, icon: const Icon(Icons.logout_rounded, color: Colors.white60, size: 20)),
      ]),
    );
  }

  Widget _buildStatsRow() {
    final active = _listings.where((l) => l.isActive && !l.isExpired).length;
    final expired = _listings.where((l) => l.isExpired).length;
    final paused = _listings.where((l) => !l.isActive && !l.isExpired).length;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF0D47A1)])),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Row(children: [
        _StatCard(label: 'Aktif', value: active.toString(), icon: Icons.local_offer_rounded, color: const Color(0xFF4CAF50)),
        const SizedBox(width: 8),
        _StatCard(label: 'Beklemede', value: paused.toString(), icon: Icons.pause_circle_rounded, color: Colors.orange),
        const SizedBox(width: 8),
        _StatCard(label: 'Sona Eren', value: expired.toString(), icon: Icons.timer_off_rounded, color: Colors.red.shade300),
      ]),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(children: [
        Expanded(child: _QuickAction(icon: Icons.add_circle_rounded, label: 'Yeni İlan', color: AppColors.merchantPrimary, onTap: _goCreateListing)),
        const SizedBox(width: 8),
        Expanded(child: _QuickAction(icon: Icons.bar_chart_rounded, label: 'Analizler', color: const Color(0xFF7B1FA2), onTap: () => setState(() => _currentTab = 2))),
        const SizedBox(width: 8),
        Expanded(child: _QuickAction(icon: Icons.local_offer_rounded, label: 'İlanlarım', color: const Color(0xFF00897B), onTap: () => setState(() => _currentTab = 1))),
      ]),
    );
  }

  Widget _buildRecentSection() {
    final recent = _listings.where((l) => l.isActive && !l.isExpired).take(3).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Aktif İlanlar', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        if (_isLoading) const Center(child: CircularProgressIndicator())
        else if (recent.isEmpty) _buildEmptyCard()
        else ...recent.map((l) => _buildListingTile(l)),
      ]),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
      child: Column(children: [
        const Icon(Icons.inventory_2_outlined, size: 40, color: AppColors.textHint),
        const SizedBox(height: 12),
        const Text('Henüz aktif ilan yok', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _goCreateListing,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.merchantPrimary),
          child: const Text('İlan Oluştur', style: TextStyle(color: Colors.white))),
      ]),
    );
  }

  // --- LISTINGS TAB (Aktif + Sona Erenler sekmeleri) ---
  Widget _buildListingsTab() {
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        Container(
          color: AppColors.merchantPrimary,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(children: [
                Expanded(child: Text('İlanlarım (${_listings.length})',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18))),
                IconButton(onPressed: _goCreateListing,
                  icon: const Icon(Icons.add_rounded, color: Colors.white)),
              ]),
            ),
            const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: Colors.white,
              tabs: [
                Tab(icon: Icon(Icons.local_offer_rounded, size: 18), text: 'Aktif'),
                Tab(icon: Icon(Icons.history_rounded, size: 18), text: 'Geçmiş'),
              ],
            ),
          ]),
        ),
        Expanded(child: TabBarView(children: [
          _buildActiveListings(),
          _buildExpiredListings(),
        ])),
      ]),
    );
  }

  Widget _buildActiveListings() {
    final active = _listings.where((l) => !l.isExpired).toList();
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (active.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(32), child: _buildEmptyCard()));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: active.length,
      itemBuilder: (_, i) => _buildListingTile(active[i]),
    );
  }

  Widget _buildExpiredListings() {
    final expired = _listings.where((l) => l.isExpired).toList();
    if (expired.isEmpty) {
      return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('🎉', style: TextStyle(fontSize: 40)),
        SizedBox(height: 12),
        Text('Sona eren ilan yok', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: expired.length,
      itemBuilder: (_, i) => _buildListingTile(expired[i], isExpired: true),
    );
  }

  Widget _buildListingTile(ListingModel l, {bool isExpired = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: l.isExpired ? AppColors.divider : l.isActive ? AppColors.merchantLight : AppColors.divider,
          width: 1.5),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: l.isExpired ? AppColors.background : AppColors.merchantLight,
            borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text('%${l.discountPercentage}',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13,
              color: l.isExpired ? AppColors.textHint : AppColors.merchantPrimary))),
        ),
        title: Text(l.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14,
          color: l.isExpired ? AppColors.textHint : AppColors.textPrimary)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.isExpired ? 'Süresi doldu' : '${l.daysLeft} gün kaldı',
            style: const TextStyle(fontSize: 12)),
          if (l.originalPrice != null)
            Text('${l.originalPrice!.toStringAsFixed(0)} ₺', style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
          if (l.stockQuantity != null)
            Text('Stok: ${l.stockRemaining ?? 0}/${l.stockQuantity}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ]),
        trailing: isExpired
            ? TextButton.icon(
                onPressed: () => _showRepublishDialog(l),
                icon: const Icon(Icons.replay_rounded, size: 16),
                label: const Text('Yeniden Yayınla', style: TextStyle(fontSize: 11)),
                style: TextButton.styleFrom(foregroundColor: AppColors.merchantPrimary),
              )
            : PopupMenuButton<String>(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (v) {
                  if (v == 'toggle') _toggleListing(l.id, l.isActive);
                  if (v == 'delete') _deleteListing(l.id);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'toggle', child: Row(children: [
                    Icon(l.isActive ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                      size: 18, color: AppColors.merchantPrimary),
                    const SizedBox(width: 8),
                    Text(l.isActive ? 'Duraklat' : 'Aktif Et'),
                  ])),
                  const PopupMenuItem(value: 'delete', child: Row(children: [
                    Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Sil', style: TextStyle(color: Colors.red)),
                  ])),
                ],
              ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w600)),
      ]),
    ));
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ]),
      ),
    );
  }
}