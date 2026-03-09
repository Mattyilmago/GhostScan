import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides fast offline MAC-address → vendor-name lookups using the bundled
/// IEEE OUI database (`assets/data/oui.csv`).
///
/// The CSV is ~8 MB and is parsed exactly once in a background isolate via
/// [compute], then cached as a [Map] for O(1) subsequent lookups.
class OuiRepository {
  Map<String, String>? _cache;

  /// Returns the vendor name for [mac], or `null` if the prefix is unknown.
  ///
  /// [mac] accepts any common separator format:
  ///   `00:11:22:33:44:55`, `00-11-22-33-44-55`, `001122334455`
  Future<String?> lookup(String mac) async {
    final map = await _ensureLoaded();
    final normalized = _strip(mac);
    if (normalized.length < 6) return null;
    return map[normalized.substring(0, 6)];
  }

  Future<Map<String, String>> _ensureLoaded() async {
    if (_cache != null) return _cache!;
    final csv = await rootBundle.loadString('assets/data/oui.csv');
    // compute() runs _parseCsv in a separate Dart isolate so the UI thread
    // never stutters while processing 80 000+ rows.
    _cache = await compute(_parseCsv, csv);
    return _cache!;
  }

  // ── Static helpers (must be top-level or static to be sent to an isolate) ──

  static Map<String, String> _parseCsv(String csv) {
    final result = <String, String>{};
    bool firstLine = true;
    for (final line in csv.split('\n')) {
      if (firstLine) {
        firstLine = false;
        continue; // skip header row
      }
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final fields = _parseCsvLine(trimmed);
      if (fields.length < 2) continue;
      final prefix = _strip(fields[0].trim());
      if (prefix.length < 6) continue;
      result[prefix.substring(0, 6)] = fields[1].trim();
    }
    return result;
  }

  /// Minimal RFC-4180 CSV parser: handles double-quoted fields that may
  /// contain commas (e.g. `"Cisco Systems, Inc"`).
  static List<String> _parseCsvLine(String line) {
    final result = <String>[];
    var inQuotes = false;
    final current = StringBuffer();
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        result.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    result.add(current.toString());
    return result;
  }

  /// Strips MAC separators and upper-cases for consistent Map keys.
  static String _strip(String mac) => mac
      .toUpperCase()
      .replaceAll(':', '')
      .replaceAll('-', '')
      .replaceAll('.', '');
}

/// Global provider — same [OuiRepository] instance reused everywhere.
final ouiRepositoryProvider = Provider<OuiRepository>((ref) => OuiRepository());
