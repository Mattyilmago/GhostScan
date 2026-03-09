# 👻 GhostScan

> _"See everything. Leave no trace."_

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter)
![Android](https://img.shields.io/badge/Android-API%2026+-3DDC84?style=flat-square&logo=android)
![License](https://img.shields.io/badge/License-MIT-7B2FFF?style=flat-square)
![Status](https://img.shields.io/badge/Status-In%20Development-00FFB2?style=flat-square)

GhostScan is a Flutter-based Android app for hobbyists who want to dig deep into their network. Inspired by Fing, but built for people who want more — packet sniffing, vulnerability scanning, ARP spoofing detection, Bluetooth recon, and a full cybersecurity toolkit, all wrapped in a dark cyberpunk UI.

---

## ⚡ Features

| Module | Description |
|---|---|
| 👁️ **LAN Scanner** | Discover every device on your network — IP, MAC, vendor, hostname |
| 🔫 **Port Scanner** | TCP connect scan (no root) or SYN scan (root) with banner grabbing |
| 🧬 **OS Detection** | Passive OS fingerprinting via TTL, open ports, and service banners |
| 📦 **Packet Analyzer** | Live packet capture via VpnService (no root) or tcpdump (root). Export to `.pcap` |
| 🌐 **HTTP Inspector** | Intercept HTTP/HTTPS requests in real-time — Burp Suite lite on your phone |
| 📡 **WiFi Analyzer** | Signal strength, channel congestion, security type, evil twin detection |
| ☠️ **Vuln Scanner** | Match open ports against a local CVE database. Risk scoring per device |
| 🔐 **ARP Monitor** | Detect ARP spoofing and MITM attacks on your network in real-time |
| 🔵 **BLE Scanner** | Discover Bluetooth Classic and BLE devices with advertisement data |
| 🔑 **Password Auditor** | Check services for known default credentials (no brute force) |
| 📺 **Wake-on-LAN** | Send magic packets to wake up devices remotely |
| 🌍 **mDNS Browser** | Browse Bonjour/Avahi services on the LAN |
| 🕵️ **Reputation Check** | Query AbuseIPDB & VirusTotal for any IP or domain |
| 🛡️ **Headers Analyzer** | Grade HTTP security headers for any website |
| 🛠️ **Toolbox** | DNS lookup, Whois, SSL checker, Traceroute, Ping, Subnet calculator |

---

## 🖥️ Screenshots

> _Coming soon — app is in active development_

---

## 🏗️ Tech Stack

- **Framework:** Flutter 3.x (Dart)
- **Architecture:** Clean Architecture + MVVM
- **State Management:** Riverpod
- **Navigation:** go_router
- **Database:** Drift (SQLite)
- **Native bridge:** Method Channels + FFI (tcpdump, VpnService)

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.x
- Android SDK (API 34)
- JDK 17
- A rooted Android device for full features (non-root mode also supported)

### Run
```bash
git clone https://github.com/yourusername/ghostscan.git
cd ghostscan
flutter pub get
flutter run
```

---

## ⚠️ Legal Disclaimer

GhostScan is intended for **personal use on networks you own or have explicit permission to test**.
Unauthorized network scanning may be illegal in your jurisdiction.
The vulnerability scanner is **informational only** — no exploitation capabilities are included.

---

## 📍 Roadmap

- [x] Project architecture & cyberpunk theme
- [ ] LAN scanner & device discovery
- [ ] Port scanner & OS detection
- [ ] Packet analyzer (VpnService + tcpdump)
- [ ] Threat detection & vulnerability scanner
- [ ] Extended security tools (BLE, HTTP inspector, Evil Twin)
- [ ] Full toolbox & report export

---

## 🤝 Contributing

This is a personal learning project. PRs and suggestions are welcome — open an issue to discuss before submitting.

---

_Built with 🖤 and too much caffeine._
