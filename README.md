# VoltView

A Flutter app that reads a battery pack over a binary Bluetooth Low Energy protocol and shows it live: charge, power, temperature, alarms and every cell.

**[Try the live demo](https://momagdy75.github.io/volt-view/)** in your browser. Nothing to install.

<img src="docs/dashboard.png" width="300" alt="VoltView showing 71 percent charge, a power chart and sixteen cell voltages">

There is no battery to buy. The app ships with a simulated 16-cell pack that behaves like the real thing, including split and corrupted packets.

## Why it is interesting

BLE delivers bytes, not messages. A reading can arrive in several notifications, two readings can share one, and a byte can go missing. The decoder in [`frame_codec.dart`](lib/protocol/frame_codec.dart) handles all three:

- it buffers notifications until a whole frame is present
- it checks a CRC-16 before trusting any value
- after a bad frame it moves on one byte at a time until it finds the next good one

The frame counter at the bottom of the screen shows how many frames were rejected.

## Protocol

| Field | Size | Notes |
| --- | --- | --- |
| Header | 2 | `AA 55` |
| Type | 1 | `01` is telemetry |
| Length | 1 | payload bytes |
| Payload | n | cell count, cells (mV), current (mA), temperature (0.1 °C), charge (%), alarms |
| CRC-16/MODBUS | 2 | little endian, over type, length and payload |

This is the project's own format, not a vendor's.

## Structure

```
lib/protocol    bytes to readings, plain Dart
lib/transport   the BLE seam and the simulator
lib/state       connection state and history
lib/ui          dashboard and chart
```

To use real hardware, implement [`BatteryTransport`](lib/transport/battery_transport.dart) with a BLE plugin. It has two methods, and nothing else changes.

## Run it

```bash
flutter pub get
flutter run
flutter test
```

## Limits

It has been tested with the simulator only, not with a physical battery management system.

MIT licensed. The Inter font is under the SIL Open Font License.
