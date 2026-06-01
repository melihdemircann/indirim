import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../config/turkey_locations.dart';
import '../../config/category_utils.dart';
import '../../models/business_hours_model.dart';
import '../../services/database_service.dart';
import '../../widgets/address_picker.dart';

class BusinessProfileScreen extends StatefulWidget {
  final String businessId;
  final ValueChanged<String>? onCategoryChanged;

  const BusinessProfileScreen({
    super.key,
    required this.businessId,
    this.onCategoryChanged,
  });

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _dbService = DatabaseService();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _province = '';
  String _district = '';
  String _openAddress = '';
  List<BusinessHoursModel> _hours = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String _selectedCategory = 'Fırın';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final profile = await _dbService.getBusinessProfile(widget.businessId);
      if (profile != null) {
        _nameCtrl.text = profile['name'] ?? '';
        _phoneCtrl.text = profile['phone'] ?? '';
        _descCtrl.text = profile['description'] ?? '';
        // Eski "Market" değerini yeni listeye göre düzelt
        final rawCat = profile['category'] ?? 'Fırın';
        final cats = AppConstants.categories.map((c) => c['name']!).toList();
        _selectedCategory = cats.contains(rawCat) ? rawCat : 'Diğer';
        _parseAddress(profile['address'] ?? '');
      }

      var hours = await _dbService.getBusinessHours(widget.businessId);
      if (hours.isEmpty) {
        hours = List.generate(7, (i) => BusinessHoursModel(
          id: 'local_$i', businessId: widget.businessId, dayOfWeek: i,
          isOpen: i < 6, openTime: '09:00', closeTime: '18:00',
        ));
      }
      setState(() {
        _hours = hours;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  void _parseAddress(String raw) {
    if (raw.contains(', ')) {
      final parts = raw.split(', ');
      if (parts.length >= 3) {
        _openAddress = parts[0];
        _district = parts[1];
        _province = parts[2];
      }
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final fullAddress = '$_openAddress, $_district, $_province';
    try {
      await _dbService.updateBusinessProfile(widget.businessId, {
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'address': fullAddress,
        'description': _descCtrl.text.trim(),
        'category': _selectedCategory,
      });
      widget.onCategoryChanged?.call(_selectedCategory);
    } catch (_) {}
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✓ Kaydedildi')));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true, backgroundColor: AppColors.primary, automaticallyImplyLeading: false,
          title: const Text('İşletme Bilgileri', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          actions: [
            if (_isSaving) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
            else TextButton(onPressed: _save, child: const Text('Kaydet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildField(_nameCtrl, 'İşletme Adı', Icons.storefront_outlined),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    prefixIcon: Icon(CategoryUtils.getIcon(_selectedCategory), color: AppColors.merchantPrimary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: AppConstants.categories.map((c) {
                    final name = c['name']!;
                    return DropdownMenuItem(value: name, child: Row(children: [
                      Icon(CategoryUtils.getIcon(name), color: CategoryUtils.getColor(name), size: 18),
                      const SizedBox(width: 10), Text(name),
                    ]));
                  }).toList(),
                  onChanged: (v) => setState(() => _selectedCategory = v!),
                ),
                const SizedBox(height: 12),
                AddressPicker(
                  initial: _province.isNotEmpty ? AddressData(province: _province, district: _district, openAddress: _openAddress) : null,
                  onChanged: (a) => setState(() { _province = a.province; _district = a.district; _openAddress = a.openAddress; }),
                ),
                const SizedBox(height: 12),
                _buildField(_phoneCtrl, 'Telefon', Icons.phone_outlined),
                const SizedBox(height: 12),
                _buildField(_descCtrl, 'Açıklama', Icons.notes_rounded, maxLines: 3),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {int maxLines = 1}) {
    return TextFormField(
      controller: ctrl, maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon, color: AppColors.merchantPrimary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
