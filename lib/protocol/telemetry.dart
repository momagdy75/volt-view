import 'dart:typed_data';

enum PackAlarm { cellOverVoltage, cellUnderVoltage, overTemperature, overCurrent }

/// One decoded snapshot of the battery pack.
class Telemetry {
  const Telemetry({
    required this.cellMillivolts,
    required this.currentMilliamps,
    required this.temperatureDeciC,
    required this.stateOfCharge,
    required this.alarmBits,
  });

  final List<int> cellMillivolts;

  /// Positive while charging, negative while discharging.
  final int currentMilliamps;
  final int temperatureDeciC;
  final int stateOfCharge;
  final int alarmBits;

  double get packVolts => cellMillivolts.fold<int>(0, (a, b) => a + b) / 1000;
  double get amps => currentMilliamps / 1000;
  double get watts => packVolts * amps;
  double get celsius => temperatureDeciC / 10;
  int get highestCell => cellMillivolts.reduce((a, b) => a > b ? a : b);
  int get lowestCell => cellMillivolts.reduce((a, b) => a < b ? a : b);

  /// Cell imbalance in millivolts.
  int get delta => highestCell - lowestCell;

  Set<PackAlarm> get alarms => {
        for (final alarm in PackAlarm.values)
          if (alarmBits & (1 << alarm.index) != 0) alarm,
      };

  /// Payload layout (big endian):
  /// `count:u8 | cells:u16*count | current:i32 | temp:i16 | soc:u8 | alarms:u8`
  Uint8List toPayload() {
    final data = ByteData(1 + cellMillivolts.length * 2 + 8);
    data.setUint8(0, cellMillivolts.length);
    var offset = 1;
    for (final cell in cellMillivolts) {
      data.setUint16(offset, cell);
      offset += 2;
    }
    data.setInt32(offset, currentMilliamps);
    data.setInt16(offset + 4, temperatureDeciC);
    data.setUint8(offset + 6, stateOfCharge);
    data.setUint8(offset + 7, alarmBits);
    return data.buffer.asUint8List();
  }

  static Telemetry fromPayload(Uint8List payload) {
    if (payload.isEmpty) throw const FormatException('Empty telemetry payload');
    final data = ByteData.sublistView(payload);
    final count = data.getUint8(0);
    if (count == 0 || payload.length != 1 + count * 2 + 8) {
      throw FormatException('Bad telemetry length', payload.length);
    }
    final offset = 1 + count * 2;
    return Telemetry(
      cellMillivolts: [for (var i = 0; i < count; i++) data.getUint16(1 + i * 2)],
      currentMilliamps: data.getInt32(offset),
      temperatureDeciC: data.getInt16(offset + 4),
      stateOfCharge: data.getUint8(offset + 6),
      alarmBits: data.getUint8(offset + 7),
    );
  }
}
