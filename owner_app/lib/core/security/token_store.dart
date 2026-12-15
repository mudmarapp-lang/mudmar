import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore(this.storage, {required String namespace})
    : _key = 'mudmar_owner_${namespace}_token';
  final FlutterSecureStorage storage;
  final String _key;
  @override
  Future<String?> read() => storage.read(key: _key);
  @override
  Future<void> write(String token) => storage.write(key: _key, value: token);
  @override
  Future<void> clear() => storage.delete(key: _key);
}
