import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/user_entity.dart';

part 'user_model.g.dart';

@JsonSerializable()
class NotificationPrefsModel extends NotificationPrefsEntity {
  NotificationPrefsModel({
    bool? email,
    bool? inApp,
  }) : super(
          email: email ?? true,
          inApp: inApp ?? true,
        );

  factory NotificationPrefsModel.fromJson(Map<String, dynamic> json) =>
      _$NotificationPrefsModelFromJson(json);
  Map<String, dynamic> toJson() => _$NotificationPrefsModelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class UserPreferencesModel extends UserPreferencesEntity {
  @override
  final NotificationPrefsModel? notifications;

  UserPreferencesModel({
    super.language,
    super.currency,
    this.notifications,
  }) : super(notifications: notifications);

  factory UserPreferencesModel.fromJson(Map<String, dynamic> json) =>
      _$UserPreferencesModelFromJson(json);
  Map<String, dynamic> toJson() => _$UserPreferencesModelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class UserModel extends UserEntity {
  @override
  final UserPreferencesModel? preferences;

  UserModel({
    required super.id,
    required super.email,
    required super.firstName,
    required super.lastName,
    super.phone,
    super.avatar,
    required super.role,
    required super.isEmailVerified,
    required super.isActive,
    this.preferences,
  }) : super(preferences: preferences);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // The backend returns _id instead of id for the top level document
    // We map _id to id here manually before json_serializable processes it
    final jsonWithId = Map<String, dynamic>.from(json);
    if (jsonWithId.containsKey('_id') && !jsonWithId.containsKey('id')) {
      jsonWithId['id'] = jsonWithId['_id'];
    }
    if (!jsonWithId.containsKey('isActive') || jsonWithId['isActive'] == null) {
      jsonWithId['isActive'] = true;
    }
    return _$UserModelFromJson(jsonWithId);
  }

  Map<String, dynamic> toJson() => _$UserModelToJson(this);
}
