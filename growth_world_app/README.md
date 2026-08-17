# Flutter App - Growth World / Mudmar

## 📖 Overview

The Mudmar Flutter application is a cross-platform mobile & web app built with:

- **Framework**: Flutter 3.12+
- **Language**: Dart
- **State Management**: Riverpod
- **Routing**: GoRouter
- **HTTP Client**: Dio
- **Local Storage**: Hive
- **Navigation**: Persistent Bottom Navigation Bar
- **Localization**: Easy Localization (i18n)
- **Maps**: Flutter Map with location services

## 📋 Quick Links

- [Main README](../README.md)
- [Complete Setup Guide](../SETUP.md)
- [Backend API Documentation](../backend/README.md)

## 🚀 Getting Started

### Prerequisites

```bash
# Flutter SDK v3.12.2+
flutter --version

# Dart SDK (included with Flutter)
dart --version

# For iOS: macOS + Xcode
# For Android: Android Studio + Android SDK
# For Web: Chrome browser
```

### Installation

```bash
# Get dependencies
flutter pub get

# Generate code (freezed, json_serializable)
flutter pub run build_runner build --delete-conflicting-outputs

# Run app
flutter run
```

## 📁 Project Structure

```
lib/
├── main.dart                 # App entry point
├── app.dart                  # App configuration
├── core/                     # Core functionality
│   ├── config/              # App configuration
│   │   ├── api_client.dart # HTTP client setup
│   │   ├── environment.dart # Environment config
│   │   └── routes.dart      # Route definitions
│   ├── constants/           # App constants
│   ├── extensions/          # Dart extensions
│   ├── providers/           # Riverpod providers
│   ├── theme/              # UI theming
│   ├── utils/              # Utility functions
│   └── widgets/            # Reusable widgets
└── features/               # Feature modules
    ├── auth/              # Authentication
    │   ├── presentation/ # UI screens
    │   ├── application/  # Business logic
    │   └── data/        # Data models
    ├── home/            # Home feature
    ├── listings/        # Listings/products
    ├── profile/         # User profile
    ├── categories/      # Categories
    ├── maps/           # Location & maps
    └── settings/       # App settings
```

## 🛠️ Available Commands

```bash
# Dependencies
flutter pub get              # Get dependencies
flutter pub upgrade         # Upgrade dependencies
flutter pub outdated        # Check outdated packages

# Code Generation
flutter pub run build_runner build              # Generate code
flutter pub run build_runner watch              # Watch mode
flutter pub run build_runner clean              # Clean generated files

# Running
flutter run                 # Run on default device
flutter run -d chrome       # Run on web
flutter run -d ios          # Run on iOS
flutter run -d android      # Run on Android
flutter run -v              # Verbose output
flutter run --profile       # Profile mode

# Building
flutter build apk           # Build Android APK
flutter build appbundle     # Build Android App Bundle
flutter build ios           # Build iOS app
flutter build web           # Build web version
flutter build windows       # Build Windows app
flutter build macos         # Build macOS app

# Development
flutter clean               # Clean build
flutter analyze             # Analyze code
flutter format lib/         # Format code
flutter test                # Run unit tests
flutter test --coverage     # Test with coverage

# Debugging
flutter run --debug         # Debug mode
flutter attach              # Attach to running app
```

## 🔧 Configuration

### API Configuration

Update API base URL in `lib/core/config/`:

```dart
const String apiBaseUrl = 'http://localhost:3000/api';
const Duration apiTimeout = Duration(seconds: 30);
```

### Environment Setup

```bash
# .env.example
API_URL=http://localhost:3000/api
APP_NAME=Mudmar
VERSION=0.1.0
```

## 🎨 UI & Theming

### Theme Configuration

```dart
// lib/core/theme/theme.dart
ThemeData get lightTheme => ThemeData(
  brightness: Brightness.light,
  primaryColor: Colors.blue,
  scaffoldBackgroundColor: Colors.white,
);

ThemeData get darkTheme => ThemeData(
  brightness: Brightness.dark,
  primaryColor: Colors.blue,
  scaffoldBackgroundColor: Colors.black,
);
```

### Responsive Design

```dart
// Use MediaQuery for responsive layouts
double screenWidth = MediaQuery.of(context).size.width;
bool isMobile = screenWidth < 600;
```

## 🌍 Localization (i18n)

### Supported Languages

- English (en)
- Arabic (ar)
- Additional languages in `assets/translations/`

### Usage

```dart
// Initialize
EasyLocalization(
  supportedLocales: [Locale('en'), Locale('ar')],
  path: 'assets/translations',
  child: MyApp(),
);

// Use translations
Text('welcome'.tr())
```

### Add New Translations

1. Create JSON file: `assets/translations/en.json`
2. Add key-value pairs
3. Use `'key'.tr()` in widgets

```json
{
  "welcome": "Welcome",
  "login": "Login",
  "logout": "Logout"
}
```

## 🔐 Authentication

### Login Flow

```dart
// 1. User enters credentials
// 2. App sends to backend: POST /api/auth/login
// 3. Backend returns JWT token
// 4. App stores token in Hive (local storage)
// 5. Token used in all API requests
```

### Token Management

```dart
// Store token
final box = await Hive.openBox('auth');
await box.put('token', jwtToken);

// Retrieve token
final token = box.get('token');

// Include in API requests
final dio = Dio();
dio.options.headers['Authorization'] = 'Bearer $token';
```

## 📡 API Integration (Dio)

### HTTP Client Setup

```dart
final dio = Dio(
  BaseOptions(
    baseUrl: 'http://localhost:3000/api',
    connectTimeout: Duration(seconds: 30),
    receiveTimeout: Duration(seconds: 30),
  ),
);

// Add token interceptor
dio.interceptors.add(
  InterceptorsWrapper(
    onRequest: (options, handler) {
      // Add authentication token
      return handler.next(options);
    },
  ),
);
```

### Making Requests

```dart
// GET request
final response = await dio.get('/listings');

// POST request
final response = await dio.post(
  '/listings',
  data: {'title': 'Product', 'price': 100},
);

// Error handling
try {
  final response = await dio.get('/listings');
} catch (e) {
  print('Error: $e');
}
```

## 💾 Local Storage (Hive)

### Store Data

```dart
// Open box
final box = await Hive.openBox('app_data');

// Store value
await box.put('user_id', '12345');
await box.put('theme_mode', 'dark');

// Retrieve value
final userId = box.get('user_id');

// Delete value
await box.delete('user_id');
```

## 🗺️ Maps & Location

### Geolocation

```dart
// Get current location
Position position = await Geolocator.getCurrentPosition();

// Listen to location changes
Geolocator.getPositionStream().listen((Position position) {
  // Update location
});
```

### Geocoding

```dart
// Address to coordinates
List<Location> locations = await locationFromAddress('London');

// Coordinates to address
List<Placemark> placemarks = await placemarkFromCoordinates(51.5074, -0.1278);
```

## 🔄 State Management (Riverpod)

### Create Provider

```dart
// Simple state
final nameProvider = StateProvider<String>((ref) => 'John');

// Async state
final listingsProvider = FutureProvider<List<Listing>>((ref) async {
  final response = await dio.get('/listings');
  return response.data.map((e) => Listing.fromJson(e)).toList();
});

// State notifier
final counterProvider = StateNotifierProvider<CounterNotifier, int>(
  (ref) => CounterNotifier(),
);
```

### Use Provider

```dart
final name = ref.watch(nameProvider);
ref.read(nameProvider.notifier).state = 'Jane';
ref.listen(nameProvider, (previous, next) {
  print('Changed from $previous to $next');
});
```

## 🧭 Routing (GoRouter)

### Define Routes

```dart
final router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => HomeScreen(),
    ),
  ],
);
```

### Navigation

```dart
context.push('/listings/123');
context.replace('/home');
context.pop();
```

## 🧪 Testing

```bash
flutter test
flutter test --coverage
flutter test test/widget_test.dart
```

## 🚀 Building for Production

```bash
# Android APK
flutter build apk --release

# iOS
flutter build ios --release

# Web
flutter build web --release
```

## 🐛 Troubleshooting

```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs

# Check doctor
flutter doctor

# View logs
flutter logs

# Debug mode
flutter run -v
```

## 📚 Resources

- [Flutter Docs](https://flutter.dev/docs)
- [Dart Docs](https://dart.dev/guides)
- [Riverpod](https://riverpod.dev)
- [GoRouter](https://pub.dev/packages/go_router)

## 🤝 Contributing

1. Create feature branch
2. Format code: `flutter format lib/`
3. Analyze: `flutter analyze`
4. Write tests
5. Submit PR

---

**Last Updated**: 2026-08-17  
**Version**: 0.1.0+1
