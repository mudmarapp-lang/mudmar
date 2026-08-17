import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/auth_state_provider.dart';

enum AppMode { user, owner, admin }

class AppModeNotifier extends Notifier<AppMode> {
  @override
  AppMode build() {
    ref.listen(authStateProvider, (previous, next) {
      final user = next.user;
      if (user == null || (user.role != 'owner' && user.role != 'admin' && user.role != 'super_admin')) {
        state = AppMode.user;
      }
    });
    return AppMode.user;
  }

  void switchToOwner() {
    state = AppMode.owner;
  }

  void switchToAdmin() {
    state = AppMode.admin;
  }

  void switchToUser() {
    state = AppMode.user;
  }
}

final appModeProvider = NotifierProvider<AppModeNotifier, AppMode>(
  AppModeNotifier.new,
);
