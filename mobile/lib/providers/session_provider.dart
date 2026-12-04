import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/profile.dart';
import '../models/session_credentials.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/token_store.dart';

enum SessionStage {
  starting,
  signedOut,
  checkingProfile,
  onboarding,
  ready,
  expired,
  retry,
}

class SessionProvider extends ChangeNotifier {
  SessionProvider({required this.api, required this.store})
    : auth = AuthService(api),
      profiles = ProfileService(api) {
    api.onUnauthorized = expire;
    api.ensureAccessToken = ensureValidAccessToken;
  }
  final ApiClient api;
  final TokenStore store;
  final AuthService auth;
  final ProfileService profiles;
  SessionStage stage = SessionStage.starting;
  bool busy = false;
  bool registered = false;
  String? error;
  UserProfile? profile;
  ProfileDraft draft = ProfileDraft();
  SessionCredentials? _credentials;
  Future<String>? _renewal;
  Future<void>? _storageWork;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> _serializeStorage(Future<void> Function() work) {
    final previous = _storageWork;
    final result = previous == null
        ? Future<void>.sync(work)
        : previous.then((_) => work());
    _storageWork = result.catchError((Object _) {});
    return result;
  }

  bool _current(int generation) =>
      !_disposed && api.sessionVersion == generation;

  Future<String> ensureValidAccessToken({bool force = false}) {
    if (!force && api.token != null && _valid(api.token!)) {
      return Future.value(api.token!);
    }
    final pending = _renewal;
    if (pending != null) return pending;
    final generation = api.sessionVersion;
    final credentials = _credentials;
    final future = _renew(credentials, generation);
    _renewal = future;
    // Observe completion without creating an unhandled error on a detached future.
    future.then(
      (_) {
        if (identical(_renewal, future)) _renewal = null;
      },
      onError: (Object _, StackTrace _) {
        if (identical(_renewal, future)) _renewal = null;
      },
    );
    return future;
  }

  Future<String> _renew(SessionCredentials? credentials, int generation) async {
    if (credentials == null ||
        !credentials.refreshTokenExpiresAt.isAfter(DateTime.now())) {
      if (_current(generation)) await expire();
      throw const ApiException('Please log in again.', status: 401);
    }
    try {
      final updated = await auth.refresh(credentials.refreshToken);
      if (!_current(generation)) {
        throw const ApiException('The session changed. Please try again.');
      }
      if (!_valid(updated.token)) {
        throw const FormatException('Invalid access token');
      }
      await _serializeStorage(() async {
        if (_current(generation)) await store.write(updated);
      });
      if (!_current(generation)) {
        throw const ApiException('The session changed. Please try again.');
      }
      _credentials = updated;
      api.token = updated.token;
      return updated.token;
    } on ApiException catch (e) {
      if (e.status == 401 && _current(generation)) await expire();
      rethrow;
    } on FormatException {
      // A successful rotation with an unusable response cannot be safely repeated.
      if (_current(generation)) await expire();
      throw const ApiException('Please log in again.', status: 401);
    } on TypeError {
      if (_current(generation)) await expire();
      throw const ApiException('Please log in again.', status: 401);
    }
  }

  static DateTime? expiryOf(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map;
      final seconds = claims['exp'] as num;
      return DateTime.fromMillisecondsSinceEpoch(
        seconds.toInt() * 1000,
        isUtc: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> restore() async {
    final generation = ++api.sessionVersion;
    _renewal = null;
    stage = SessionStage.starting;
    error = null;
    notifyListeners();
    try {
      final credentials = await _serializeRead();
      if (!_current(generation)) return;
      _credentials = credentials;
      if (credentials == null) {
        stage = SessionStage.signedOut;
        api.token = null;
      } else {
        api.token = credentials.token;
        await ensureValidAccessToken();
        if (!_current(generation)) return;
        await loadProfile();
        return;
      }
    } catch (_) {
      if (!_current(generation)) return;
      stage = SessionStage.retry;
      error = 'Your session could not be restored. Please try again.';
    }
    notifyListeners();
  }

  bool _valid(String token) =>
      expiryOf(token)?.isAfter(DateTime.now()) ?? false;
  Future<SessionCredentials?> _serializeRead() async {
    final pending = _storageWork;
    if (pending != null) await pending;
    return store.read();
  }

  Future<void> loadProfile() async {
    final generation = api.sessionVersion;
    stage = SessionStage.checkingProfile;
    error = null;
    notifyListeners();
    try {
      final loaded = await profiles.getProfile();
      if (!_current(generation)) return;
      profile = loaded;
      draft = profile?.toDraft() ?? ProfileDraft();
      stage = profile == null ? SessionStage.onboarding : SessionStage.ready;
    } on ApiException catch (e) {
      if (_current(generation) && stage != SessionStage.expired) {
        stage = SessionStage.retry;
        error = e.message;
      }
    } catch (_) {
      if (_current(generation) && stage != SessionStage.expired) {
        stage = SessionStage.retry;
        error = 'Your profile could not be loaded. Please try again.';
      }
    }
    notifyListeners();
  }

  Future<void> authenticate(
    String identifier,
    String password, {
    String? email,
  }) async {
    if (busy) return;
    final generation = ++api.sessionVersion;
    _renewal = null;
    busy = true;
    registered = false;
    error = null;
    notifyListeners();
    try {
      if (email != null) {
        await auth.register(email, identifier, password);
        if (!_current(generation)) return;
        registered = true;
      }
      final credentials = await auth.login(identifier, password);
      if (!_current(generation)) return;
      if (!_valid(credentials.token)) {
        throw const ApiException('Please log in again.');
      }
      await _serializeStorage(() async {
        if (_current(generation)) await store.write(credentials);
      });
      if (!_current(generation)) return;
      _credentials = credentials;
      api.token = credentials.token;
      await loadProfile();
    } on ApiException catch (e) {
      if (!_current(generation)) return;
      error = registered
          ? 'Your account was created, but login did not complete. Please log in.'
          : e.status == 401
          ? 'Email, username or password is incorrect'
          : e.message;
    } catch (_) {
      if (!_current(generation)) return;
      error = registered
          ? 'Your account was created. Please log in to continue.'
          : 'Login could not be completed. Please try again.';
    } finally {
      if (_current(generation)) busy = false;
      notifyListeners();
    }
  }

  Future<bool> saveProfile() async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      profile = await profiles.save(draft);
      return stage != SessionStage.expired;
    } on ApiException catch (e) {
      if (stage != SessionStage.expired) error = e.message;
      return false;
    } catch (_) {
      error = 'Your profile could not be saved. Please try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void finishOnboarding() {
    stage = SessionStage.ready;
    notifyListeners();
  }

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }

  void loginAgain() {
    stage = SessionStage.signedOut;
    error = null;
    notifyListeners();
  }

  Future<void> expire() async {
    ++api.sessionVersion;
    _renewal = null;
    _credentials = null;
    busy = false;
    api.token = null;
    profile = null;
    draft = ProfileDraft();
    stage = SessionStage.expired;
    error = null;
    notifyListeners();
    try {
      await _serializeStorage(store.clear);
    } catch (_) {
      /* Invalid tokens are rejected on restore too. */
    }
  }

  void acceptProfile(UserProfile updated) {
    if (stage != SessionStage.ready) return;
    profile = updated;
    draft = updated.toDraft();
    notifyListeners();
  }

  Future<void> logout() async {
    final credentials = _credentials;
    final pending = _renewal;
    final generation = ++api.sessionVersion;
    _renewal = null;
    // Invalidate late responses first. A failed deletion must remain visible as
    // a logout failure, otherwise the persisted session could return on restart.
    await _serializeStorage(store.clear);
    if (!_current(generation)) return;
    _credentials = null;
    busy = false;
    api.token = null;
    profile = null;
    draft = ProfileDraft();
    registered = false;
    error = null;
    stage = SessionStage.signedOut;
    notifyListeners();
    if (pending != null) {
      try {
        await pending;
      } catch (_) {
        /* A late renewal cannot restore the session. */
      }
    }
    if (credentials != null) {
      try {
        await auth.logout(credentials.refreshToken);
      } on ApiException {
        /* Offline logout remains local; remote revocation is unconfirmed. */
      }
    }
  }

  Future<void> retry() => api.token == null ? restore() : loadProfile();
  @override
  void dispose() {
    _disposed = true;
    ++api.sessionVersion;
    api.onUnauthorized = null;
    api.ensureAccessToken = null;
    super.dispose();
  }
}
