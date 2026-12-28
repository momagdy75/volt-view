import 'dart:typed_data';

import 'crc16.dart';

class Frame {
  const Frame(this.type, this.payload);
  final int type;
  final Uint8List payload;
}

abstract final class FrameType {
  static const telemetry = 0x01;
}

/// Wire format: `AA 55 | type:u8 | length:u8 | payload | crc16:u16le`.
/// The CRC covers type, length and payload.
Uint8List encodeFrame(Frame frame) {
  if (frame.payload.length > 255) throw ArgumentError('Payload too long');
  final body = [frame.type, frame.payload.length, ...frame.payload];
  final crc = crc16(body);
  return Uint8List.fromList([0xAA, 0x55, ...body, crc & 0xFF, crc >> 8]);
}

/// Rebuilds frames from a BLE notification stream.
///
/// Notifications are cut at the MTU, so a frame may arrive in several pieces,
/// several frames may arrive at once, and bytes may be lost. The decoder keeps
/// a buffer, and after a bad checksum it moves on by one byte to resynchronise.
class FrameDecoder {
  final List<int> _buffer = [];
  int rejectedFrames = 0;

  List<Frame> add(List<int> chunk) {
    _buffer.addAll(chunk);
    final frames = <Frame>[];
    while (true) {
      final start = _findHeader();
      if (start < 0) break;
      if (start > 0) _buffer.removeRange(0, start);
      if (_buffer.length < 4) break;
      final total = 4 + _buffer[3] + 2;
      if (_buffer.length < total) break;
      final body = _buffer.sublist(2, total - 2);
      final expected = _buffer[total - 2] | (_buffer[total - 1] << 8);
      if (crc16(body) == expected) {
        frames.add(Frame(body[0], Uint8List.fromList(body.sublist(2))));
        _buffer.removeRange(0, total);
      } else {
        rejectedFrames++;
        _buffer.removeAt(0);
      }
    }
    return frames;
  }

  /// Index of the next header, or -1. Keeps a trailing 0xAA, which may be the
  /// first half of a header whose second byte has not arrived yet.
  int _findHeader() {
    for (var i = 0; i + 1 < _buffer.length; i++) {
      if (_buffer[i] == 0xAA && _buffer[i + 1] == 0x55) return i;
    }
    final keepLast = _buffer.isNotEmpty && _buffer.last == 0xAA;
    _buffer.clear();
    if (keepLast) _buffer.add(0xAA);
    return -1;
  }
}
