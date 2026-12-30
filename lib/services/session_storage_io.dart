import 'dart:convert';
import 'dart:io';

File _storeFile() {
  return File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}unimanager_session.json');
}

Map<String, dynamic> _readAllSync() {
  try {
    final file = _storeFile();
    if (!file.existsSync()) return {};
    final content = file.readAsStringSync();
    final decoded = jsonDecode(content);
    return decoded is Map<String, dynamic> ? decoded : {};
  } catch (_) {
    return {};
  }
}

void _writeAllSync(Map<String, dynamic> data) {
  try {
    _storeFile().writeAsStringSync(jsonEncode(data));
  } catch (_) {}
}

Future<void> write(String key, String value) async {
  final data = _readAllSync();
  data[key] = value;
  _writeAllSync(data);
}

Future<String?> read(String key) async {
  final data = _readAllSync();
  return data[key]?.toString();
}

Future<void> delete(String key) async {
  final data = _readAllSync();
  data.remove(key);
  _writeAllSync(data);
}
