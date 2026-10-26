class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    this.workerId,
    this.mobile,
  });

  final String accessToken;
  final String refreshToken;
  final String? workerId;
  final String? mobile;

  factory AuthSession.fromJson(Map<String, dynamic> json, {String? mobile}) {
    final user = json['user'] as Map<String, dynamic>?;
    return AuthSession(
      accessToken: (json['accessToken'] ?? json['token'] ?? '') as String,
      refreshToken: (json['refreshToken'] ?? '') as String,
      workerId:
          json['workerId'] as String? ??
          json['userId'] as String? ??
          user?['id'] as String?,
      mobile: mobile,
    );
  }

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'workerId': workerId,
    'mobile': mobile,
  };
}
