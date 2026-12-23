import 'package:shared_preferences/shared_preferences.dart';

/// Où vivent les données. Remplacez [LocalStorage] par une implémentation
/// en ligne (Firebase, API) pour partager les réservations entre téléphones.
abstract class Storage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class LocalStorage implements Storage {
  final _prefs = SharedPreferencesAsync();
  @override
  Future<String?> read(String key) => _prefs.getString(key);
  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);
}

class MemoryStorage implements Storage {
  final data = <String, String>{};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
}
