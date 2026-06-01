import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../config/turkey_locations.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';

class LocationSettingsScreen extends StatefulWidget {
  final String? currentProvince;
  final String? currentDistrict;
  final VoidCallback? onLocationSaved;

  const LocationSettingsScreen({
    super.key,
    this.currentProvince,
    this.currentDistrict,
    this.onLocationSaved,
  });

  @override
  State<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen> {
  final _authService = AuthService();
  final _dbService = DatabaseService();

  String? _selectedProvince;
  String? _selectedDistrict;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedProvince = widget.currentProvince;
    _selectedDistrict = widget.currentDistrict;
  }

  List<String> get _districts {
    if (_selectedProvince == null) return [];
    return ['Tümü', ...TurkeyLocations.getDistricts(_selectedProvince!)];
  }

  Future<void> _save() async {
    if (_selectedProvince == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir il seçin')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final user = _authService.currentUser;
    if (user != null) {
      await _dbService.updateUserLocation(
        userId: user.id,
        province: _selectedProvince!,
        district: _selectedDistrict ?? 'Tümü',
      );
    }
    setState(() => _isSaving = false);
    if (mounted) {
      widget.onLocationSaved?.call();
      Navigator.pop(context, {
        'province': _selectedProvince,
        'district': _selectedDistrict ?? 'Tümü',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bölgemi Seç'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Açıklama kartı
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('📍', style: TextStyle(fontSize: 36)),
                  const SizedBox(height: 12),
                  const Text(
                    'Bölgeni seç, yakınındaki\nfırsatları gör!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Seçtiğin il ve ilçeye göre ilanlar filtrelenecek.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // İl seçimi
            const Text(
              'İl Seçin',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider, width: 1.5),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedProvince,
                  hint: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Şehrinizi seçin...', style: TextStyle(color: AppColors.textHint)),
                  ),
                  isExpanded: true,
                  icon: const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                  ),
                  borderRadius: BorderRadius.circular(14),
                  items: TurkeyLocations.provinces.map((p) {
                    return DropdownMenuItem(
                      value: p,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(p, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedProvince = val;
                      _selectedDistrict = null;
                    });
                  },
                ),
              ),
            ),

            if (_selectedProvince != null) ...[
              const SizedBox(height: 24),
              const Text(
                'İlçe Seçin',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider, width: 1.5),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedDistrict,
                    hint: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('İlçe seçin (isteğe bağlı)...', style: TextStyle(color: AppColors.textHint)),
                    ),
                    isExpanded: true,
                    icon: const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    items: _districts.map((d) {
                      return DropdownMenuItem(
                        value: d,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            d == 'Tümü' ? '📍 Tüm İlçeler' : d,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedDistrict = val),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 40),

            // Kaydet butonu
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Bölgemi Kaydet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 16),

            // Tüm bölge
            Center(
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _selectedProvince = null;
                    _selectedDistrict = null;
                  });
                  // Tümünü kaydet
                  final user = _authService.currentUser;
                  if (user != null) {
                    _dbService.updateUserLocation(
                      userId: user.id,
                      province: '',
                      district: '',
                    );
                  }
                  Navigator.pop(context, {'province': null, 'district': null});
                },
                child: const Text(
                  'Tüm bölgeleri göster',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
