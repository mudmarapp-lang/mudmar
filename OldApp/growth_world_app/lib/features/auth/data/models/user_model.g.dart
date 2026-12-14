// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationPrefsModel _$NotificationPrefsModelFromJson(
  Map<String, dynamic> json,
) => NotificationPrefsModel(
  email: json['email'] as bool?,
  inApp: json['inApp'] as bool?,
);

Map<String, dynamic> _$NotificationPrefsModelToJson(
  NotificationPrefsModel instance,
) => <String, dynamic>{'email': instance.email, 'inApp': instance.inApp};

UserPreferencesModel _$UserPreferencesModelFromJson(
  Map<String, dynamic> json,
) => UserPreferencesModel(
  language: json['language'] as String?,
  currency: json['currency'] as String?,
  notifications: json['notifications'] == null
      ? null
      : NotificationPrefsModel.fromJson(
          json['notifications'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$UserPreferencesModelToJson(
  UserPreferencesModel instance,
) => <String, dynamic>{
  'language': instance.language,
  'currency': instance.currency,
  'notifications': instance.notifications?.toJson(),
};

UserModel _$UserModelFromJson(Map<String, dynamic> json) => UserModel(
  id: json['id'] as String,
  email: json['email'] as String,
  firstName: json['firstName'] as String,
  lastName: json['lastName'] as String,
  phone: json['phone'] as String?,
  avatar: json['avatar'] as String?,
  role: json['role'] as String,
  isEmailVerified: json['isEmailVerified'] as bool,
  isActive: json['isActive'] as bool,
  preferences: json['preferences'] == null
      ? null
      : UserPreferencesModel.fromJson(
          json['preferences'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$UserModelToJson(UserModel instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'firstName': instance.firstName,
  'lastName': instance.lastName,
  'phone': instance.phone,
  'avatar': instance.avatar,
  'role': instance.role,
  'isEmailVerified': instance.isEmailVerified,
  'isActive': instance.isActive,
  'preferences': instance.preferences?.toJson(),
};
