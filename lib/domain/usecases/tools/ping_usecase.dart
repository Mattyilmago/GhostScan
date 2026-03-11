import 'dart:async';

import 'package:dart_ping/dart_ping.dart';

/// Running statistics for a continuous ping session.
class PingStats {
  const PingStats({
    required this.seq,
    required this.currentMs,
    required this.minMs,
    required this.maxMs,
    required this.avgMs,
    required this.jitterMs,
    required this.sent,
    required this.received,
    this.ttl,
  });

  final int seq;
  final double? currentMs;
  final double minMs;
  final double maxMs;
  final double avgMs;
  final double jitterMs;
  final int sent;
  final int received;
  final int? ttl;

  double get lossPercent => sent == 0 ? 0 : (sent - received) / sent * 100;
}

/// Continuously pings [host] at 1-second intervals and emits [PingStats] updates.
///
/// Call [stop] to cancel; the stream will complete.
class PingUseCase {
  PingUseCase(this.host);

  final String host;

  Ping? _ping;

  Stream<PingStats> start() {
    final controller = StreamController<PingStats>();

    double minMs = double.infinity;
    double maxMs = 0;
    double totalMs = 0;
    int received = 0;
    int sent = 0;
    double? prevRtt;

    _ping = Ping(host, count: null, interval: 1, timeout: 2, ttl: 64);

    StreamSubscription<PingData>? sub;
    sub = _ping!.stream.listen(
      (data) {
        sent++;

        if (data.response != null) {
          final rttUs = data.response!.time?.inMicroseconds ?? 0;
          final rttMs = rttUs / 1000.0;
          received++;

          if (rttMs < minMs) minMs = rttMs;
          if (rttMs > maxMs) maxMs = rttMs;
          totalMs += rttMs;

          final jitter = prevRtt == null ? 0.0 : (rttMs - prevRtt!).abs();
          prevRtt = rttMs;

          if (!controller.isClosed) {
            controller.add(
              PingStats(
                seq: data.response!.seq ?? sent,
                currentMs: rttMs,
                minMs: minMs == double.infinity ? 0 : minMs,
                maxMs: maxMs,
                avgMs: totalMs / received,
                jitterMs: jitter,
                sent: sent,
                received: received,
                ttl: data.response!.ttl,
              ),
            );
          }
        } else if (data.error != null) {
          // Timeout or unreachable — count as packet loss
          if (!controller.isClosed) {
            controller.add(
              PingStats(
                seq: sent,
                currentMs: null,
                minMs: minMs == double.infinity ? 0 : minMs,
                maxMs: maxMs,
                avgMs: received == 0 ? 0 : totalMs / received,
                jitterMs: 0,
                sent: sent,
                received: received,
              ),
            );
          }
        }
      },
      onDone: () {
        if (!controller.isClosed) controller.close();
        sub?.cancel();
      },
      onError: (_) {
        if (!controller.isClosed) controller.close();
        sub?.cancel();
      },
    );

    // Close controller when stream subscription done
    controller.onCancel = () {
      sub?.cancel();
      _ping?.stop();
    };

    return controller.stream;
  }

  void stop() {
    _ping?.stop();
  }
}
