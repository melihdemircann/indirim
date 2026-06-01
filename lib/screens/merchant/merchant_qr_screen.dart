import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../config/theme.dart';
import '../../models/listing_model.dart';
import '../../services/database_service.dart';

class MerchantQrScreen extends StatefulWidget {
  final ListingModel listing;

  const MerchantQrScreen({super.key, required this.listing});

  @override
  State<MerchantQrScreen> createState() => _MerchantQrScreenState();
}

class _MerchantQrScreenState extends State<MerchantQrScreen> {
  final _dbService = DatabaseService();

  int _scanCount = 0;
  int? _stockRemaining;

  String get _qrData => 'indirimmi://qr/${widget.listing.id}';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final count = await _dbService.getQrScanCount(widget.listing.id);
    if (mounted) {
      setState(() {
        _scanCount = count;
        _stockRemaining = widget.listing.stockRemaining;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasStock = widget.listing.stockQuantity != null;
    final outOfStock = hasStock && (_stockRemaining ?? 0) <= 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('İlan QR Kodu'),
        backgroundColor: AppColors.merchantPrimary,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // İlan bilgisi
            Text(
              widget.listing.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bu QR kodu müşterilerinize gösterin veya dükkanınıza asın.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 30),

            // QR Kod kartı
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withAlpha(20),
                      blurRadius: 20,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                children: [
                  Opacity(
                    opacity: outOfStock ? 0.35 : 1.0,
                    child: QrImageView(
                      data: _qrData,
                      version: QrVersions.auto,
                      size: 240,
                      eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square, color: AppColors.merchantPrimary),
                      dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Color(0xFF1A1A1A)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: outOfStock ? Colors.red.shade50 : AppColors.merchantLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      outOfStock ? '⛔ Stok Tükendi' : 'İndirim QR Kodu',
                      style: TextStyle(
                          color: outOfStock ? Colors.red : AppColors.merchantPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // İstatistikler
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Okutma',
                    value: _scanCount.toString(),
                    icon: Icons.qr_code_scanner_rounded,
                    color: AppColors.merchantPrimary,
                  ),
                ),
                if (hasStock) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      title: 'Kalan Stok',
                      value: '$_stockRemaining / ${widget.listing.stockQuantity}',
                      icon: Icons.inventory_2_rounded,
                      color: outOfStock ? Colors.red : AppColors.merchantPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
