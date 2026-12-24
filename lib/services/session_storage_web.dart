import 'dart:js_interop';

@JS('window.localStorage')
external _WebStorage get _localStorage;

extension type _WebStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

Future<void> write(String key, String value) async {
  try {
    _localStorage.setItem('unimanager_$key', value);
  } catch (_) {}
}

Future<String?> read(String key) async {
  try {
    return _localStorage.getItem('unimanager_$key');
  } catch (_) {
    return null;
  }
}

Future<void> delete(String key) async {
  try {
    _localStorage.removeItem('unimanager_$key');
  } catch (_) {}
}
