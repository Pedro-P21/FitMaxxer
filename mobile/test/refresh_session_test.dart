import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/models/session_credentials.dart';
import 'package:mobile/providers/session_provider.dart';
import 'package:mobile/services/api_client.dart';
import 'package:mobile/services/token_store.dart';

import 'session_provider_test.dart'
    show MemoryTokenStore, token, credentialsJson, savedProfile;

class ControlledTokenStore extends MemoryTokenStore {
  ControlledTokenStore(super.token);
  bool failClear = false;
  Completer<void>? writeGate;
  final writeStarted = Completer<void>();
  @override
  Future<void> write(SessionCredentials credentials) async {
    if (writeGate != null) {
      if (!writeStarted.isCompleted) writeStarted.complete();
      await writeGate!.future;
    }
    await super.write(credentials);
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Secure storage unavailable');
    await super.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ApiClient api;
  late SessionProvider session;
  late MemoryTokenStore store;
  SessionProvider setup(
    FutureOr<http.Response> Function(http.Request) handler, {
    String? saved,
    MemoryTokenStore? storage,
  }) {
    store = storage ?? MemoryTokenStore(saved ?? token());
    api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((r) async => handler(r)),
    );
    session = SessionProvider(api: api, store: store);
    addTearDown(() {
      session.dispose();
      api.close();
    });
    return session;
  }

  http.Response pair({String refresh = 'rotated-refresh'}) => http.Response(
    jsonEncode(credentialsJson(token(), refresh: refresh)),
    200,
  );

  test('expired access restores through refresh without sending bearer credentials to refresh', () async {
    var renewals = 0;
    setup((r) {
      if (r.url.path.endsWith('/refresh')) {
        renewals++;
        expect(r.headers['Authorization'], isNull);
        expect(jsonDecode(r.body), {'refreshToken': 'refresh-token'});
        return pair();
      }
      return http.Response(jsonEncode(savedProfile), 200);
    }, saved: token(expired: true));
    await session.restore();
    expect(session.stage, SessionStage.ready);
    expect(renewals, 1);
    expect(store.credentials!.refreshToken, 'rotated-refresh');
    expect(api.token, store.credentials!.token);
  });

  test('concurrent protected requests share one renewal and remain separate requests', () async {
    final response = Completer<http.Response>();
    var renewals = 0, protected = 0;
    setup((r) {
      if (r.url.path.endsWith('/refresh')) {
        renewals++;
        return response.future;
      }
      protected++;
      return http.Response(jsonEncode(savedProfile), 200);
    });
    await session.restore();
    protected = 0;
    api.token = token(expired: true);
    final requests = List.generate(
      5,
      (_) => api.request('GET', '/api/profiles'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(renewals, 1);
    expect(protected, 0);
    response.complete(pair());
    await Future.wait(requests);
    expect(protected, 5);
    expect(renewals, 1);
    expect(session.stage, SessionStage.ready);
  });

  test(
    'concurrent 401 responses renew once and retry each protected request once',
    () async {
      var renewals = 0, attempts = 0;
      var reject = false;
      setup((r) {
        if (r.url.path.endsWith('/refresh')) {
          renewals++;
          return pair();
        }
        if (reject) {
          attempts++;
          if (renewals == 0) return http.Response('{}', 401);
        }
        return http.Response(jsonEncode(savedProfile), 200);
      });
      await session.restore();
      reject = true;
      await Future.wait(
        List.generate(4, (_) => api.request('GET', '/api/profiles')),
      );
      expect(renewals, 1);
      expect(attempts, 8);
    },
  );

  test('a second 401 ends the session without a renewal loop', () async {
    var renewals = 0, reject = false;
    setup((r) {
      if (r.url.path.endsWith('/refresh')) {
        renewals++;
        return pair();
      }
      return reject
          ? http.Response('{}', 401)
          : http.Response(jsonEncode(savedProfile), 200);
    });
    await session.restore();
    reject = true;
    await expectLater(
      api.request('GET', '/api/profiles'),
      throwsA(isA<ApiException>()),
    );
    expect(renewals, 1);
    expect(session.stage, SessionStage.expired);
    expect(store.value, isNull);
  });

  test(
    'offline renewal retains credentials and retry succeeds later',
    () async {
      var offline = true;
      setup((r) {
        if (r.url.path.endsWith('/refresh')) {
          if (offline) throw http.ClientException('offline');
          return pair();
        }
        return http.Response(jsonEncode(savedProfile), 200);
      }, saved: token(expired: true));
      await session.restore();
      expect(session.stage, SessionStage.retry);
      expect(store.credentials!.refreshToken, 'refresh-token');
      offline = false;
      await session.retry();
      expect(session.stage, SessionStage.ready);
      expect(store.credentials!.refreshToken, 'rotated-refresh');
    },
  );

  test('403 and server failures do not renew or end a valid session', () async {
    var code = 200, renewals = 0;
    setup((r) {
      if (r.url.path.endsWith('/refresh')) renewals++;
      return http.Response(code == 200 ? jsonEncode(savedProfile) : '{}', code);
    });
    await session.restore();
    for (final status in [403, 503]) {
      code = status;
      await expectLater(
        api.request('GET', '/api/profiles'),
        throwsA(isA<ApiException>()),
      );
    }
    expect(renewals, 0);
    expect(session.stage, SessionStage.ready);
    expect(store.value, isNotNull);
  });

  test('an ambiguous write connection failure is never retried', () async {
    var writes = 0;
    setup((r) {
      if (r.method == 'POST') {
        writes++;
        throw http.ClientException('response lost');
      }
      return http.Response(jsonEncode(savedProfile), 200);
    });
    await session.restore();
    await expectLater(
      api.request('POST', '/api/recipes', body: {'name': 'Oats'}),
      throwsA(isA<ApiException>()),
    );
    expect(writes, 1);
    expect(session.stage, SessionStage.ready);
  });

  test(
    'offline logout clears both tokens and reopening stays signed out',
    () async {
      setup((r) {
        if (r.url.path.endsWith('/logout')) {
          expect(r.headers['Authorization'], isNull);
          throw http.ClientException('offline');
        }
        return http.Response(jsonEncode(savedProfile), 200);
      });
      await session.restore();
      await session.logout();
      expect(session.stage, SessionStage.signedOut);
      expect(api.token, isNull);
      expect(store.credentials, isNull);
      await session.restore();
      expect(session.stage, SessionStage.signedOut);
    },
  );

  test('logout during renewal prevents resurrection and prevents retrying the original write', () async {
    final response = Completer<http.Response>();
    var writes = 0, loggedOut = false;
    setup((r) {
      if (r.url.path.endsWith('/refresh')) return response.future;
      if (r.url.path.endsWith('/logout')) {
        loggedOut = true;
        return http.Response('', 204);
      }
      if (r.method == 'POST') writes++;
      return http.Response(jsonEncode(savedProfile), 200);
    });
    await session.restore();
    api.token = token(expired: true);
    final pending = api.request('POST', '/api/recipes', body: {'name': 'Oats'});
    final rejected = expectLater(pending, throwsA(isA<ApiException>()));
    await Future<void>.delayed(Duration.zero);
    final logout = session.logout();
    response.complete(pair());
    await rejected;
    await logout;
    expect(writes, 0);
    expect(loggedOut, isTrue);
    expect(store.value, isNull);
    expect(api.token, isNull);
    expect(session.stage, SessionStage.signedOut);
  });

  test(
    'a late protected 401 from an old session cannot expire a new login',
    () async {
      final response = Completer<http.Response>();
      var defer = false;
      setup((r) {
        if (r.url.path.endsWith('/login')) {
          return pair(refresh: 'new-account-refresh');
        }
        if (r.url.path.endsWith('/logout')) return http.Response('', 204);
        if (defer && r.url.path == '/api/old-request') return response.future;
        return http.Response(jsonEncode(savedProfile), 200);
      });
      await session.restore();
      defer = true;
      final pending = api.request('GET', '/api/old-request');
      final rejected = expectLater(pending, throwsA(isA<ApiException>()));
      await Future<void>.delayed(Duration.zero);
      await session.logout();
      await session.authenticate('other', 'password');
      response.complete(http.Response('{}', 401));
      await rejected;
      expect(session.stage, SessionStage.ready);
      expect(store.credentials!.refreshToken, 'new-account-refresh');
    },
  );

  test(
    '30-day expired refresh credentials require login without a request',
    () async {
      var calls = 0;
      setup((r) {
        calls++;
        return http.Response('{}', 500);
      }, saved: token(expired: true));
      final old = store.credentials!;
      store.credentials = SessionCredentials(
        token: old.token,
        refreshToken: old.refreshToken,
        accessTokenExpiresAt: old.accessTokenExpiresAt,
        refreshTokenExpiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      await session.restore();
      expect(calls, 0);
      expect(session.stage, SessionStage.expired);
      expect(store.credentials, isNull);
    },
  );

  test(
    'secure storage replaces a complete pair and removes the legacy token',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'fitmaxxer.accessToken': 'old-jwt',
      });
      final secure = SecureTokenStore();
      expect(await secure.read(), isNull);
      final first = SessionCredentials.fromJson(credentialsJson(token()));
      await secure.write(first);
      final second = SessionCredentials.fromJson(
        credentialsJson(token(), refresh: 'second'),
      );
      await secure.write(second);
      final restored = await secure.read();
      expect(restored!.refreshToken, 'second');
      final all = await const FlutterSecureStorage().readAll();
      expect(all.keys, ['fitmaxxer.sessionCredentials']);
      expect(jsonDecode(all.values.single), second.toJson());
      await secure.clear();
      expect(await secure.read(), isNull);
    },
  );
  test(
    'logout serializes deletion after an in-flight secure-storage write',
    () async {
      final controlled = ControlledTokenStore(token());
      setup((r) {
        if (r.url.path.endsWith('/refresh')) return pair();
        if (r.url.path.endsWith('/logout')) return http.Response('', 204);
        return http.Response(jsonEncode(savedProfile), 200);
      }, storage: controlled);
      await session.restore();
      controlled.writeGate = Completer<void>();
      api.token = token(expired: true);
      final pending = api.request('GET', '/api/profiles');
      final rejected = expectLater(pending, throwsA(isA<ApiException>()));
      await controlled.writeStarted.future;
      final logout = session.logout();
      controlled.writeGate!.complete();
      await logout;
      await rejected;
      expect(store.value, isNull);
      expect(api.token, isNull);
      expect(session.stage, SessionStage.signedOut);
    },
  );

  test(
    'secure-storage deletion failure does not report successful logout',
    () async {
      final controlled = ControlledTokenStore(token());
      setup(
        (r) => http.Response(jsonEncode(savedProfile), 200),
        storage: controlled,
      );
      await session.restore();
      controlled.failClear = true;
      await expectLater(session.logout(), throwsStateError);
      expect(session.stage, SessionStage.ready);
      expect(store.credentials, isNotNull);
      controlled.failClear = false;
      await session.logout();
      expect(session.stage, SessionStage.signedOut);
      expect(store.credentials, isNull);
    },
  );
}
