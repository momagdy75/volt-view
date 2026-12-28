/// The seam between the app and the radio.
///
/// The app only ever sees raw notification bytes, so a real BLE plugin can
/// replace the simulator without touching the protocol, state or UI layers.
abstract interface class BatteryTransport {
  Stream<List<int>> connect();
  Future<void> disconnect();
}
