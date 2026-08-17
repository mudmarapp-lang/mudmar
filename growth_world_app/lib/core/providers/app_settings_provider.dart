import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_settings_model.dart';
import '../network/dio_client.dart';
import '../constants/api_endpoints.dart';
import 'package:dio/dio.dart';

final appSettingsProvider = AsyncNotifierProvider<AppSettingsNotifier, AppSettingsModel>(() {
  return AppSettingsNotifier();
});

class AppSettingsNotifier extends AsyncNotifier<AppSettingsModel> {
  @override
  Future<AppSettingsModel> build() async {
    return _fetchSettings();
  }

  Future<AppSettingsModel> _fetchSettings() async {
    try {
      final dio = DioClient().dio;
      final response = await dio.get(ApiEndpoints.publicSettings);
      return AppSettingsModel.fromJson(response.data['settings'] ?? {});
    } catch (e) {
      // Return default settings if API fails
      return AppSettingsModel(
        maintenanceMode: false,
        paymentsEnabled: true,
        paymentMethods: PaymentMethodsSettings(
          cashOnArrival: true,
          whatsapp: true,
          online: false,
        ),
      );
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchSettings());
  }
}
