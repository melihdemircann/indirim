import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import '../config/constants.dart';
import '../models/listing_model.dart';

/// AI'dan dönen ilan verisi + eksik alan soruları
class ListingParseResult {
  final Map<String, dynamic>? data;
  final List<String> missingFields; // Eksik zorunlu alanlar
  final String? followUpQuestion; // Esnafa sorulacak soru

  const ListingParseResult({
    this.data,
    this.missingFields = const [],
    this.followUpQuestion,
  });

  bool get isComplete => missingFields.isEmpty && data != null;
}

class GeminiService {
  late final GenerativeModel _model;

  GeminiService() {
    _model = GenerativeModel(
      model: 'gemini-2.5-flash', 
      apiKey: AppConstants.geminiApiKey,
    );
  }

  /// Sesli/yazılı metinden ilan parse et.
  Future<ListingParseResult> parseListingFromText(
    String userText, {
    Map<String, dynamic>? existingData,
  }) async {
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    
    final existing = existingData != null ? jsonEncode(existingData) : '{}';

    final prompt = '''
Sen bir ilan oluşturma asistanısın. Görevin, esnafın girdiği metinden ilan bilgilerini çıkarmak.
Kullanıcının daha önceden girdiği mevcut veriler: $existing

Yeni metin/istek: "$userText"

Gerekli olan alanlar:
- title: İlanın başlığı (Örn: Çikolatalı Pasta)
- description: İlan açıklaması
- category: Kategorisi (Fırın, Market & Bakkal, Restoran, Kafe, Manav, vb.)
- original_price: Orijinal fiyatı (sadece sayı)
- discounted_price: İndirimli fiyatı (sadece sayı)
- discount_percentage: İndirim yüzdesi (sadece sayı)
- stock_quantity: Stok adedi (sadece sayı)

Lütfen mevcut verilerle yeni metinden anladıklarını BİRLEŞTİR (yeni metindeki bilgiler her zaman önceliklidir).
Eğer zorunlu alanlardan (title, original_price veya discount_percentage) eksik varsa, followUpQuestion ile eksikleri sor. Her şey tamamsa followUpQuestion null olsun.

Bugünün tarihi: $todayStr (end_date belirtilmemişse 3 gün sonrası olarak ayarla, YYYY-MM-DD formatında olsun)

Yanıtı SADECE geçerli bir JSON formatında ver, markdown veya ekstra açıklama ekleme. JSON yapısı:
{
  "data": { "title": "...", "original_price": 100, ... },
  "missingFields": ["title"],
  "followUpQuestion": "İlanınızın başlığı nedir?"
}
''';

    String rawResponse = '';
    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      
      // AI cevabını temizle (Markdown taglarını kaldır)
      rawResponse = response.text ?? '{}';
      var text = rawResponse.replaceAll(RegExp(r'```[a-zA-Z]*\n?'), '').replaceAll('```', '').trim();
      
      // Bazen JSON'un başında veya sonunda gereksiz karakterler kalabiliyor
      final firstBrace = text.indexOf('{');
      final lastBrace = text.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace != -1) {
        text = text.substring(firstBrace, lastBrace + 1);
      }
      
      final json = jsonDecode(text);
      
      return ListingParseResult(
        data: json['data'] as Map<String, dynamic>?,
        missingFields: List<String>.from(json['missingFields'] ?? []),
        followUpQuestion: json['followUpQuestion'] as String?,
      );
    } catch (e) {
      debugPrint('AI Parse Error: $e');
      debugPrint('Raw Response was: $rawResponse');
      return const ListingParseResult(followUpQuestion: 'Üzgünüm, ne demek istediğinizi tam anlayamadım. Biraz daha detay verebilir misiniz?');
    }
  }

  Future<String> getAIAnalyticsInsight({
    required List<ListingModel> listings,
    required Map<String, int> scanStats,
  }) async {
    final prompt = '''
Analiz Uzmanı Tavsiyesi:
${listings.map((l) => "- ${l.title}: %${l.discountPercentage} indirim, ${scanStats[l.id] ?? 0} okutma, kalan stok: ${l.stockRemaining}").join('\n')}

Lütfen esnafa kısa ve öz 3 tavsiye ver.
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Veriler inceleniyor...';
    } catch (e) {
      return 'Analiz yapılamadı.';
    }
  }
}