import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import '../../core/pagination/page.dart';
import '../../core/security/token_store.dart';
import '../owner/data/owner_models.dart';

enum SessionStatus { restoring, signedOut, signedIn, failed }

class SessionController extends ChangeNotifier {
  SessionController(this.api, this.tokens) {
    api.onUnauthorized = _expire;
  }
  final ApiClient api;
  final TokenStore tokens;
  SessionStatus status = SessionStatus.restoring;
  OwnerUser? user;
  Object? error;
  bool busy = false;
  int revision = 0;
  int _operation = 0;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> restore() async {
    final operation = ++_operation;
    status = SessionStatus.restoring;
    error = null;
    _notify();
    try {
      if (await tokens.read() == null) {
        if (operation != _operation) return;
        status = SessionStatus.signedOut;
      } else {
        final restored = OwnerUser.fromJson(
          jsonObject(await api.request('GET', 'me')),
        );
        if (operation != _operation) return;
        user = restored;
        status = SessionStatus.signedIn;
      }
    } catch (failure) {
      if (operation != _operation) return;
      // A 403 may be account inactivity; discard credentials on startup only.
      if (failure is ApiFailure && [401, 403].contains(failure.statusCode)) {
        await tokens.clear();
        user = null;
        status = SessionStatus.signedOut;
        revision++;
        error = failure;
      } else {
        error = failure;
        status = SessionStatus.failed;
      }
    }
    _notify();
  }

  Future<void> signIn(String email, String password) async {
    if (busy) return;
    busy = true;
    final operation = ++_operation;
    error = null;
    _notify();
    try {
      final data = jsonObject(
        await api.request(
          'POST',
          'owner/login',
          authenticated: false,
          body: {'email': email.trim(), 'password': password},
        ),
      );
      final identity = OwnerUser.fromJson(jsonObject(data['user']));
      final token = data['token'] as String;
      if (token.isEmpty) throw const FormatException('Empty session token.');
      if (operation != _operation) return;
      await tokens.write(token);
      user = identity;
      revision++;
      status = SessionStatus.signedIn;
    } catch (failure) {
      if (operation == _operation) error = failure;
    } finally {
      if (operation == _operation) {
        busy = false;
        _notify();
      }
    }
  }

  Future<void> _expire(String expiredToken) async {
    // A late 401 from an earlier session must not sign out a newer account.
    if (await tokens.read() != expiredToken) return;
    await tokens.clear();
    _operation++;
    revision++;
    user = null;
    busy = false;
    status = SessionStatus.signedOut;
    error = const ApiFailure(ApiFailureKind.unauthorized, statusCode: 401);
    _notify();
  }

  Future<void> signOut() async {
    if (busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await api.request('POST', 'logout');
      await tokens.clear();
      _operation++;
      revision++;
      user = null;
      status = SessionStatus.signedOut;
    } catch (failure) {
      if (failure is ApiFailure && failure.statusCode == 403) {
        // Inactive accounts cannot call the server's authenticated logout.
        // Remove their local credential so the device can still sign out.
        await tokens.clear();
        _operation++;
        revision++;
        user = null;
        status = SessionStatus.signedOut;
        return;
      }
      // Failed revocation keeps the active session available for retry.
      if (status != SessionStatus.signedOut) error = failure;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> validateAccount() async {
    final operation = _operation;
    try {
      final identity = OwnerUser.fromJson(
        jsonObject(await api.request('GET', 'me')),
      );
      if (operation == _operation && !_disposed) user = identity;
    } on ApiFailure catch (failure) {
      if (failure.statusCode == 403 && operation == _operation) {
        await tokens.clear();
        _operation++;
        revision++;
        user = null;
        busy = false;
        status = SessionStatus.signedOut;
        error = failure;
        _notify();
      }
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _operation++;
    api.onUnauthorized = null;
    super.dispose();
  }
}
