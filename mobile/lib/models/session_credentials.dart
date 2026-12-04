class SessionCredentials {
  const SessionCredentials({
    required this.token,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.refreshTokenExpiresAt,
  });
  final String token;
  final String refreshToken;
  final DateTime accessTokenExpiresAt;
  final DateTime refreshTokenExpiresAt;

  factory SessionCredentials.fromJson(Map<String, dynamic> json) {
    final token = json['token'] as String;
    final refresh = json['refreshToken'] as String;
    final accessExpiry = DateTime.parse(json['accessTokenExpiresAt'] as String)
        .toUtc();
    final refreshExpiry = DateTime.parse(
      json['refreshTokenExpiresAt'] as String,
    ).toUtc();
    if (token.isEmpty ||
        refresh.isEmpty ||
        !refreshExpiry.isAfter(accessExpiry)) {
      throw const FormatException('Invalid session credentials');
    }
    return SessionCredentials(
      token: token,
      refreshToken: refresh,
      accessTokenExpiresAt: accessExpiry,
      refreshTokenExpiresAt: refreshExpiry,
    );
  }
  Map<String, dynamic> toJson() => {
    'token': token,
    'refreshToken': refreshToken,
    'accessTokenExpiresAt': accessTokenExpiresAt.toUtc().toIso8601String(),
    'refreshTokenExpiresAt': refreshTokenExpiresAt.toUtc().toIso8601String(),
  };
}
