/// Contract for monitoring village network availability and offline sync state.
abstract interface class ConnectivityService {
  Future<bool> get isConnected;
  Stream<bool> get onStatusChanged;
}
