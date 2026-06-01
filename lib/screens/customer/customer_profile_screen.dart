import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/listing_model.dart';
import 'location_settings_screen.dart';
import 'listing_detail_screen.dart';

class CustomerProfileScreen extends StatefulWidget {
  final VoidCallback? onSignOut;
  const CustomerProfileScreen({super.key, this.onSignOut});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen>
    with SingleTickerProviderStateMixin {
  final _authService = AuthService();
  final _dbService = DatabaseService();

  late TabController _tabController;

  String _userName = '';
  String _userEmail = '';
  String? _province;
  String? _district;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final profile = await _authService.getCurrentProfile();
    final user = _authService.currentUser;
    if (user != null) {
      final userData = await _dbService.getUserProfile(user.id);
      if (mounted) {
        setState(() {
          _userName = profile?.fullName ?? 'Kullanıcı';
          _userEmail = user.email ?? '';
          _province = userData?['province'];
          _district = userData?['district'];
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openLocationSettings() async {
    final result = await Navigator.push<Map<String, dynamic?>>(
      context,
      MaterialPageRoute(builder: (_) => LocationSettingsScreen(currentProvince: _province, currentDistrict: _district)),
    );
    if (result != null) {
      setState(() {
        _province = result['province'] as String?;
        _district = result['district'] as String?;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          // Header
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                begin: Alignment.topLeft, end: Alignment.bottomRight)),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(children: [
              // Avatar + bilgi
              Row(children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white.withOpacity(0.25),
                  child: Text(
                    _userName.isNotEmpty ? _userName[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_userName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(_userEmail, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: _openLocationSettings,
                    child: Row(children: [
                      const Icon(Icons.location_on_rounded, color: Colors.white70, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        _province != null && _province!.isNotEmpty ? '$_province' : 'Bölge seç',
                        style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const Icon(Icons.edit_rounded, color: Colors.white54, size: 12),
                    ]),
                  ),
                ])),
              ]),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                indicatorColor: Colors.white,
                tabs: const [
                  Tab(icon: Icon(Icons.settings_rounded, size: 18), text: 'Ayarlar'),
                  Tab(icon: Icon(Icons.history_rounded, size: 18), text: 'Geçmiş'),
                ],
              ),
            ]),
          ),
          // Tab içeriği
          Expanded(child: TabBarView(controller: _tabController, children: [
            _buildSettingsTab(),
            _buildHistoryTab(),
          ])),
        ]),
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Konum kartı
        _SectionTitle('📍 Konumum'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _openLocationSettings,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
            child: Row(children: [
              Container(width: 46, height: 46,
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 24)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  _province != null && _province!.isNotEmpty ? _province! : 'Bölge seçilmedi',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary)),
                if (_district != null && _district!.isNotEmpty && _district != 'Tümü')
                  Text(_district!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                if (_province == null || _province!.isEmpty)
                  const Text('Yakınımdaki fırsatları görmek için seç',
                    style: TextStyle(fontSize: 12, color: AppColors.textHint, fontWeight: FontWeight.w500)),
              ])),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ]),
          ),
        ),

        const SizedBox(height: 24),
        _SectionTitle('⚙️ Hesap'),
        const SizedBox(height: 8),
        _SettingsTile(icon: Icons.notifications_none_rounded, iconColor: Colors.blue, label: 'Bildirimler',
          onTap: () => _showComingSoon('Bildirimler')),
        _SettingsTile(icon: Icons.security_rounded, iconColor: Colors.green, label: 'Güvenlik',
          onTap: () => _showComingSoon('Güvenlik')),
        _SettingsTile(icon: Icons.help_outline_rounded, iconColor: Colors.orange, label: 'Yardım & Destek',
          onTap: () => _showComingSoon('Yardım & Destek')),
        _SettingsTile(icon: Icons.info_outline_rounded, iconColor: Colors.purple, label: 'Hakkında',
          onTap: () => _showComingSoon('Hakkında')),

        const SizedBox(height: 24),
        GestureDetector(
          onTap: widget.onSignOut,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
            child: Row(children: [
              Container(width: 46, height: 46,
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.logout_rounded, color: Colors.red.shade400, size: 22)),
              const SizedBox(width: 14),
              Text('Çıkış Yap', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.red.shade400)),
            ]),
          ),
        ),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _buildHistoryTab() {
    final userId = _authService.currentUser?.id;
    if (userId == null) {
      return const Center(child: Text('Giriş yapılmamış'));
    }
    return FutureBuilder<List<ListingModel>>(
      future: _dbService.getUserScannedListings(userId),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }
        final listings = snap.data ?? [];
        if (listings.isEmpty) {
          return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('📋', style: TextStyle(fontSize: 48)),
            SizedBox(height: 16),
            Text('Henüz kullanılan indirim yok', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            SizedBox(height: 8),
            Text('QR kodu okutarak indirim kullandıkça\nburada görünecek.', style: TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
          ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          itemCount: listings.length,
          itemBuilder: (_, i) {
            final l = listings[i];
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
                child: Row(children: [
                  Container(width: 44, height: 44,
                    decoration: BoxDecoration(color: l.isExpired ? AppColors.background : AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                    child: Center(child: Text('%${l.discountPercentage}',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: l.isExpired ? AppColors.textHint : AppColors.primary)))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
                    Text(l.businessName, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                  ])),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: l.isExpired ? Colors.grey.shade100 : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8)),
                    child: Text(l.isExpired ? 'Sona Erdi' : 'Aktif',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                        color: l.isExpired ? AppColors.textHint : AppColors.primary))),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  void _showComingSoon(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title yakında hizmetinizde!'), behavior: SnackBarBehavior.floating));
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary));
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;
  const _SettingsTile({required this.icon, required this.iconColor, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
        child: Row(children: [
          Container(width: 38, height: 38,
            decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 20)),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary))),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
        ]),
      ),
    );
  }
}
