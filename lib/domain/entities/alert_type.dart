/// Categories of security alert the app can raise.
enum AlertType {
  /// A previously unseen MAC address appeared on the network.
  newDevice,

  /// A known IP started responding with a different MAC (ARP poisoning).
  arpSpoof,

  /// An open port matches a known vulnerable service/CVE.
  vuln,

  /// An SSID was detected with a BSSID that differs from the trusted one.
  rogueAp,
}
