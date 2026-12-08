abstract final class ApiConfig {
  /// Android USB development uses `adb reverse tcp:8000 tcp:8000`.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api/v1',
  );
}
