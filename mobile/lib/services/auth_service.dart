import 'api_client.dart';
import '../models/session_credentials.dart';

class AuthService {
  AuthService(this.api);
  final ApiClient api;
  Future<void> register(String email, String username, String password) async {
    await api.request(
      'POST',
      '/api/auth/register',
      authenticated: false,
      body: {
        'email': email.trim(),
        'userId': username.trim(),
        'password': password,
      },
    );
  }

  Future<SessionCredentials> login(String identifier, String password) async {
    final data = await api.request(
      'POST',
      '/api/auth/login',
      authenticated: false,
      body: {'identifier': identifier.trim(), 'password': password},
    );
    return SessionCredentials.fromJson(data);
  }

  Future<SessionCredentials> refresh(String refreshToken) async {
    final data = await api.request(
      'POST',
      '/api/auth/refresh',
      authenticated: false,
      body: {'refreshToken': refreshToken},
    );
    return SessionCredentials.fromJson(data);
  }

  Future<void> logout(String refreshToken) async {
    await api.request(
      'POST',
      '/api/auth/logout',
      authenticated: false,
      body: {'refreshToken': refreshToken},
    );
  }
}
