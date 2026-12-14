class CreateReviewRequest {
  final String listingId;
  final double overall;
  final double staff;
  final double cleanliness;
  final double facilities;
  final double value;
  final String title;
  final String content;
  final DateTime visitDate;
  final String visitType;

  const CreateReviewRequest({
    required this.listingId,
    required this.overall,
    required this.staff,
    required this.cleanliness,
    required this.facilities,
    required this.value,
    required this.title,
    required this.content,
    required this.visitDate,
    required this.visitType,
  });

  Map<String, dynamic> toJson() {
    return {
      'listing': listingId,
      'rating': {
        'overall': overall,
        'staff': staff,
        'cleanliness': cleanliness,
        'facilities': facilities,
        'value': value,
      },
      'title': title,
      'content': content,
      'visitDate': visitDate.toIso8601String(),
      'visitType': visitType,
    };
  }
}
