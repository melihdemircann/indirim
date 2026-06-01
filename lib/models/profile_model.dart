class ProfileModel {
  final String id;
  final String fullName;
  final String userType;
  final String? phone;
  final String? avatarUrl;
  final DateTime createdAt;

  ProfileModel({
    required this.id,
    required this.fullName,
    required this.userType,
    this.phone,
    this.avatarUrl,
    required this.createdAt,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'],
      fullName: map['full_name'] ?? '',
      userType: map['user_type'] ?? 'musteri',
      phone: map['phone'],
      avatarUrl: map['avatar_url'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'user_type': userType,
      'phone': phone,
      'avatar_url': avatarUrl,
    };
  }
}