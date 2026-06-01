class ReviewModel {
  final String id;
  final String businessId;
  final String? listingId;
  final String userId;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final String? userName; // join ile gelir

  ReviewModel({
    required this.id,
    required this.businessId,
    this.listingId,
    required this.userId,
    required this.rating,
    this.comment,
    required this.createdAt,
    this.userName,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map) {
    return ReviewModel(
      id: map['id'],
      businessId: map['business_id'],
      listingId: map['listing_id'],
      userId: map['user_id'],
      rating: map['rating'] ?? 1,
      comment: map['comment'],
      createdAt: DateTime.parse(map['created_at']),
      userName: map['profiles']?['full_name'] ?? 'Anonim',
    );
  }
}
