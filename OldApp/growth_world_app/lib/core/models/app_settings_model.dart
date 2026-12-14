class AppSettingsModel {
  final bool maintenanceMode;
  final bool paymentsEnabled;
  final Map<String, dynamic>? announcementBanner;
  final PaymentMethodsSettings paymentMethods;

  AppSettingsModel({
    required this.maintenanceMode,
    required this.paymentsEnabled,
    this.announcementBanner,
    required this.paymentMethods,
  });

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) {
    return AppSettingsModel(
      maintenanceMode: json['maintenanceMode'] ?? false,
      paymentsEnabled: json['paymentsEnabled'] ?? true,
      announcementBanner: json['announcementBanner'] as Map<String, dynamic>?,
      paymentMethods: PaymentMethodsSettings.fromJson(
        json['paymentMethods'] ?? {},
      ),
    );
  }
}

class PaymentMethodsSettings {
  final bool cashOnArrival;
  final bool whatsapp;
  final bool online;

  PaymentMethodsSettings({
    required this.cashOnArrival,
    required this.whatsapp,
    required this.online,
  });

  factory PaymentMethodsSettings.fromJson(Map<String, dynamic> json) {
    return PaymentMethodsSettings(
      cashOnArrival: json['cashOnArrival'] ?? true,
      whatsapp: json['whatsapp'] ?? true,
      online: json['online'] ?? false,
    );
  }
}
