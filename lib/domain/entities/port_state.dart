/// The result state of a single port probe.
enum PortState {
  /// TCP handshake completed — a service is listening.
  open,

  /// Connection was immediately refused (RST received) — nothing listening.
  closed,

  /// No response within timeout — firewall or packet drop is likely.
  filtered,
}
