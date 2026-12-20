class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthSession {
  const AuthSession(this.token, this.name, this.email);
  final String token, name, email;
}
