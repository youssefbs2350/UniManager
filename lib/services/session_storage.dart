import 'session_storage_io.dart'
    if (dart.library.js_interop) 'session_storage_web.dart' as impl;

/// Stockage persistant cross-plateforme (localStorage sur Web, fichier local sur Mobile/Desktop)
/// sans dépendance plugin native pour une compatibilité maximale.
abstract class SessionStorage {
  static Future<void> write(String key, String value) => impl.write(key, value);
  static Future<String?> read(String key) => impl.read(key);
  static Future<void> delete(String key) => impl.delete(key);
}
