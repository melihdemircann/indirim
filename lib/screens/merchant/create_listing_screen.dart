import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../config/category_utils.dart';
import '../../services/database_service.dart';
import '../../services/gemini_service.dart';

class CreateListingScreen extends StatefulWidget {
  final String? businessId;
  final String? defaultCategory;
  const CreateListingScreen({super.key, this.businessId, this.defaultCategory});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _discountController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _discountedPriceController = TextEditingController();
  final _stockController = TextEditingController();
  final _dbService = DatabaseService();
  final _geminiService = GeminiService();
  final _stt = SpeechToText();

  bool _isLoading = false;
  bool _isListening = false;
  bool _isAiProcessing = false;
  bool _hasStock = false; // Stok sınırı var mı?

  String _lastWords = '';
  String? _aiQuestion; // AI'ın sorduğu soru
  Map<String, dynamic> _collectedData = {}; // Turlar arası biriken veri
  List<_AiMessage> _aiConversation = []; // Sohbet geçmişi

  late String _selectedCategory;
  final DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 3));
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final cats = AppConstants.categories.map((c) => c['name']!).toList();
    final def = widget.defaultCategory ?? '';
    _selectedCategory = cats.contains(def) ? def : 'Fırın';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _discountController.dispose();
    _originalPriceController.dispose();
    _discountedPriceController.dispose();
    _stockController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ─── MANUEL KAYDET ───────────────────────────────────────

  Future<void> _saveListing() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final origPrice = double.tryParse(_originalPriceController.text);
      final discPrice = double.tryParse(_discountedPriceController.text);
      // İndirimli fiyat girilmemişse orijinal fiyattan hesapla
      final discPct = int.tryParse(_discountController.text) ?? 0;
      final calcDiscounted = discPrice ?? (origPrice != null && discPct > 0
          ? origPrice * (1 - discPct / 100)
          : null);
      await _dbService.createListing(
        businessId: widget.businessId!,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        discountPercentage: discPct,
        originalPrice: origPrice,
        discountedPrice: calcDiscounted,
        category: _selectedCategory,
        startDate: _startDate,
        endDate: _endDate,
        stockQuantity: _hasStock && _stockController.text.isNotEmpty
            ? int.tryParse(_stockController.text)
            : null,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İlan oluşturulurken hata oluştu.')),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  // ─── AI SESLI ────────────────────────────────────────────

  Future<void> _startListening() async {
    final available = await _stt.initialize(
      onError: (_) {},
      onStatus: (_) {},
    );
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ses tanıma başlatılamadı.')),
        );
      }
      return;
    }
    setState(() => _isListening = true);
    _stt.listen(
      localeId: 'tr_TR',
      onResult: (result) async {
        setState(() => _lastWords = result.recognizedWords);
        if (result.finalResult) {
          final words = result.recognizedWords;
          setState(() {
            _isListening = false;
            _isAiProcessing = true;
            _aiConversation.add(_AiMessage(text: words, isUser: true));
          });
          await _processWithAI(words);
        }
      },
    );
  }

  Future<void> _stopListening() async {
    await _stt.stop();
    setState(() => _isListening = false);
  }

  Future<void> _processWithAI(String text) async {
    final result = await _geminiService.parseListingFromText(
      text,
      existingData: _collectedData.isNotEmpty ? _collectedData : null,
    );

    setState(() {
      _isAiProcessing = false;
      // Biriken veriyi güncelle
      if (result.data != null) {
        _collectedData = Map<String, dynamic>.from(result.data!);
      }

      if (result.isComplete) {
        // Tüm bilgiler toplandı → formu doldur
        _fillFormFromData(_collectedData);
        _aiConversation.add(
          const _AiMessage(
            text: '✅ Harika! Tüm bilgileri aldım. Formu doldurdum, kontrol edip yayınlayabilirsiniz.',
            isUser: false,
          ),
        );
        _aiQuestion = null;
        // Manuel sekmeye geç
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) _tabController.animateTo(0);
        });
      } else if (result.followUpQuestion != null) {
        // Eksik bilgi var → soru sor
        _aiQuestion = result.followUpQuestion;
        _aiConversation.add(_AiMessage(text: result.followUpQuestion!, isUser: false));
      }
    });
  }

  void _fillFormFromData(Map<String, dynamic> data) {
    if (data['title'] != null) _titleController.text = data['title'];
    if (data['description'] != null) _descController.text = data['description'];
    if (data['discount_percentage'] != null) {
      _discountController.text = data['discount_percentage'].toString();
    }
    if (data['original_price'] != null) {
      _originalPriceController.text = data['original_price'].toString();
    }
    if (data['discounted_price'] != null) {
      _discountedPriceController.text = data['discounted_price'].toString();
    }
    if (data['stock_quantity'] != null) {
      _hasStock = true;
      _stockController.text = data['stock_quantity'].toString();
    }
    if (data['end_date'] != null) {
      try { _endDate = DateTime.parse(data['end_date']); } catch (_) {}
    }
    if (data['category'] != null) {
      final cats = AppConstants.categories.map((c) => c['name']!).toList();
      if (cats.contains(data['category'])) _selectedCategory = data['category'];
    }
  }

  void _resetAiConversation() {
    setState(() {
      _collectedData = {};
      _aiConversation = [];
      _aiQuestion = null;
      _lastWords = '';
    });
  }

  // ─── BUILD ───────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy', 'tr');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni İlan'),
        backgroundColor: AppColors.merchantPrimary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.edit_note_rounded), text: 'Manuel'),
            Tab(icon: Icon(Icons.auto_awesome_rounded), text: 'AI ile Sesli'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildManualForm(fmt),
          _buildAITab(),
        ],
      ),
    );
  }

  Widget _buildManualForm(DateFormat fmt) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başlık
            _FieldLabel('Başlık *'),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Örn: Taze Poğaçada %50 İndirim',
              ),
              validator: (v) => v!.trim().isEmpty ? 'Başlık zorunludur' : null,
            ),
            const SizedBox(height: 14),

            // Açıklama
            _FieldLabel('Açıklama'),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Kampanya detayları...'),
            ),
            const SizedBox(height: 14),

            // İndirim % ve Fiyatlar
            _FieldLabel('İndirim %'),
            TextFormField(
              controller: _discountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Örn: 30'),
              validator: (v) {
                if (v!.trim().isEmpty) return null;
                final n = int.tryParse(v);
                if (n == null || n < 0 || n > 100) return '0-100 arası';
                return null;
              },
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Normal Fiyat (₺)'),
                    TextFormField(
                      controller: _originalPriceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(hintText: 'Örn: 150.00'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('İndirimli Fiyat (₺)'),
                    TextFormField(
                      controller: _discountedPriceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(hintText: 'Opsiyonel'),
                    ),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 14),

            // Kategori
            _FieldLabel('Kategori *'),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(),
              items: AppConstants.categories.map((c) {
                final name = c['name']!;
                return DropdownMenuItem(
                  value: name,
                  child: Row(children: [
                    Icon(CategoryUtils.getIcon(name),
                        color: CategoryUtils.getColor(name), size: 18),
                    const SizedBox(width: 8),
                    Text(name),
                  ]),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
            ),
            const SizedBox(height: 14),

            // Bitiş tarihi
            _FieldLabel('Kampanya Bitiş Tarihi'),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _endDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => _endDate = picked);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider, width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        color: AppColors.merchantPrimary, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      fmt.format(_endDate),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Stok yönetimi
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.merchantLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.merchantPrimary.withAlpha(50)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_rounded,
                          color: AppColors.merchantPrimary, size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        'Stok Sınırı',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.merchantPrimary),
                      ),
                      const Spacer(),
                      Switch(
                        value: _hasStock,
                        activeColor: AppColors.merchantPrimary,
                        onChanged: (v) => setState(() => _hasStock = v),
                      ),
                    ],
                  ),
                  if (_hasStock) ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Kaç adet? Örn: 50',
                        fillColor: Colors.white,
                      ),
                      validator: (v) {
                        if (!_hasStock) return null;
                        if (v!.trim().isEmpty) return 'Stok miktarı girin';
                        if (int.tryParse(v) == null || int.parse(v) <= 0) {
                          return 'Geçerli bir sayı girin';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '📱 Müşteri QR\'ı kullandıkça stok otomatik düşer',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppColors.merchantPrimary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Yayınla butonu
            ElevatedButton(
              onPressed: _isLoading ? null : _saveListing,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.merchantPrimary,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.rocket_launch_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text('Yayınla',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildAITab() {
    return Column(
      children: [
        // Sohbet alanı
        Expanded(
          child: _aiConversation.isEmpty
              ? _buildAiWelcome()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _aiConversation.length,
                  itemBuilder: (_, i) => _buildChatBubble(_aiConversation[i]),
                ),
        ),

        // İşleniyor göstergesi
        if (_isAiProcessing)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.merchantPrimary),
                ),
                const SizedBox(width: 10),
                const Text('AI analiz ediyor...',
                    style: TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),

        // Dinlenen canlı metin
        if (_isListening && _lastWords.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.mic_rounded, color: Colors.red, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _lastWords,
                    style: const TextStyle(
                        fontStyle: FontStyle.italic, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

        // Butonlar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 10,
                  offset: const Offset(0, -3))
            ],
          ),
          child: Column(
            children: [
              // Mikrofon butonu
              GestureDetector(
                onTap: _isListening
                    ? _stopListening
                    : (_isAiProcessing ? null : _startListening),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening
                        ? Colors.red
                        : _isAiProcessing
                            ? Colors.grey.shade300
                            : AppColors.merchantPrimary,
                    boxShadow: _isListening
                        ? [
                            BoxShadow(
                                color: Colors.red.withAlpha(80),
                                blurRadius: 20,
                                spreadRadius: 4)
                          ]
                        : [
                            BoxShadow(
                                color: AppColors.merchantPrimary.withAlpha(60),
                                blurRadius: 16,
                                offset: const Offset(0, 4))
                          ],
                  ),
                  child: Icon(
                    _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _isListening
                    ? '🔴 Dinliyorum... durdurmak için bas'
                    : _isAiProcessing
                        ? 'AI analiz ediyor...'
                        : _aiQuestion ?? 'İlanınızı anlatmak için basın',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _isListening
                      ? Colors.red
                      : AppColors.textSecondary,
                ),
              ),
              if (_aiConversation.isNotEmpty && !_isListening) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _resetAiConversation,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Sıfırla'),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAiWelcome() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.merchantLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  size: 40, color: AppColors.merchantPrimary),
            ),
            const SizedBox(height: 20),
            const Text(
              'AI Asistan',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            const Text(
              'Mikrofona basın ve ilanınızı anlatın.\nEksik bilgileri sormak için size soru soracağım.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  height: 1.5),
            ),
            const SizedBox(height: 24),
            // Örnek
            GestureDetector(
              onTap: () => _processWithAI(
                  'Fırın olarak bugün tüm çöreklerimizde yüzde otuz indirim yapıyoruz'),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_fill_rounded,
                        color: AppColors.merchantPrimary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Örnek ile test et',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                          Text('"Bugün tüm çöreklerimizde %30 indirim"',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(_AiMessage msg) {
    final isUser = msg.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser ? AppColors.merchantPrimary : Colors.white,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomRight: isUser ? const Radius.circular(4) : null,
            bottomLeft: !isUser ? const Radius.circular(4) : null,
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: isUser ? Colors.white : AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─── Yardımcı sınıflar ───────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _AiMessage {
  final String text;
  final bool isUser;
  const _AiMessage({required this.text, required this.isUser});
}