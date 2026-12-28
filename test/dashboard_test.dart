import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volt_view/protocol/frame_codec.dart';
import 'package:volt_view/state/battery_controller.dart';
import 'package:volt_view/transport/battery_transport.dart';
import 'package:volt_view/ui/dashboard.dart';

import 'protocol_test.dart' show sample;

class FakeTransport implements BatteryTransport {
  final bytes = StreamController<List<int>>.broadcast();
  @override
  Stream<List<int>> connect() => bytes.stream;
  @override
  Future<void> disconnect() async {}
}

void main() {
  testWidgets('shows live readings and named alarms', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.reset);
    final transport = FakeTransport();
    final controller = BatteryController(transport);
    await tester.pumpWidget(MaterialApp(home: Dashboard(controller: controller)));
    expect(find.textContaining('No readings yet'), findsOneWidget);

    controller.connect();
    transport.bytes.add(encodeFrame(Frame(FrameType.telemetry, sample.toPayload())));
    await tester.pump();
    await tester.pump();

    expect(find.text('64%'), findsOneWidget);
    expect(find.text('-12.5 A'), findsOneWidget);
    expect(find.text('Pack temperature is too high'), findsOneWidget);
  });
}
