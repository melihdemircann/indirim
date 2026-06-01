class AppConstants {
  // Gemini
  static const String geminiApiKey = 'AIzaSyBh9MsAMvQwOAbBWz0UDutX562Ul4RLnxQ';

  // Supabase (zaten main.dart'ta var, burada referans olarak)
  static const String supabaseUrl = 'https://vwsvqeqyedfqdbqrjrar.supabase.co';

  // Kategoriler - Genişletilmiş liste (tekrar YOK)
  static const List<Map<String, String>> categories = [
    {'name': 'Fırın', 'emoji': '🥖'},
    {'name': 'Market & Bakkal', 'emoji': '🛒'},
    {'name': 'Restoran', 'emoji': '🍽️'},
    {'name': 'Kafe', 'emoji': '☕'},
    {'name': 'Manav', 'emoji': '🥦'},
    {'name': 'Kasap', 'emoji': '🥩'},
    {'name': 'Eczane', 'emoji': '💊'},
    {'name': 'Giyim', 'emoji': '👕'},
    {'name': 'Elektronik', 'emoji': '📱'},
    {'name': 'Beyaz Eşya', 'emoji': '🧺'},
    {'name': 'Kozmetik & Bakım', 'emoji': '💄'},
    {'name': 'Spor & Outdoor', 'emoji': '⚽'},
    {'name': 'Kitap & Kırtasiye', 'emoji': '📚'},
    {'name': 'Çiçekçi', 'emoji': '💐'},
    {'name': 'Oto & Servis', 'emoji': '🚗'},
    {'name': 'Temizlik & Hizmet', 'emoji': '🧹'},
    {'name': 'Petshop', 'emoji': '🐾'},
    {'name': 'Oyuncak & Hobi', 'emoji': '🎮'},
    {'name': 'Diğer', 'emoji': '🏪'},
  ];

  // Kullanıcı tipleri
  static const String userTypeCustomer = 'musteri';
  static const String userTypeMerchant = 'esnaf';
}