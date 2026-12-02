/// Contract for offline-first on-device storage and sync queuing.
abstract interface class LocalStorageService {
  Future<void> saveString(String key, String value);
  Future<String?> readString(String key);
}
