import 'dart:async';

import 'package:flutter/foundation.dart';

import '../protocol/frame_codec.dart';
import '../protocol/telemetry.dart';
import '../transport/battery_transport.dart';

enum LinkState { disconnected, connecting, live }

class BatteryController extends ChangeNotifier {
  BatteryController(this._transport);

  static const historyLength = 120;

  final BatteryTransport _transport;
  FrameDecoder _decoder = FrameDecoder();
  StreamSubscription<List<int>>? _subscription;

  LinkState link = LinkState.disconnected;
  Telemetry? latest;
  final List<double> powerHistory = [];
  int framesReceived = 0;
  int get framesRejected => _decoder.rejectedFrames;

  void connect() {
    if (link != LinkState.disconnected) return;
    link = LinkState.connecting;
    _decoder = FrameDecoder();
    framesReceived = 0;
    _subscription = _transport.connect().listen(_onBytes);
    notifyListeners();
  }

  Future<void> disconnect() async {
    link = LinkState.disconnected;
    notifyListeners();
    await _subscription?.cancel();
    await _transport.disconnect();
  }

  void _onBytes(List<int> chunk) {
    var changed = false;
    for (final frame in _decoder.add(chunk)) {
      if (frame.type != FrameType.telemetry) continue;
      final Telemetry sample;
      try {
        sample = Telemetry.fromPayload(frame.payload);
      } on FormatException {
        continue;
      }
      latest = sample;
      link = LinkState.live;
      framesReceived++;
      powerHistory.add(sample.watts);
      if (powerHistory.length > historyLength) powerHistory.removeAt(0);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _transport.disconnect();
    super.dispose();
  }
}
