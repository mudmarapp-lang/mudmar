class SubscriptionEntity {
  final String id;
  final String accessCode;
  final String status;
  final double amount;
  final String currency;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final String? paymentMethod;
  final String? notes;
  final Map<String, dynamic> packageSnapshot;
  final Map<String, dynamic> listingSnapshot;
  final DateTime createdAt;

  SubscriptionEntity({
    required this.id,
    required this.accessCode,
    required this.status,
    required this.amount,
    required this.currency,
    this.validFrom,
    this.validUntil,
    this.paymentMethod,
    this.notes,
    required this.packageSnapshot,
    required this.listingSnapshot,
    required this.createdAt,
  });
}
