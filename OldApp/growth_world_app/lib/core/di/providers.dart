import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/core/di/locale_provider.dart';
import '../network/dio_client.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/domain/repositories/i_auth_repository.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/domain/usecases/verify_otp_usecase.dart';
import '../../features/auth/domain/usecases/resend_otp_usecase.dart';
import '../../features/auth/domain/usecases/set_account_type_usecase.dart';
import '../../features/auth/domain/usecases/get_me_usecase.dart';
import '../../features/auth/domain/usecases/update_profile_usecase.dart';
import '../../features/auth/domain/usecases/update_preferences_usecase.dart';
import '../../features/auth/domain/usecases/change_password_usecase.dart';
import '../../features/listings/data/datasources/listings_remote_datasource.dart';
import '../../features/listings/domain/repositories/i_listings_repository.dart';
import '../../features/listings/data/repositories/listings_repository_impl.dart';
import '../../features/listings/domain/usecases/get_listings_usecase.dart';
import '../../features/listings/domain/usecases/get_listing_detail_usecase.dart';
import '../../features/listings/domain/usecases/get_nearby_listings_usecase.dart';

// Core Providers
final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient();
});

// Auth Data Providers
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(dioClientProvider));
});

final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));
});

// Auth UseCase Providers
final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

final registerUseCaseProvider = Provider<RegisterUseCase>((ref) {
  return RegisterUseCase(ref.watch(authRepositoryProvider));
});

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>((ref) {
  return VerifyOtpUseCase(ref.watch(authRepositoryProvider));
});

final resendOtpUseCaseProvider = Provider<ResendOtpUseCase>((ref) {
  return ResendOtpUseCase(ref.watch(authRepositoryProvider));
});

final setAccountTypeUseCaseProvider = Provider<SetAccountTypeUseCase>((ref) {
  return SetAccountTypeUseCase(ref.watch(authRepositoryProvider));
});

final updateProfileUseCaseProvider = Provider<UpdateProfileUseCase>((ref) {
  return UpdateProfileUseCase(ref.watch(authRepositoryProvider));
});

final getMeUseCaseProvider = Provider<GetMeUseCase>((ref) {
  return GetMeUseCase(ref.watch(authRepositoryProvider));
});

final updatePreferencesUseCaseProvider = Provider<UpdatePreferencesUseCase>((
  ref,
) {
  return UpdatePreferencesUseCase(ref.watch(authRepositoryProvider));
});

final changePasswordUseCaseProvider = Provider<ChangePasswordUseCase>((ref) {
  return ChangePasswordUseCase(ref.watch(authRepositoryProvider));
});

// Listings Data Providers
final listingsRemoteDataSourceProvider = Provider<ListingsRemoteDataSource>((
  ref,
) {
  log('[listingsRemoteDataSourceProvider] initializing');
  final locale = ref.watch(localeProvider);
  return ListingsRemoteDataSource(
    ref.watch(dioClientProvider),
    locale: locale.languageCode,
  );
});

final listingsRepositoryProvider = Provider<IListingsRepository>((ref) {
  log('[listingsRepositoryProvider] initializing');
  return ListingsRepositoryImpl(ref.watch(listingsRemoteDataSourceProvider));
});

// Listings UseCase Providers
final getListingsUseCaseProvider = Provider<GetListingsUseCase>((ref) {
  return GetListingsUseCase(ref.watch(listingsRepositoryProvider));
});

final getListingDetailUseCaseProvider = Provider<GetListingDetailUseCase>((
  ref,
) {
  log('[getListingDetailUseCaseProvider] initializing');
  return GetListingDetailUseCase(ref.watch(listingsRepositoryProvider));
});

final getNearbyListingsUseCaseProvider = Provider<GetNearbyListingsUseCase>((
  ref,
) {
  return GetNearbyListingsUseCase(ref.watch(listingsRepositoryProvider));
});
