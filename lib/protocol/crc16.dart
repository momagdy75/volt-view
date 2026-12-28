/// CRC-16/MODBUS, the checksum used by the frame trailer.
int crc16(Iterable<int> bytes) {
  var crc = 0xFFFF;
  for (final byte in bytes) {
    crc ^= byte & 0xFF;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xA001 : crc >> 1;
    }
  }
  return crc;
}
