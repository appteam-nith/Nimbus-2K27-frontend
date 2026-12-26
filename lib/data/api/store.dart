import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps small secrets on the phone.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class PhoneStore implements SecretStore {
  const PhoneStore([this.storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage storage;

  /// An unreadable value, such as one restored from another phone's backup,
  /// counts as missing.
  @override
  Future<String?> read(String key) async {
    try {
      return await storage.read(key: key);
    } on PlatformException {
      await storage.delete(key: key);
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) =>
      storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => storage.delete(key: key);
}

/// For tests and tools.
class MemoryStore implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}
