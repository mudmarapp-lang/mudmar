import '../../domain/entities/subscription_entity.dart';

class SubscriptionModel extends SubscriptionEntity {
  SubscriptionModel({
    required super.id,
    required super.accessCode,
    required super.status,
    required super.amount,
    required super.currency,
    super.validFrom,
    super.validUntil,
    super.paymentMethod,
    super.notes,
    required super.packageSnapshot,
    required super.listingSnapshot,
    required super.createdAt,
  });

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionModel(
      id: json['id'] ?? json['_id'] ?? '',
      accessCode: json['accessCode'] ?? '',
      status: json['status'] ?? 'unknown',
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'SAR',
      validFrom: json['validFrom'] != null ? DateTime.tryParse(json['validFrom']) : null,
      validUntil: json['validUntil'] != null ? DateTime.tryParse(json['validUntil']) : null,
      paymentMethod: json['paymentMethod'],
      notes: json['notes'],
      packageSnapshot: json['packageSnapshot'] ?? {},
      listingSnapshot: json['listing'] ?? {},
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'accessCode': accessCode,
    'status': status,
    'amount': amount,
    'currency': currency,
    'validFrom': validFrom?.toIso8601String(),
    'validUntil': validUntil?.toIso8601String(),
    'paymentMethod': paymentMethod,
    'notes': notes,
    'packageSnapshot': packageSnapshot,
    'listing': listingSnapshot,
    'createdAt': createdAt.toIso8601String(),
  };
}
