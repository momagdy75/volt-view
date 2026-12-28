import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:volt_view/protocol/crc16.dart';
import 'package:volt_view/protocol/frame_codec.dart';
import 'package:volt_view/protocol/telemetry.dart';

const sample = Telemetry(
  cellMillivolts: [3301, 3312, 3298, 3305],
  currentMilliamps: -12500,
  temperatureDeciC: -45,
  stateOfCharge: 64,
  alarmBits: 0x05,
);

Uint8List wire() => encodeFrame(Frame(FrameType.telemetry, sample.toPayload()));

void main() {
  test('crc16 matches the published MODBUS check value', () {
    expect(crc16('123456789'.codeUnits), 0x4B37);
  });

  test('telemetry survives a round trip, including negative values', () {
    final frame = FrameDecoder().add(wire()).single;
    final decoded = Telemetry.fromPayload(frame.payload);
    expect(decoded.cellMillivolts, sample.cellMillivolts);
    expect(decoded.amps, -12.5);
    expect(decoded.celsius, -4.5);
    expect(decoded.delta, 14);
    expect(decoded.alarms, {PackAlarm.cellOverVoltage, PackAlarm.overTemperature});
  });

  test('reassembles a frame delivered one byte at a time', () {
    final decoder = FrameDecoder();
    final frames = [
      for (final byte in wire()) ...decoder.add([byte])
    ];
    expect(frames, hasLength(1));
  });

  test('splits several frames that arrive in one notification', () {
    expect(FrameDecoder().add([...wire(), ...wire(), ...wire()]), hasLength(3));
  });

  test('drops a corrupted frame and recovers on the next one', () {
    final broken = wire()..[7] ^= 0xFF;
    final decoder = FrameDecoder();
    expect(decoder.add([0x00, 0xAA, ...broken, ...wire()]), hasLength(1));
    expect(decoder.rejectedFrames, greaterThan(0));
  });

  test('rejects a payload whose length disagrees with its cell count', () {
    expect(() => Telemetry.fromPayload(Uint8List.fromList([4, 0, 1])),
        throwsFormatException);
  });
}
