import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../config/turkey_locations.dart';

class AddressData {
  final String province;
  final String district;
  final String openAddress;
  const AddressData({required this.province, required this.district, required this.openAddress});
}

class AddressPicker extends StatefulWidget {
  final AddressData? initial;
  final ValueChanged<AddressData> onChanged;
  const AddressPicker({super.key, this.initial, required this.onChanged});

  @override
  State<AddressPicker> createState() => _AddressPickerState();
}

class _AddressPickerState extends State<AddressPicker> {
  String? _province;
  String? _district;
  final _openCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _province = widget.initial!.province;
      _district = widget.initial!.district;
      _openCtrl.text = widget.initial!.openAddress;
    }
  }

  void _notify() {
    if (_province != null && _district != null) {
      widget.onChanged(AddressData(province: _province!, district: _district!, openAddress: _openCtrl.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: _province,
          decoration: InputDecoration(labelText: 'İl', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          items: TurkeyLocations.provinces.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
          onChanged: (v) { setState(() { _province = v; _district = null; }); _notify(); },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _district,
          decoration: InputDecoration(labelText: 'İlçe', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          items: TurkeyLocations.getDistricts(_province ?? '').map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
          onChanged: (v) { setState(() => _district = v); _notify(); },
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _openCtrl,
          decoration: InputDecoration(labelText: 'Açık Adres', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          maxLines: 2,
          onChanged: (_) => _notify(),
        ),
      ],
    );
  }
}
