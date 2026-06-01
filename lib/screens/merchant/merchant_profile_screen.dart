import 'package:flutter/material.dart';
import '../../config/theme.dart';

class MerchantProfileScreen extends StatelessWidget {
  final String merchantName;
  final VoidCallback onSignOut;

  const MerchantProfileScreen({
    super.key,
    required this.merchantName,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true, expandedHeight: 120,
          backgroundColor: const Color(0xFF7B1FA2), automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFF4A148C)])),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.account_circle_rounded, color: Colors.white, size: 48),
                  const SizedBox(height: 8),
                  Text(merchantName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  const Text('Esnaf Hesabı', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildTile(context, Icons.person_outline_rounded, 'Profil Ayarları'),
                _buildTile(context, Icons.notifications_none_rounded, 'Bildirimler'),
                _buildTile(context, Icons.security_rounded, 'Güvenlik'),
                _buildTile(context, Icons.help_outline_rounded, 'Yardım & Destek'),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onSignOut,
                    icon: const Icon(Icons.logout_rounded, color: Colors.red),
                    label: const Text('Çıkış Yap', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTile(BuildContext context, IconData icon, String title) {
    return ListTile(
      leading: Icon(icon, color: AppColors.merchantPrimary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title yakında hizmetinizde!')),
        );
      },
    );
  }
}
