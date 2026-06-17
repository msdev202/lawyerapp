class ReviewModel {
  final String id;
  final String lawyerId;
  final String clientId;
  final String clientName;
  final String? clientPhotoUrl;
  final double rating;
  final String? comment;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.lawyerId,
    required this.clientId,
    required this.clientName,
    this.clientPhotoUrl,
    required this.rating,
    this.comment,
    required this.createdAt,
  });
}
