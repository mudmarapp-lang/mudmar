import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../../core/pagination/page.dart';
import '../../core/pagination/paged_controller.dart';
import '../auth/session_controller.dart';
import '../owner/data/owner_models.dart';
import '../owner/data/owner_repository.dart';

enum OwnerContextStatus { loading, choosing, empty, ready, denied, failed }

/// Stored labels are hints only; permissions always come from the server.
/// Revision changes dispose all scoped lists and open selector routes.
class OwnerContext extends ChangeNotifier {
  OwnerContext(this.repository, this.session, this.preferences) {
    organizations = PagedController(
      loadPage: repository.organizations,
      idOf: (item) => item.id,
    );
    session.addListener(_sessionChanged);
    repository.api.onAccessFailure = _accessFailed;
    scheduleMicrotask(_sessionChanged);
  }
  final OwnerRepository repository;
  final SessionController session;
  final SharedPreferences preferences;
  late final PagedController<Organization> organizations;
  OwnerContextStatus status = OwnerContextStatus.loading;
  Organization? organization;
  OwnerPlace? place;
  OwnerAccess? access;
  Object? error;
  int revision = 0;
  int _generation = 0;
  int? _sessionRevision;
  bool _disposed = false;
  final Set<String> _refreshedFailures = {};
  int _nativeInteractions = 0;
  bool _resumePending = false;

  void resume() {
    if (_nativeInteractions > 0) {
      _resumePending = true;
      return;
    }
    unawaited(refreshAccess());
  }

  VoidCallback deferNativeResume() {
    _nativeInteractions++;
    var ended = false;
    return () {
      if (ended) return;
      ended = true;
      _nativeInteractions--;
      if (_nativeInteractions == 0 && _resumePending) {
        _resumePending = false;
        scheduleMicrotask(() {
          if (!_disposed) unawaited(refreshAccess());
        });
      }
    };
  }

  String get _key =>
      'owner_context_${Uri.encodeComponent(repository.api.config.baseUri.toString())}_${session.user?.id}';
  bool get canCreateOrganization =>
      (session.user?.isAdmin ?? false) ||
      (access?.canCreateOrganization ?? false);
  bool allows(String permission, {bool organizationWide = false}) =>
      status == OwnerContextStatus.ready &&
      (access?.allows(permission, organizationWide: organizationWide) ?? false);
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _current(int generation) =>
      !_disposed &&
      generation == _generation &&
      session.status == SessionStatus.signedIn;

  void _sessionChanged() {
    if (_disposed) return;
    if (session.status != SessionStatus.signedIn) {
      if (_sessionRevision != null || organization != null) {
        _generation++;
        revision++;
        organization = null;
        place = null;
        access = null;
        _sessionRevision = null;
        status = OwnerContextStatus.loading;
        organizations.reset();
        _notify();
      }
      return;
    }
    if (_sessionRevision == session.revision) return;
    _sessionRevision = session.revision;
    unawaited(bootstrap());
  }

  Future<void> bootstrap() async {
    _refreshedFailures.clear();
    final generation = ++_generation;
    revision++;
    organization = null;
    place = null;
    access = null;
    error = null;
    status = OwnerContextStatus.loading;
    _notify();
    await organizations.refresh();
    if (!_current(generation)) return;
    if (organizations.error != null) {
      error = organizations.error;
      status = OwnerContextStatus.failed;
    } else if (organizations.total == 0) {
      await preferences.remove(_key);
      if (!_current(generation)) return;
      status = OwnerContextStatus.empty;
    } else {
      Organization? remembered;
      final saved = preferences.getString(_key);
      if (saved != null) {
        try {
          remembered = Organization.fromJson(jsonObject(jsonDecode(saved)));
        } catch (_) {
          await preferences.remove(_key);
        }
      }
      if (!_current(generation)) return;
      if (organizations.total == 1) {
        await selectOrganization(organizations.items.single, restore: true);
        return;
      }
      if (remembered != null) {
        // Validate membership directly; do not fetch preceding pages just to
        // locate a remembered organization from a later page.
        final fresh = organizations.items
            .where((item) => item.id == remembered!.id)
            .firstOrNull;
        await selectOrganization(fresh ?? remembered, restore: true);
        return;
      }
      status = OwnerContextStatus.choosing;
    }
    _notify();
  }

  Future<void> selectOrganization(
    Organization selected, {
    bool restore = false,
  }) async {
    _refreshedFailures.clear();
    final generation = ++_generation;
    revision++;
    status = OwnerContextStatus.loading;
    organization = selected;
    place = null;
    access = null;
    error = null;
    _notify();
    try {
      final result = await repository.access(selected.id);
      if (!_current(generation)) return;
      _validateAccess(result, selected.id);
      await preferences.setString(
        _key,
        jsonEncode({
          'id': selected.id,
          'name': selected.name,
          'is_active': true,
        }),
      );
      if (!_current(generation)) return;
      access = result;
      status = OwnerContextStatus.ready;
    } catch (failure) {
      if (!_current(generation)) return;
      error = failure;
      if (failure is ApiFailure && [403, 404].contains(failure.statusCode)) {
        await preferences.remove(_key);
        if (!_current(generation)) return;
        if (restore) {
          organization = null;
          status = OwnerContextStatus.choosing;
        } else {
          status = OwnerContextStatus.denied;
        }
      } else {
        status = OwnerContextStatus.failed;
      }
    }
    _notify();
  }

  void _validateAccess(OwnerAccess result, int id) {
    if (result.organizationId != id ||
        !['all', 'specific'].contains(result.scope)) {
      throw const FormatException('Invalid access scope.');
    }
  }

  Future<void> refreshAccess({bool fromFailure = false}) async {
    if (status == OwnerContextStatus.loading ||
        session.status != SessionStatus.signedIn) {
      return;
    }
    if (!fromFailure) _refreshedFailures.clear();
    final selected = organization;
    if (selected == null) {
      await bootstrap();
      return;
    }
    final previousPlace = place;
    final generation = ++_generation;
    revision++;
    status = OwnerContextStatus.loading;
    access = null;
    place = null;
    error = null;
    _notify();
    try {
      // Detect account inactivity as well as revoked organization membership.
      await session.validateAccount();
      final result = await repository.access(selected.id);
      if (!_current(generation)) return;
      _validateAccess(result, selected.id);
      OwnerPlace? validPlace;
      if (previousPlace != null && result.allows('places.view')) {
        try {
          validPlace = await repository.place(selected.id, previousPlace.id);
        } on ApiFailure catch (failure) {
          if (![403, 404].contains(failure.statusCode)) rethrow;
        }
      }
      if (!_current(generation)) return;
      access = result;
      place = validPlace;
      status = OwnerContextStatus.ready;
    } catch (failure) {
      if (!_current(generation)) return;
      error = failure;
      status = failure is ApiFailure && [403, 404].contains(failure.statusCode)
          ? OwnerContextStatus.denied
          : OwnerContextStatus.failed;
      if (status == OwnerContextStatus.denied) await preferences.remove(_key);
    }
    _notify();
  }

  Future<void> selectPlace(OwnerPlace? selected) async {
    final selectedOrganization = organization;
    if (selectedOrganization == null || status != OwnerContextStatus.ready) {
      return;
    }
    if (selected != null &&
        selected.organizationId != selectedOrganization.id) {
      throw ArgumentError('Place does not belong to selected organization.');
    }
    place = selected;
    await refreshAccess();
  }

  void _accessFailed(String path, String token) {
    if (status != OwnerContextStatus.ready || organization == null) return;
    if (!path.startsWith('owner/organizations/${organization!.id}/')) return;
    // A backend denial can outlive a permission refresh. Bound recovery to one
    // automatic attempt per path, avoiding refresh/rebuild/request loops.
    final generation = _generation;
    unawaited(() async {
      if (await session.tokens.read() != token || !_current(generation)) return;
      if (!_refreshedFailures.add(path)) return;
      await refreshAccess(fromFailure: true);
    }());
  }

  void chooseOrganization() {
    _generation++;
    revision++;
    organization = null;
    place = null;
    access = null;
    error = null;
    status = OwnerContextStatus.choosing;
    _notify();
    unawaited(organizations.refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    session.removeListener(_sessionChanged);
    repository.api.onAccessFailure = null;
    organizations.dispose();
    super.dispose();
  }
}
