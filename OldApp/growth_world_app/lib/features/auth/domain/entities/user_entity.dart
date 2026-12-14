class NotificationPrefsEntity {
  final bool email;
  final bool inApp;

  NotificationPrefsEntity({
    required this.email,
    required this.inApp,
  });
}

class UserPreferencesEntity {
  final String? language;
  final String? currency;
  final NotificationPrefsEntity? notifications;

  UserPreferencesEntity({
    this.language,
    this.currency,
    this.notifications,
  });
}

class UserEntity {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? avatar;
  final String role;
  final bool isEmailVerified;
  final bool isActive;
  final UserPreferencesEntity? preferences;

  UserEntity({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.avatar,
    required this.role,
    required this.isEmailVerified,
    required this.isActive,
    this.preferences,
  });

  String get fullName => '$firstName $lastName';
}
