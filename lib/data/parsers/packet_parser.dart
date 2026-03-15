class PacketParser {
  PacketParser._();

  static String hexToAscii(String hex, {int maxChars = 256}) {
    if (hex.isEmpty) return '';
    final clean = hex.toLowerCase().replaceAll(RegExp(r'[^0-9a-f]'), '');
    final evenLength = clean.length - (clean.length % 2);
    final limit = (maxChars * 2).clamp(0, evenLength);
    final out = StringBuffer();

    for (var i = 0; i < limit; i += 2) {
      final byte = int.tryParse(clean.substring(i, i + 2), radix: 16);
      if (byte == null) continue;
      if (byte >= 32 && byte <= 126) {
        out.writeCharCode(byte);
      } else {
        out.write('.');
      }
    }

    return out.toString();
  }

  static String formatHexDump(String hex, {int bytesPerRow = 16}) {
    if (hex.isEmpty) return '';
    final clean = hex.toLowerCase().replaceAll(RegExp(r'[^0-9a-f]'), '');
    final evenLength = clean.length - (clean.length % 2);
    if (evenLength == 0) return '';

    final out = StringBuffer();
    final totalBytes = evenLength ~/ 2;

    for (var rowStart = 0; rowStart < totalBytes; rowStart += bytesPerRow) {
      final rowEnd = (rowStart + bytesPerRow).clamp(0, totalBytes);
      final offset = rowStart.toRadixString(16).padLeft(4, '0');
      out.write(offset);
      out.write(': ');

      for (var i = rowStart; i < rowEnd; i++) {
        final hexPos = i * 2;
        out.write(clean.substring(hexPos, hexPos + 2));
        if (i < rowEnd - 1) out.write(' ');
      }
      out.writeln();
    }

    return out.toString().trimRight();
  }
}
