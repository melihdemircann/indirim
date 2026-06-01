class BusinessHoursModel {
  final String id;
  final String businessId;
  final int dayOfWeek; // 0=Pzt, 6=Paz
  final bool isOpen;
  final String? openTime;
  final String? closeTime;

  static const List<String> dayNames = [
    'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
    'Cuma', 'Cumartesi', 'Pazar',
  ];

  BusinessHoursModel({
    required this.id,
    required this.businessId,
    required this.dayOfWeek,
    required this.isOpen,
    this.openTime,
    this.closeTime,
  });

  String get dayName => dayNames[dayOfWeek];

  factory BusinessHoursModel.fromJson(Map<String, dynamic> json) =>
      BusinessHoursModel(
        id: json['id'],
        businessId: json['business_id'],
        dayOfWeek: json['day_of_week'],
        isOpen: json['is_open'] ?? true,
        openTime: json['open_time'],
        closeTime: json['close_time'],
      );

  Map<String, dynamic> toJson() => {
        'business_id': businessId,
        'day_of_week': dayOfWeek,
        'is_open': isOpen,
        'open_time': openTime,
        'close_time': closeTime,
      };

  BusinessHoursModel copyWith({
    bool? isOpen,
    String? openTime,
    String? closeTime,
  }) =>
      BusinessHoursModel(
        id: id,
        businessId: businessId,
        dayOfWeek: dayOfWeek,
        isOpen: isOpen ?? this.isOpen,
        openTime: openTime ?? this.openTime,
        closeTime: closeTime ?? this.closeTime,
      );
}
