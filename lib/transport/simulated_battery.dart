import 'dart:async';
import 'dart:math';

import '../protocol/frame_codec.dart';
import '../protocol/telemetry.dart';
import 'battery_transport.dart';

/// Behaves like a 16-cell LiFePO4 pack behind a BLE characteristic:
/// drifting cells, a charge/discharge cycle, 20-byte notifications and
/// an occasional corrupted byte.
class SimulatedBattery implements BatteryTransport {
  SimulatedBattery({
    this.period = const Duration(milliseconds: 500),
    this.corruptionRate = 0.02,
    int seed = 7,
  }) : _random = Random(seed) {
    _offsets = List.generate(16, (_) => _random.nextInt(24) - 12);
  }

  static const mtu = 20;

  final Duration period;
  final double corruptionRate;
  final Random _random;
  late final List<int> _offsets;
  Timer? _timer;
  StreamController<List<int>>? _controller;
  int _tick = 0;
  double _soc = 68;

  @override
  Stream<List<int>> connect() {
    final controller = StreamController<List<int>>();
    _controller = controller;
    _timer = Timer.periodic(period, (_) => _emit(controller));
    return controller.stream;
  }

  @override
  Future<void> disconnect() async {
    _timer?.cancel();
    await _controller?.close();
  }

  void _emit(StreamController<List<int>> out) {
    final bytes = encodeFrame(Frame(FrameType.telemetry, next().toPayload()));
    if (_random.nextDouble() < corruptionRate) {
      bytes[_random.nextInt(bytes.length)] ^= 0x10;
    }
    for (var i = 0; i < bytes.length; i += mtu) {
      out.add(bytes.sublist(i, min(i + mtu, bytes.length)));
    }
  }

  Telemetry next() {
    _tick++;
    final wave = sin(_tick / 24);
    final amps = wave * 38 + _random.nextDouble() * 2;
    _soc = (_soc + amps * 0.0015).clamp(5, 100);
    final base = 3180 + _soc * 1.6 + amps * 1.4;
    final cells = [
      for (final offset in _offsets) (base + offset + _random.nextInt(4)).round(),
    ];
    final temperature = 27 + amps.abs() * 0.22;
    var alarms = 0;
    if (cells.any((c) => c > 3450)) alarms |= 1 << PackAlarm.cellOverVoltage.index;
    if (cells.any((c) => c < 3000)) alarms |= 1 << PackAlarm.cellUnderVoltage.index;
    if (temperature > 45) alarms |= 1 << PackAlarm.overTemperature.index;
    if (amps.abs() > 38.5) alarms |= 1 << PackAlarm.overCurrent.index;
    return Telemetry(
      cellMillivolts: cells,
      currentMilliamps: (amps * 1000).round(),
      temperatureDeciC: (temperature * 10).round(),
      stateOfCharge: _soc.round(),
      alarmBits: alarms,
    );
  }
}
