/// This transport boundary allows repository tests without cloud credentials.
abstract class RealtimeDataSource {
  Stream<Object?> latest(String deviceId);
  Stream<bool> get connected;
  Future<List<Object?>> history(String deviceId, DateTime since);
}
