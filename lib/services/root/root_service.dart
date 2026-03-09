import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Checks for root by looking for the `su` binary in common Android paths.
/// Does NOT require any external package.
final isRootedProvider = FutureProvider<bool>((ref) async {
  const paths = [
    '/sbin/su',
    '/system/bin/su',
    '/system/xbin/su',
    '/data/local/xbin/su',
    '/data/local/bin/su',
    '/su/bin/su',
    '/magisk/.core/bin/su',
  ];
  for (final path in paths) {
    if (await File(path).exists()) return true;
  }
  return false;
});
