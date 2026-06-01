import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../config/theme.dart';
import '../../models/listing_model.dart';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import 'review_screen.dart';

/// Müşteri uygulamasında QR Okuma ekranı.
///
/// Akış:
/// 1. Müşteri ilanı görür → buraya gelir
/// 2. Kamera açılır, müşteri dükkandaki (veya esnafın telefonundaki) QR'ı okutur
/// 3. Doğru QR ise stok düşer + kayıt oluşur
/// 4. Başarılı olunca yorum/puan ekranına yönlendirilir
class CustomerQrScreen extends StatefulWidget {
  final ListingModel listing;

  const CustomerQrScreen({super.key, required this.listing});

  @override
  State<CustomerQrScreen> createState() => _CustomerQrScreenState();
}

class _CustomerQrScreenState extends State<CustomerQrScreen> {
  final _dbService = DatabaseService();
  final _authService = AuthService();
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isProcessing = false;
  bool _used = false;

  String get _expectedQrData => 'indirimmi://qr/${widget.listing.id}';

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _used) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? scannedCode = barcodes.first.rawValue;
    if (scannedCode == null) return;

    if (scannedCode == _expectedQrData) {
      // Doğru QR okutuldu
      await _useDiscount();
    } else if (scannedCode.startsWith('indirimmi://qr/')) {
      // Başka bir ilanın QR kodu
      _showSnack('Bu QR kodu başka bir kampanyaya ait!', isError: true);
      // Yanlış taramada biraz bekle, sürekli hata vermesin
      setState(() => _isProcessing = true);
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _useDiscount() async {
    setState(() => _isProcessing = true);
    // Kamerayı durdur
    _scannerController.stop();

    final userId = _authService.currentUser?.id;
    final success = await _dbService.recordQrScanAndDecrementStock(
      listingId: widget.listing.id,
      businessId: widget.listing.businessId,
      userId: userId,
    );

    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (success) {
      setState(() => _used = true);
      _showSnack('✅ İndirim başarıyla uygulandı!');

      // Yorum ekranına yönlendir
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ReviewScreen(
              businessId: widget.listing.businessId,
              businessName: widget.listing.businessName,
              listingId: widget.listing.id,
            ),
          ),
        );
      }
    } else {
      _showSnack('😔 Bu kampanyanın stoğu tükenmiş olabilir!', isError: true);
      // Hata olduysa tekrar denemeye izin ver
      _scannerController.start();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: isError ? Colors.red.shade400 : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('QR Okut'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // İlan Bilgisi Kartı
          Padding(
            padding: const EdgeInsets.all(20),
            child: _buildListingCard(),
          ),

          // Kamera Alanı
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(20),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (!_used)
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) {
                          return const Center(
                            child: Text(
                              'Kamera başlatılamadı.',
                              style: TextStyle(color: Colors.white),
                            ),
                          );
                        },
                      ),
                    
                    // Tarayıcı Çerçevesi
                    if (!_used)
                      Center(
                        child: Container(
                          width: 250,
                          height: 250,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.primary.withAlpha(150),
                              width: 4,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),

                    // Yükleniyor / Başarılı Overlay
                    if (_isProcessing || _used)
                      Container(
                        color: Colors.black.withAlpha(180),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_used) ...[
                                const Icon(Icons.check_circle_rounded,
                                    color: Colors.green, size: 80),
                                const SizedBox(height: 16),
                                const Text(
                                  'Başarılı!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ] else ...[
                                const CircularProgressIndicator(
                                    color: AppColors.primary, strokeWidth: 4),
                                const SizedBox(height: 16),
                                const Text(
                                  'İşleniyor...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Alt Bilgi
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _used 
                ? 'Yorum ekranına yönlendiriliyorsunuz...'
                : 'İndirimi kullanmak için dükkandaki QR kodu kameraya gösterin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildListingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 12,
              offset: const Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                '%${widget.listing.discountPercentage}',
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.listing.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.listing.businessName,
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
