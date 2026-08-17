import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;

class ApiEndpoints {
  static String get baseUrl {
    if (kDebugMode) {
      if (kIsWeb) return 'http://127.0.0.1:4000/api';
      if (Platform.isAndroid) return 'http://10.0.2.2:4000/api';
      if (Platform.isIOS) return 'http://127.0.0.1:4000/api';
      if (Platform.isWindows) return 'http://127.0.0.1:4000/api';
    }
    return 'https://mudmar.com/api';
  }

  static String get socketUrl {
    if (kDebugMode) {
      if (kIsWeb) return 'http://127.0.0.1:4000';
      if (Platform.isAndroid) return 'http://10.0.2.2:4000';
      if (Platform.isIOS) return 'http://127.0.0.1:4000';
      if (Platform.isWindows) return 'http://127.0.0.1:4000';
    }
    return 'https://mudmar.com';
  }
  
  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refresh = '/auth/refresh';
  static const String verifyEmail = '/auth/verify-email';
  static const String resendVerification = '/auth/resend-verification';
  static const String accountType = '/auth/account-type';
  static const String me = '/auth/me';
  static const String usersMe = '/users/me';
  
  static const String changePassword = '/auth/change-password';
  static const String userPreferences = '/users/me/preferences';
  
  // Listings
  static const String listings = '/listings';
  static const String listingsNearby = '/listings/nearby';
  // Favorites
  static const String favorites = '/favorites';
  static const String favoritesStatus = '/favorites/status';
  
  // Subscriptions
  static const String subscriptions = '/subscriptions';
  static const String mySubscriptions = '/subscriptions/mine';
  static const String subscriptionsPending = '/subscriptions/pending';
  static const String subscriptionsActivate = '/subscriptions/activate';
  static const String subscriptionsReject = '/subscriptions/reject';
  static const String subscriptionsVerify = '/subscriptions/verify';
  
  // Reviews
  static const String reviews = '/reviews';
  static const String reviewsForOwner = '/reviews/for-owner';
  
  // Owner Dashboard
  static const String dashboardStats = '/dashboard/stats';
  
  // Settings
  static const String publicSettings = '/settings/public';
}
