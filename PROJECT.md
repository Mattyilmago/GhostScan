# GhostScan — Android Cybersecurity Network Analyzer

> **This document is the authoritative reference for GitHub Copilot and all AI coding assistants working on this project.**
> Read this file before writing any code, suggesting any architecture, or recommending any package.

---

## 1. Project Overview

**GhostScan** is a Flutter-based Android application targeting hobbyists and personal use, inspired by Fing but with deep cybersecurity capabilities. The app allows users to scan their local network, analyze traffic, detect threats, and use a suite of network diagnostic tools — all wrapped in a dark cyberpunk UI.

- **Platform:** Android only (API 26+, targeting API 34)
- **Framework:** Flutter (Dart)
- **UI Language:** English only
- **UI Theme:** Dark cyberpunk / hacker aesthetic (neon accents on dark backgrounds)
- **Root support:** Dual-mode — enhanced features when root is available, graceful degradation without root

---

## 2. Core Features

### 2.1 LAN Scanner (Fing-like)
- Discover all devices on the current WiFi network via ARP scan
- Display: IP address, MAC address, hostname, vendor (via MAC OUI lookup)
- Device type icon recognition (router, phone, PC, IoT, etc.)
- Real-time status: online / offline / new device
- Tap a device to see detailed info and launch per-device tools

### 2.2 Port Scanner
- TCP SYN scan (root) and TCP connect scan (no root)
- Scan common ports (top 100, top 1000) or custom range
- Detect open, closed, and filtered ports
- Banner grabbing for service identification
- Export results to JSON / CSV

### 2.3 OS & Service Detection
- Passive OS fingerprinting via TTL, TCP window size, and open services
- Service version detection on open ports (e.g., Apache 2.4, OpenSSH 8.x)
- Display results per device in a structured card

### 2.4 Traceroute & Advanced Ping
- ICMP / UDP traceroute with hop latency visualization
- Continuous ping with graph (min/max/avg/jitter)
- MTR-style combined ping + traceroute view

### 2.5 Packet Analyzer / Sniffer
- **Without root:** VPN-based local traffic capture using Android `VpnService` API + pcap4j or similar
- **With root:** Full interface capture via `tcpdump` binary bundled in app, parsed in real-time
- Live packet list with protocol filter (TCP, UDP, DNS, HTTP, HTTPS, ARP, ICMP)
- Packet detail view: headers, payload (hex + ASCII)
- Capture to `.pcap` file, shareable for analysis in Wireshark
- Protocol statistics dashboard

### 2.6 Vulnerability Scanner
- Check devices for known open ports associated with CVEs
- Local CVE database (bundled, updated via app update or OTA JSON)
- Risk scoring per device (Low / Medium / High / Critical)
- Actionable recommendations per finding
- **Note:** This is informational only — no exploitation

### 2.7 WiFi Analyzer
- Scan nearby SSIDs with signal strength (RSSI), channel, frequency band (2.4/5 GHz)
- Channel congestion heatmap
- Security protocol detection: Open, WEP, WPA, WPA2, WPA3
- Signal strength over time graph per SSID
- Best channel recommendation

### 2.8 MITM / ARP Spoofing Detection
- Continuous ARP table monitoring
- Alert when a MAC address changes for a known IP (ARP poisoning indicator)
- Gateway MAC validation
- Rogue DHCP server detection
- Push notifications for detected anomalies

---

## 3. Additional Features

### 3.1 Network Dashboard
- Visual network map: graph of discovered devices with connections to the gateway
- Device count, open ports summary, threat count, WiFi signal badge
- Quick-action buttons: Re-scan, Export Report, Notifications

### 3.2 Scan History & Reports
- All scan results persisted locally (SQLite via `drift` package)
- Timeline view of past scans per device
- Export full report as PDF or JSON
- Compare two scan results to detect changes

### 3.3 New Device Notifications
- Background service (or WorkManager job) monitoring for new MAC addresses
- Push notification: "New device joined your network: [vendor] [IP]"
- Option to mark devices as "trusted" to suppress alerts

### 3.4 Utility Toolbox
- **DNS Lookup:** A, AAAA, MX, TXT, PTR, CNAME records
- **Whois:** Domain registration info via whois API
- **SSL/TLS Checker:** Certificate validity, expiry, cipher suite for any host
- **IP Geolocation:** Map view of external IPs
- **Subnet Calculator:** CIDR helper

### 3.5 HTTP/HTTPS Request Inspector
- Intercept and display HTTP/HTTPS requests in plaintext (Burp Suite lite style)
- Works via VpnService local proxy (no root needed)
- Show method, URL, headers, request body, response code and body
- Filter by domain, method, or status code
- Export individual requests as cURL commands

### 3.6 Fake AP / Evil Twin Detector
- Scan for multiple SSIDs with the same name but different BSSID or security type
- Alert when a known trusted network appears with a different MAC address
- Signal strength comparison to identify rogue AP proximity
- Push notification on evil twin detection

### 3.7 Bluetooth & BLE Scanner
- Discover nearby Bluetooth Classic and BLE devices
- Display: device name, MAC address, RSSI, device type (speaker, wearable, phone, IoT, unknown)
- BLE advertisement data inspection (service UUIDs, manufacturer data)
- Track devices over time — first seen / last seen timestamps
- Export discovered device list

### 3.8 Password Auditor (Default Credentials)
- After port scan, check open services (FTP, Telnet, SSH, HTTP admin panels, etc.) against a bundled list of known default credentials
- Supports: routers, IP cameras, NAS, printers, and common embedded devices
- **No brute force** — only tests exact known default combos (e.g., admin/admin, admin/1234)
- Reports vulnerable services with the matched credential and a remediation tip
- Bundled credential database updated via OTA JSON

### 3.9 Wake-on-LAN (WoL)
- Send Magic Packet to any device on the LAN by MAC address
- Save WoL targets with custom name and schedule
- Broadcast or unicast mode
- Confirm device wakeup by pinging after sending packet

### 3.10 mDNS / Bonjour Browser
- Discover services advertised via mDNS on the local network
- Display: service type, hostname, IP, port, TXT records
- Recognizes common service types: `_http._tcp`, `_ftp._tcp`, `_airplay._tcp`, `_googlecast._tcp`, `_smb._tcp`, `_ssh._tcp`, etc.
- Tap a service to launch the appropriate tool (e.g., open port scanner on that IP)

### 3.11 IP / Domain Reputation Check
- Query an IP or domain against public threat intelligence sources (AbuseIPDB, VirusTotal API, Shodan mini lookup)
- Show: abuse confidence score, country, ISP, reported categories, last seen
- API keys configurable in settings (user provides their own free-tier keys)
- Integrated into device detail screen for one-tap reputation check on any discovered IP

### 3.12 HTTP Security Headers Analyzer
- Input any URL and fetch its HTTP response headers
- Evaluate presence and correctness of security headers: `Strict-Transport-Security`, `Content-Security-Policy`, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy`
- Grade: A / B / C / F per header and overall score
- Actionable advice for each missing or misconfigured header

---

## 4. Architecture

### Pattern: Clean Architecture + MVVM

```
lib/
├── core/
│   ├── router/
│   │   └── app_router.dart              # go_router config — all named routes
│   └── theme/
│       ├── cyberpunk_theme.dart         # ThemeData, CyberpunkColors, text styles
│       └── device_type_theme.dart       # Icons/colors per DeviceType
│
├── data/
│   ├── local/
│   │   ├── database/
│   │   │   ├── app_database.dart        # Drift schema: Devices, Ports, Packets, Alerts
│   │   │   ├── app_database.g.dart      # Drift generated code (do not edit)
│   │   │   └── database_provider.dart   # appDatabaseProvider (Riverpod)
│   │   └── oui_repository.dart          # IEEE OUI CSV → Map<prefix, vendor>
│   └── repositories/
│       ├── device_repository_impl.dart  # IDeviceRepository → Drift implementation
│       └── port_repository_impl.dart    # IPortRepository  → Drift implementation
│
├── domain/
│   ├── entities/
│   │   ├── alert.dart / alert.freezed.dart
│   │   ├── alert_type.dart
│   │   ├── device.dart / device.freezed.dart
│   │   ├── device_type.dart             # Enum: Router, Phone, Computer, Printer, IoT…
│   │   ├── network_packet.dart / network_packet.freezed.dart
│   │   ├── port_result.dart / port_result.freezed.dart
│   │   ├── port_state.dart              # Enum: open, closed, filtered
│   │   ├── scan_result.dart / scan_result.freezed.dart
│   │   └── (more as phases progress)
│   ├── repositories/
│   │   ├── i_alert_repository.dart
│   │   ├── i_device_repository.dart
│   │   ├── i_packet_repository.dart
│   │   └── i_port_repository.dart
│   └── usecases/
│       ├── ports/
│       │   └── port_scan_usecase.dart   # TCP connect scan + banner grab + semaphore
│       ├── scan/
│       │   ├── scan_lan_usecase.dart    # ARP probe → Stream<Device>
│       │   ├── classify_device_usecase.dart  # ports+vendor → DeviceType
│       │   └── os_fingerprint_usecase.dart   # TTL+ports+banner → OsGuess
│       ├── tools/
│       │   ├── ping_usecase.dart        # dart_ping wrapper → Stream<PingStats>
│       │   └── traceroute_usecase.dart  # Process.start tracepath → Stream<TracerouteHop>
│       └── wifi/
│           └── wifi_scan_usecase.dart   # WiFiScan → List<WifiNetwork>
│
├── presentation/
│   ├── providers/
│   │   ├── scan_providers.dart          # scanNotifierProvider, deviceRepositoryProvider
│   │   └── dashboard_providers.dart     # dashboardStatsProvider
│   ├── screens/
│   │   ├── main_scaffold.dart           # BottomNavigationBar shell (5 tabs)
│   │   ├── splash/
│   │   │   └── animated_splash_screen.dart
│   │   ├── onboarding/
│   │   │   └── permission_screen.dart   # First-run permission request flow
│   │   ├── dashboard/
│   │   │   └── dashboard_screen.dart    # Network summary + quick actions
│   │   ├── scanner/
│   │   │   ├── scanner_screen.dart      # LAN scan list + radar animation
│   │   │   └── device_detail_screen.dart  # Per-device info + action buttons
│   │   ├── port_scanner/
│   │   │   └── port_scanner_screen.dart # Preset selector + live results + OS guess
│   │   ├── analyze/
│   │   │   ├── analyze_screen.dart      # Analyze tab — tool cards grid
│   │   │   └── wifi_analyzer_screen.dart  # AP list + channel congestion chart
│   │   ├── threats/
│   │   │   └── threats_screen.dart      # (Phase 5) placeholder
│   │   └── tools/
│   │       ├── tools_screen.dart        # Tools tab — tool tiles grid
│   │       ├── ping_screen.dart         # RTT line chart + stats cards
│   │       └── traceroute_screen.dart   # Hop list + RTT bars
│   └── viewmodels/
│       └── scan_viewmodel.dart
│
├── services/
│   ├── arp/
│   │   └── native_arp_service.dart      # /proc/net/arp reader
│   ├── permissions/
│   │   └── permission_service.dart
│   ├── root/
│   │   └── root_service.dart            # Root detection → isRootedProvider
│   └── vpn/
│       └── vpn_bridge.dart              # VpnService MethodChannel bridge
│
└── main.dart
```
```

```
android/
├── app/
│   ├── build.gradle.kts
│   ├── CMakeLists.txt                   # NDK build: compiles arp_helper.cpp
│   └── src/main/
│       ├── AndroidManifest.xml          # Permissions, VpnService declaration
│       ├── cpp/
│       │   └── arp_helper.cpp           # Native C++ ARP probe helper (NDK)
│       ├── kotlin/com/ghostscan/ghostscan/
│       │   ├── MainActivity.kt          # Flutter entry point + MethodChannels setup
│       │   └── vpn/
│       │       └── GhostVpnService.kt   # VpnService: TUN interface + packet capture
│       └── res/                         # Icons, splash, styles (flutter_native_splash)
├── build.gradle.kts
└── settings.gradle.kts

assets/
├── data/
│   └── oui.csv                          # IEEE OUI database for MAC vendor lookup
├── fonts/                               # JetBrains Mono, Inter (from Google Fonts)
└── icon/
    ├── GhostScan_Icon.png               # App icon raster (used by flutter_launcher_icons)
    ├── GhostScan_icon.svg               # Source SVG icon (master)
    └── ghost_icon.svg                   # Alternative ghost SVG variant

.vscode/
├── launch.json                          # Flutter debug configs (device + emulator)
├── tasks.json                           # Flutter build/clean/pub-get tasks
├── settings.json                        # VSCode workspace settings
├── connect_phone_wifi.ps1               # Script: ADB connect over WiFi (adb tcpip + connect)
├── launch_emulator.ps1                  # Script: start Pixel7_API34 emulator
└── .phone_ip                            # Cached phone IP for WiFi ADB (gitignored)
```

### State Management: **Riverpod** (flutter_riverpod)
- `StateNotifierProvider` for scan state machines
- `StreamProvider` for live packet/ARP feeds
- `FutureProvider` for one-shot async operations (DNS, Whois, SSL)

### Dependency Injection: **get_it + injectable**

### Navigation: **go_router**

---

## 5. Flutter Packages

### Networking & Scanning
| Package | Purpose |
|---|---|
| `dart_ping` | ICMP ping |
| `network_info_plus` | Local IP, SSID, BSSID, gateway |
| `wifi_scan` | WiFi network scan (Android) |
| `flutter_pcap` or custom FFI | Packet capture bridge |
| `dio` | HTTP client for remote APIs |
| `flutter_blue_plus` | Bluetooth Classic + BLE scanning |
| `multicast_dns` | mDNS / Bonjour service discovery |

### Native Bridge
| Package | Purpose |
|---|---|
| `flutter_ffi` / method channels | Call tcpdump, nmap-style native binaries |
| `process_run` | Execute shell commands (root context) |
| `root_checker` | Detect root availability |

### Storage & Database
| Package | Purpose |
|---|---|
| `drift` | SQLite ORM (type-safe, reactive) |
| `shared_preferences` | App settings |
| `path_provider` | File paths for pcap exports |

### UI & Visualization
| Package | Purpose |
|---|---|
| `flutter_riverpod` | State management |
| `go_router` | Navigation |
| `fl_chart` | Signal graphs, ping charts, protocol stats |
| `graphview` | Network map / device graph |
| `flutter_animate` | Scan animations, pulse effects |
| `permission_handler` | Runtime permissions |
| `local_notifications` | New device alerts |

### Utilities
| Package | Purpose |
|---|---|
| `intl` | Formatting |
| `freezed` | Immutable entities & union types |
| `json_serializable` | JSON models |
| `logger` | Structured in-app logging |
| `share_plus` | Share pcap / report files |

---

## 6. UI / Design System

### Theme
- **Background:** `#0A0E1A` (deep navy black)
- **Surface:** `#111827`
- **Primary accent:** `#00FFB2` (neon cyan-green)
- **Secondary accent:** `#7B2FFF` (electric purple)
- **Warning:** `#FF6B35` (neon orange)
- **Danger:** `#FF3864` (neon red)
- **Text primary:** `#E8EAF6`
- **Text secondary:** `#6B7280`
- **Font:** `JetBrains Mono` for data values, `Inter` for UI labels

### Key UI Patterns
- Scan animations: radial pulse emanating from center on active scan
- Device cards: dark glass-morphism style with colored threat badge
- Packet list: monospace hex-dump style rows, color-coded by protocol
- Charts: neon line charts on dark grid with glow effect
- Bottom navigation bar: 5 tabs with neon indicator

### Screens (Bottom Nav)
1. **Dashboard** — Network map + summary cards + threat count
2. **Scan** — LAN scan, port scan, OS detection, BLE scanner, mDNS browser
3. **Analyze** — Packet analyzer, HTTP inspector, WiFi analyzer, Evil Twin detector
4. **Threats** — Vuln scanner, ARP monitor, Password auditor, Reputation check
5. **Tools** — DNS, Whois, SSL, HTTP Headers, Ping, Traceroute, WoL, Subnet Calc

---

## 7. Permissions (AndroidManifest.xml)

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE"/>
<uses-permission android:name="android.permission.CHANGE_WIFI_STATE"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>   <!-- required for WiFi scan + BLE -->
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.BLUETOOTH_SCAN"/>         <!-- API 31+ BLE scan -->
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>      <!-- API 31+ BLE connect -->
<uses-permission android:name="android.permission.BLUETOOTH"/>              <!-- API < 31 legacy -->
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN"/>        <!-- API < 31 legacy -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/> <!-- background monitor -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```

For root features, the app uses `su` shell commands at runtime — no special manifest entry needed.

---

## 8. Root vs Non-Root Feature Matrix

| Feature | No Root | Root |
|---|---|---|
| LAN device scan | ✅ (ARP via network APIs) | ✅ (faster, raw ARP) |
| Port scan | ✅ (TCP connect) | ✅ (SYN scan) |
| OS detection | ⚠️ partial | ✅ full |
| Packet capture | ✅ (VpnService, own traffic only) | ✅ (tcpdump, all interface traffic) |
| HTTP inspector | ✅ (VpnService proxy) | ✅ |
| ARP monitor | ✅ | ✅ |
| WiFi scan | ✅ | ✅ |
| Evil Twin detection | ✅ | ✅ |
| Bluetooth/BLE scan | ✅ | ✅ |
| Vuln scanner | ✅ | ✅ |
| Password auditor | ✅ | ✅ |
| Wake-on-LAN | ✅ | ✅ |
| mDNS browser | ✅ | ✅ |
| IP reputation check | ✅ | ✅ |
| HTTP headers analyzer | ✅ | ✅ |
| Traceroute | ⚠️ UDP only | ✅ ICMP + UDP |

The app detects root at startup and shows a banner indicating current mode. Features unavailable without root show a lock icon with explanation.

---

## 9. Development Roadmap

> **How to use this roadmap with Copilot:**
> Tell Copilot: *"Implement Phase X of the GhostScan project as described in PROJECT.md"*.
> Each phase is self-contained and produces working, testable code. Read the **"What you will learn"** note in each phase to understand what concepts are being introduced — this helps you study the code Copilot generates and understand *why* it was written that way.

---

### Phase 0 — Development Environment Setup

**Goal:** Install and configure all tools needed to build, run, and debug a Flutter Android app from VSCode.

**What you will learn:** How the Flutter toolchain works, what the Android SDK is, how an emulator simulates a physical device, and how VSCode communicates with the Flutter engine.

#### 0.1 Install Java Development Kit (JDK 17)
- Download JDK 17 LTS from https://adoptium.net (choose your OS)
- Install it and note the installation path
- **Why:** The Android build system (Gradle) is written in Java. Flutter compiles your Dart code into native Android bytecode using Gradle, which requires a JDK to run.

#### 0.2 Install Android Studio (SDK only — not for coding)
- Download from https://developer.android.com/studio
- During setup, install: Android SDK, Android SDK Platform (API 34), Android Emulator, Android SDK Build-Tools
- Accept all SDK licenses by running: `flutter doctor --android-licenses`
- **Why:** Even though you code in VSCode, Flutter uses the Android SDK under the hood to compile and package the app into an `.apk` file. Android Studio is the easiest way to install the SDK and manage emulators.

#### 0.3 Create an Android Virtual Device (AVD) — Emulator
- Open Android Studio → Virtual Device Manager → Create Device
- Choose: Pixel 7, API 34, x86_64 image
- **Why:** An emulator lets you run and test the app on your PC without a physical Android phone. It simulates the hardware and OS of a real device.

#### 0.4 Install Flutter SDK
- Download from https://flutter.dev/docs/get-started/install
- Extract to `C:\flutter` (Windows) or `~/flutter` (macOS/Linux)
- Add `flutter/bin` to your system `PATH` environment variable
- **Why:** Flutter is the framework. The SDK contains the Dart compiler, the Flutter engine, and all the CLI tools (`flutter run`, `flutter build`, `flutter pub get`, etc.)

#### 0.5 Configure VSCode
Install these extensions from the VSCode Marketplace:
- `Flutter` by Dart Code — main extension, enables Dart support, debugging, hot reload
- `Dart` by Dart Code — language server, autocomplete, error highlighting
- `Pubspec Assist` — quickly add packages to pubspec.yaml
- `Error Lens` — shows errors inline next to the code line
- `GitHub Copilot` — AI assistant

#### 0.6 Verify the installation
Run in the VSCode terminal:
```bash
flutter doctor
```
All items must show ✅ green. Fix any issues it reports before proceeding.

#### 0.7 Create the GhostScan project
```bash
flutter create --org com.ghostscan --platforms android ghostscan
cd ghostscan
code .
```
- **Why `--org`:** Sets the Android app bundle ID to `com.ghostscan.ghostscan`. This is the unique identifier of your app on the Play Store and on the device.
- **Why `--platforms android`:** Tells Flutter to only scaffold Android support, keeping the project clean.

#### 0.8 Run the default app on the emulator
- Start the emulator from Android Studio (or via `flutter emulators --launch <id>`)
- In VSCode, press `F5` or run: `flutter run`
- You should see the default Flutter counter app running in the emulator
- Try pressing `r` in the terminal for **hot reload** (updates UI instantly without restarting the app)
- **Why hot reload matters:** It is one of Flutter's biggest advantages — you can change the UI and see results in under a second, without losing app state.

---

### Phase 1 — Project Architecture & Theme (Sprint 1–2)

**Goal:** Transform the blank Flutter project into the GhostScan skeleton: correct folder structure, navigation, cyberpunk theme, and database schema — with no real features yet, but a fully navigable shell app.

**What you will learn:** How Flutter apps are structured using Clean Architecture, what state management with Riverpod means, how navigation works with go_router, and how to define a visual theme in Flutter.

#### 1.1 Add all dependencies to `pubspec.yaml`
Add every package listed in Section 5 of this document.
Then run: `flutter pub get`
- **Why:** `pubspec.yaml` is Flutter's package manifest (like `package.json` in Node.js). `flutter pub get` downloads all packages into the local `.dart_tool` cache. Packages are hosted on https://pub.dev.

#### 1.2 Scaffold the Clean Architecture folder structure
Create the full folder tree described in Section 4 of this document under `lib/`.
- **Why Clean Architecture:** It separates your app into three independent layers. The `domain` layer contains pure business logic and has zero Flutter dependencies — it can be tested without a phone. The `data` layer handles where data comes from (disk, network). The `presentation` layer handles what the user sees. This separation makes it easy to change one layer without breaking the others.

#### 1.3 Implement the CyberpunkTheme
Create `lib/core/theme/cyberpunk_theme.dart` with all colors, text styles, and component themes defined in Section 6.
- Use `ThemeData` with `ColorScheme.dark()` as the base
- Register `JetBrains Mono` and `Inter` fonts in `pubspec.yaml` under `fonts:` (download from Google Fonts)
- Apply the theme in `main.dart` via `MaterialApp(theme: CyberpunkTheme.data)`
- **Why:** Defining the theme once in a central place means every widget automatically inherits the colors and fonts. You never hardcode `Color(0xFF00FFB2)` inside a widget — you always reference `Theme.of(context).colorScheme.primary`.

#### 1.4 Set up go_router navigation
Create `lib/core/router/app_router.dart` with routes for all 5 bottom nav tabs and their sub-screens.
- **Why go_router:** Flutter's default `Navigator` is imperative (push/pop). go_router is declarative — you define routes as a map, and navigate by path string (e.g., `/scan/port-scanner`). This makes deep linking and nested navigation much cleaner.

#### 1.5 Build the main scaffold with bottom navigation
Create `lib/presentation/screens/main_scaffold.dart` with a `NavigationBar` (Material 3) containing 5 tabs: Dashboard, Scan, Analyze, Threats, Tools.
- Each tab shows a placeholder screen for now (just a centered text label)
- **Why placeholder screens first:** Getting navigation working before adding real content means you can test routing independently. It also lets you run the app and tap around all 5 tabs immediately.

#### 1.6 Configure Riverpod
Wrap `MaterialApp` in `ProviderScope` in `main.dart`.
- **Why Riverpod:** Flutter widgets rebuild when their data changes. Riverpod is the state management system that connects data (e.g., a list of scanned devices) to the UI. When a scan completes and the device list updates, only the widgets watching that provider rebuild — not the whole screen.

#### 1.7 Set up Drift database
Create `lib/data/local/database/app_database.dart` with these tables:
- `Devices` — id, ip, mac, hostname, vendor, deviceType, firstSeen, lastSeen, isTrusted
- `ScanResults` — id, deviceId, timestamp, scanType
- `Ports` — id, deviceId, port, protocol, state, service, banner
- `Packets` — id, timestamp, protocol, srcIp, dstIp, srcPort, dstPort, payloadHex, length
- `Alerts` — id, type, message, deviceId, timestamp, isRead
Run `dart run build_runner build` to generate the Drift code.
- **Why Drift:** It generates type-safe Dart code from your table definitions. Instead of writing raw SQL strings (error-prone), you call methods like `db.devices.insertOne(device)`. It also supports reactive queries — a `Stream<List<Device>>` that auto-updates the UI when the database changes.

#### 1.8 Implement the Root Detection Service
Create `lib/services/root/root_service.dart` that checks for root via `root_checker` package and exposes a global `isRooted` boolean via a Riverpod provider.
- Show a persistent banner on the Dashboard: "Root mode active — full features enabled" or "Standard mode — some features limited"
- **Why check root at startup:** Many features (SYN scan, tcpdump) silently fail without root. Detecting it early lets the UI proactively show/hide features and explain limitations to the user.

#### 1.9 Implement the Permission Handling Flow
Create `lib/services/permissions/permission_service.dart` using `permission_handler`.
- On first launch, request: Location (for WiFi scan), Bluetooth, Notifications
- Show a custom explanation screen before each permission dialog explaining *why* GhostScan needs it
- **Why a custom explanation screen:** Android can permanently deny a permission if the user says "Don't ask again". Showing a clear reason before the system dialog increases the chance the user grants it.

---

### Phase 2 — LAN Scanner & Device Discovery (Sprint 3–4)

**Goal:** Implement the core Fing-like feature — discover all devices on the local network, identify them, and display them in a live-updating list.

**What you will learn:** How ARP works at the network level, how to use raw sockets in Dart, how to do concurrent async operations with `Future.wait`, and how to build a reactive list UI with Riverpod StreamProvider.

#### 2.1 Implement the LAN Scanner Use Case
Create `lib/domain/usecases/scan/scan_lan_usecase.dart`.
- Get local IP and subnet mask from `network_info_plus`
- Calculate all host IPs in the subnet (e.g., 192.168.1.1 → 192.168.1.254)
- For each IP, attempt a TCP socket connection on port 80 or 443 with a 300ms timeout
- If connection succeeds or is refused (both mean the host is up), mark it as discovered
- Emit discovered devices as a `Stream<Device>` so the UI updates in real-time as devices are found
- **Why stream instead of Future:** A Future would make the UI wait until ALL hosts are scanned before showing anything (up to 30 seconds). A Stream emits each discovered device immediately — the list populates live, which feels much faster and more engaging.

#### 2.2 ARP Table Reader (root mode)
Create `lib/services/root/arp_reader.dart`.
- Run `cat /proc/net/arp` to read the kernel ARP table
- Parse the output: IP address ↔ MAC address mapping
- **Why /proc/net/arp:** On Linux (which Android is based on), the kernel exposes network state as readable files in `/proc`. Reading this file gives you the ARP cache — a list of IP-to-MAC mappings the device has learned from network traffic — much faster than probing every IP.

#### 2.3 MAC Vendor OUI Lookup
- Bundle the IEEE OUI database as a local file in `assets/oui.csv` (downloadable from https://maclookup.app/downloads)
- Create `lib/data/local/oui_repository.dart` that loads the CSV into a `Map<String, String>` at startup
- Given the first 3 bytes of a MAC address, return the vendor name (e.g., `B8:27:EB` → "Raspberry Pi Foundation")
- **Why bundle offline:** OUI lookups happen for every device on every scan. An online API would be slow, require internet, and hit rate limits. A local lookup is instant and works on any network.

#### 2.4 Device Type Classification
Create `lib/domain/usecases/scan/classify_device_usecase.dart`.
- Input: open ports + vendor name + hostname
- Output: `DeviceType` enum (Router, Phone, Computer, Printer, IoT, SmartTV, Unknown)
- Rules examples: vendor "Apple" + port 62078 open → iPhone; port 9100 open → Printer; vendor "Ubiquiti" → Router
- **Why classify:** Icons and labels make the device list scannable at a glance. A user can immediately spot "that unknown device" that shouldn't be on their network.

#### 2.5 Build the Scanner Screen UI
Create `lib/presentation/screens/scanner/scanner_screen.dart`.
- `StreamProvider` watches the scan use case stream
- Show a pulsing radar animation while scanning (use `flutter_animate`)
- Display discovered devices as cards: device type icon, IP, hostname, vendor, status badge
- Pull-to-refresh triggers a new scan
- Tap a card → navigate to Device Detail screen

#### 2.6 Device Detail Screen
Create `lib/presentation/screens/scanner/device_detail_screen.dart`.
- Show all known info about the device
- Quick-action buttons: "Port Scan", "Reputation Check", "WoL", "Ping"
- Open ports list (populated after port scan)
- First seen / last seen timestamps from the database

#### 2.7 Persist Scan Results
In the scan use case, after each device is confirmed online:
- Upsert the device in the `Devices` table (update if MAC exists, insert if new)
- Insert a `ScanResult` record with the current timestamp
- **Why upsert:** The same device will appear in many scans over time. You want one record per device (with updated timestamps) rather than duplicates.

---

### Phase 3 — Port Scanner, Ping & Traceroute (Sprint 5–6) ✅ COMPLETE

**Goal:** Add per-device and per-IP diagnostic tools: port scanning, continuous ping with charts, traceroute with hop visualization, and basic OS fingerprinting.

**What you will learn:** How TCP handshakes work (SYN vs connect scan), how ICMP is used for ping and traceroute, how TTL-based hop discovery works, and how to render real-time charts in Flutter.

#### 3.1 Port Scanner — TCP Connect (no root)
Create `lib/domain/usecases/ports/port_scan_usecase.dart`.
- Accept: target IP, port range (e.g., 1–1024), concurrency limit (e.g., 50 parallel sockets)
- For each port: open a TCP socket with 500ms timeout
  - Connection established → `open`
  - Connection refused (immediate RST) → `closed`
  - Timeout → `filtered`
- Emit results as a `Stream<PortResult>`
- **Why concurrency limit:** Opening 1000 sockets simultaneously can crash the app or the target device. A semaphore-based concurrency limit (e.g., max 50 at a time) keeps scanning fast but controlled.

#### 3.2 Banner Grabbing  
After a port is confirmed open, send a small probe (e.g., `HEAD / HTTP/1.0\r\n\r\n`) and read the first 256 bytes of the response. This often reveals the service name and version (e.g., `SSH-2.0-OpenSSH_8.9`).
- **Why banners matter:** Knowing a port is open is less useful than knowing *what* is running on it. A banner can reveal an outdated, vulnerable software version immediately.

#### 3.3 OS Fingerprinting (passive)
Create `lib/domain/usecases/scan/os_fingerprint_usecase.dart`.
- Analyze: initial TTL value from ping response, open port combination, banner strings
- TTL ≈ 64 → Linux/Android/iOS; TTL ≈ 128 → Windows; TTL ≈ 255 → network device
- Cross-reference with open ports: port 445 → Windows, port 548 → macOS, port 22 only → Linux server
- **Why passive:** Active OS fingerprinting (like nmap's -O flag) sends specially crafted packets that require root. Passive fingerprinting uses data you already have from the ping and port scan — no extra packets needed.

#### 3.4 Port Scanner UI
Create `lib/presentation/screens/port_scanner/port_scanner_screen.dart`.
- Input: IP address, scan preset (Top 100 / Top 1000 / Custom range)
- Progress bar showing X/total ports scanned
- Live results list: port number, state badge (open=green/closed=grey/filtered=orange), service name, banner
- Summary card at top: X open, Y closed, Z filtered

#### 3.5 Ping with Real-Time Graph
Create `lib/domain/usecases/tools/ping_usecase.dart` using `dart_ping`.
- Continuous ping (configurable interval, default 1s)
- Track: current RTT, min, max, average, jitter, packet loss %
- Expose as `Stream<PingResult>`
- UI: `fl_chart` LineChart showing RTT over time with neon line and dark grid. Horizontal lines for avg and max.
- **Why fl_chart:** It supports streaming data — you append new points to the chart data list and the chart animates smoothly, like a live oscilloscope.

#### 3.6 Traceroute
Create `lib/domain/usecases/tools/traceroute_usecase.dart`.
- Without root: send UDP packets with increasing TTL (1, 2, 3...) to a high port (e.g., 33434). Each router that drops the packet sends back an ICMP "Time Exceeded" — that's one hop.
- With root: use ICMP Echo (standard ping-style traceroute), more reliable
- Emit each hop as it's discovered: `Stream<TracerouteHop>` with hop number, IP, hostname (via reverse DNS), RTT
- UI: vertical list of hops with latency bar and flag/geo icon for each IP
- **Why TTL trick:** TTL (Time To Live) is a counter in every IP packet that decrements at each router. When it hits 0, the router discards the packet and sends back an ICMP error to the sender — revealing its IP address. By sending packets with TTL=1, 2, 3... you discover each hop one by one.

#### 3.7 WiFi Analyzer
Create `lib/domain/usecases/wifi/wifi_scan_usecase.dart` using `wifi_scan`.
- Scan nearby access points every 5 seconds
- For each AP: SSID, BSSID, RSSI (signal strength in dBm), channel, frequency, security type
- UI: list of APs sorted by signal strength + signal history chart per AP + channel congestion bar chart
- Recommend the least congested channel (2.4 GHz: 1, 6, 11; 5 GHz: any non-overlapping)
- **Why channels matter:** 2.4 GHz WiFi has 13 channels but only 3 are non-overlapping (1, 6, 11). If all your neighbors use channel 6, switching to channel 1 or 11 reduces interference and improves speed.

---

### Phase 4 — Packet Analyzer (Sprint 7–8)

**Goal:** Capture live network packets, display them in a real-time protocol-colored list, allow filtering and inspection, and export to `.pcap`.

**What you will learn:** How the Android VpnService API works, what a pcap file format is, how network packets are structured (Ethernet → IP → TCP/UDP → payload), and how to bridge native binaries (tcpdump) into Flutter via method channels.

#### 4.1 VpnService-based Sniffer (no root)
Create `android/app/src/main/kotlin/.../GhostVpnService.kt`.
- Extend `VpnService`, establish a local TUN interface
- All device traffic is routed through this virtual interface
- Read raw IP packets from the TUN file descriptor
- Forward them via a real socket, then send responses back through TUN
- Expose captured packets to Flutter via a `MethodChannel` stream
- **Why VpnService:** Android's security model prevents apps from reading network traffic without root. The VpnService API is the only officially supported way to inspect traffic without root — Android routes all traffic through your "VPN" (which stays local, never leaves the device).
- **Important:** Display a privacy notice before activating. The system will show a VPN permission dialog — the user must approve it.

#### 4.2 tcpdump Integration (root)
- Bundle a pre-compiled `tcpdump` ARM binary in `assets/binaries/tcpdump`
- On first run with root, copy it to `/data/local/tmp/tcpdump` and `chmod +x`
- Execute via root shell: `su -c "/data/local/tmp/tcpdump -i any -w - -U"` and read stdout as a binary stream
- Parse the raw pcap stream in Dart
- **Why bundle tcpdump:** `tcpdump` is not installed on Android by default. Bundling a static ARM build inside the APK and extracting it at runtime is standard practice for network tools on rooted Android.

#### 4.3 Packet Parser
Create `lib/data/parsers/packet_parser.dart`.
- Parse raw bytes into structured `Packet` objects
- Support: Ethernet, IP (v4/v6), TCP, UDP, ICMP, DNS, ARP, HTTP (port 80)
- Extract: source IP, destination IP, source port, dest port, protocol, payload, length, timestamp
- **Why parse manually:** There is no mature Dart pcap parsing library. Writing the parser teaches you exactly how network protocols are layered — each protocol adds its own header on top of the previous one (this is called "encapsulation").

#### 4.4 Packet Analyzer UI
Create `lib/presentation/screens/packet_analyzer/packet_analyzer_screen.dart`.
- Top bar: Start/Stop capture button, filter dropdown (All / TCP / UDP / DNS / HTTP / ARP / ICMP)
- Live scrolling packet list: each row shows timestamp, protocol badge (color-coded), src→dst, length
- Protocol colors: DNS=purple, HTTP=green, TCP=blue, UDP=cyan, ARP=yellow, ICMP=grey
- Tap a packet → detail view showing all parsed fields + hex dump + ASCII representation side by side
- Protocol statistics panel: pie chart of traffic by protocol

#### 4.5 Pcap Export
Create `lib/domain/usecases/packets/export_pcap_usecase.dart`.
- Write captured packets to a `.pcap` file using the standard libpcap global header + per-packet header format
- Save to app external storage, share via `share_plus`
- **Why standard pcap format:** Files saved in this format can be opened directly in Wireshark on a PC for deeper analysis. This bridges mobile capture with desktop analysis tools.

#### 4.6 No-Root Only Execution Checklist (Project Default)

Use this checklist if you want GhostScan to be fully usable on a non-rooted Android device.

- [ ] Keep `VpnService` as the primary and default capture path.
- [ ] Do not block any core Packet Analyzer flow behind root checks.
- [ ] Add a clear in-app message: "No-root mode active" when capture starts.
- [ ] Ensure Start/Stop capture works reliably without any `su` command.
- [ ] Build a dedicated parser in `lib/data/parsers/packet_parser.dart` for packet-level data.
- [ ] Parse and expose at least: IPs, ports, protocol, packet length, timestamp, payload bytes.
- [ ] Add `lib/presentation/screens/packet_analyzer/packet_analyzer_screen.dart` as the canonical Phase 4 UI.
- [ ] Add protocol filters: All, TCP, UDP, DNS, HTTP, ARP, ICMP.
- [ ] Implement packet detail panel with headers + hex dump + ASCII view.
- [ ] Add protocol statistics summary in the analyzer screen.
- [ ] Implement `.pcap` export use case in `lib/domain/usecases/packets/export_pcap_usecase.dart` from no-root captured packets.
- [ ] Validate generated `.pcap` by opening it in Wireshark (DNS + TCP packets visible).
- [ ] Keep JSON/CSV export as fallback when packet-level export is unavailable.
- [ ] Show privacy notice before the VPN permission request.
- [ ] Keep `4.2 tcpdump Integration (root)` optional and non-blocking for release.

No-root Phase 4 is considered complete when:

- [ ] Capture starts/stops on a non-root phone with stable behavior.
- [ ] Live packet list is filterable and updates in real time.
- [ ] Packet detail includes human-readable fields plus hex/ASCII payload view.
- [ ] Exported `.pcap` opens correctly in Wireshark.

---

### Phase 5 — Threat Detection & Security Scanning (Sprint 9–10)

**Goal:** Add active security analysis: vulnerability scanning, ARP spoofing detection, background device monitoring, and push notifications.

**What you will learn:** What CVEs are and how vulnerability databases work, how ARP poisoning attacks work and how to detect them, how Android background services work with WorkManager, and how to send local push notifications.

#### 5.1 CVE / Vulnerability Database
- Bundle `assets/cve_db.json` — a curated list of CVEs mapped to port numbers and service banners
- Format: `{ "port": 21, "service": "vsftpd 2.3.4", "cve": "CVE-2011-2523", "severity": "Critical", "description": "...", "fix": "..." }`
- Create `lib/data/local/cve_repository.dart` to load and query this database
- Add an OTA update mechanism: on app launch, check a remote URL for a newer `cve_db.json` and download it silently
- **Why local DB:** Making a remote API call for every port on every device would be slow and require internet. A local DB is instant. The OTA update keeps it current without releasing a new app version.

#### 5.2 Vulnerability Scanner Engine
Create `lib/domain/usecases/security/vuln_scan_usecase.dart`.
- Input: a `Device` with its list of open `Port` objects (from Phase 2/3)
- For each open port, query the CVE database for matches by port number and banner string
- Calculate a risk score: Critical (10) / High (7) / Medium (4) / Low (1) — take the highest severity found
- Output: `VulnScanResult` with list of findings, overall risk level, and remediation steps
- **Why risk scoring:** Not all vulnerabilities are equal. A critical RCE (Remote Code Execution) CVE on port 21 is far more urgent than an informational finding. Scoring lets the user prioritize which device to fix first.

#### 5.3 Vulnerability Scanner UI
Create `lib/presentation/screens/vuln_scanner/vuln_scanner_screen.dart`.
- List of scanned devices with risk badge (color: red/orange/yellow/green)
- Tap a device → detailed findings list, each showing CVE ID, severity, affected service, description, and fix
- Show disclaimer on first use: "This scanner is informational only. Only scan networks you own or have permission to test."

#### 5.4 ARP Spoofing Detection Service
Create `lib/services/arp/arp_monitor_service.dart`.
- Every 30 seconds, read the current ARP table (`/proc/net/arp` or via sockets)
- Compare each IP→MAC pair against the known-good baseline stored in the database
- If a MAC address changes for a known IP → trigger an `Alert` of type `ARPSpoofing`
- Validate gateway MAC separately (most critical — gateway spoofing = full MITM)
- **Why ARP spoofing is dangerous:** ARP has no authentication. An attacker on your WiFi can send fake ARP replies claiming "I am the gateway" to redirect all your traffic through their device, reading everything unencrypted.

#### 5.5 Background Device Monitor (WorkManager)
Create a WorkManager periodic task (every 15 minutes) that:
- Performs a quick LAN scan
- Compares discovered MACs against the trusted devices list in the database
- If a new, untrusted MAC is found → trigger a push notification
- **Why WorkManager:** Android aggressively kills background processes to save battery. WorkManager is the Android-recommended API for deferrable background tasks — it survives app close, device reboot, and battery optimization.

#### 5.6 Push Notifications
Create `lib/services/notifications/notification_service.dart` using `flutter_local_notifications`.
- Notification channels: "New Device" (low priority), "Security Alert" (high priority, heads-up)
- Tapping a notification deep-links into the relevant screen via go_router
- **Why notification channels:** Android 8+ requires apps to declare channels. Users can silence specific channels (e.g., mute "New Device" but keep "Security Alert" on). This gives users control and avoids your app being muted entirely.

---

### Phase 6 — Extended Security Tools (Sprint 11–12)

**Goal:** Add the more advanced security features: HTTP traffic inspection, Evil Twin detection, Bluetooth scanning, password auditing, and Wake-on-LAN.

**What you will learn:** How HTTP proxying works, how WiFi evil twin attacks are performed and detected, how BLE advertisements work, and how the Wake-on-LAN magic packet is structured.

#### 6.1 HTTP/HTTPS Request Inspector
Extend the VpnService from Phase 4 to operate as a local HTTP proxy (CONNECT method for HTTPS).
- Parse HTTP/1.1 requests: method, URL, headers, body
- For HTTPS: perform TLS termination using a locally generated self-signed CA cert (user must install it as a trusted CA)
- Display captured requests in a Burp Suite-style interface: request list on top, detail panel on bottom
- Export any request as a `curl` command (copy to clipboard)
- **Why TLS termination is needed:** HTTPS traffic is encrypted — you can't read it without acting as a "man in the middle" yourself. The local CA cert trick is the same technique used by Burp Suite, Charles Proxy, and mitmproxy. It only works for your own device's traffic.

#### 6.2 Evil Twin / Fake AP Detector
Create `lib/domain/usecases/wifi/evil_twin_usecase.dart`.
- After a WiFi scan, group results by SSID
- Flag any SSID that appears with two or more different BSSIDs (MAC addresses) *unless* they are known to be the same router's multiple access points (same vendor OUI prefix)
- Also flag: same SSID but different security type (e.g., your home network suddenly appears as "Open")
- **Why this detects evil twins:** A real evil twin attack involves an attacker setting up a WiFi hotspot with the same SSID as a legitimate network to lure users into connecting. The attacker's AP will have a different MAC address than the real router.

#### 6.3 Bluetooth & BLE Scanner
Create `lib/domain/usecases/bluetooth/ble_scan_usecase.dart` using `flutter_blue_plus`.
- Scan for Bluetooth Classic and BLE devices
- Parse BLE advertisement data: service UUIDs → identify device type (heart rate monitor, smart lock, etc.)
- Display: device name, MAC, RSSI, device type icon, manufacturer data (hex)
- Track history in the database: first seen, last seen, max/min RSSI
- **Why track history:** Seeing a Bluetooth device appear and disappear at specific times can reveal patterns — e.g., a neighbor's device that appears every evening, or an unknown tracker following you.

#### 6.4 Password Auditor
Create `lib/domain/usecases/security/password_audit_usecase.dart`.
- Bundle `assets/default_credentials.json` — a list of `{ vendor, service, port, username, password }` entries
- After a port scan, for each open port that matches a known service, attempt connection with its default credentials
- Supported protocols: HTTP Basic Auth, FTP (via socket), Telnet (via socket), SSH (via ssh2 package)
- **Hard limit: maximum 3 credential attempts per service** — never loop through wordlists (this would be brute force)
- Display: "Default credentials ACCEPTED on 192.168.1.105:21 — admin/admin" in red, with remediation advice
- **Why only default credentials:** This tool's purpose is to find *misconfigured* devices (routers, cameras still using factory passwords), not to crack passwords. Three attempts is enough to test the most common defaults without triggering lockouts.

#### 6.5 Wake-on-LAN
Create `lib/domain/usecases/tools/wol_usecase.dart`.
- Build a Magic Packet: 6 bytes of `0xFF` followed by the target MAC address repeated 16 times
- Send as a UDP broadcast to port 9 on the subnet broadcast address (e.g., 192.168.1.255)
- After sending, ping the target every 3 seconds for 60 seconds to confirm it woke up
- Save WoL targets (name + MAC) in the database for quick access
- **Why Magic Packet works:** Network interface cards (NICs) listen for this specific byte pattern even when the computer is off (if WoL is enabled in BIOS and the NIC is powered by standby power). When detected, the NIC signals the motherboard to power on.

---

### Phase 7 — Toolbox, Reputation & Final Polish (Sprint 13–14)

**Goal:** Complete the utility toolbox, add threat intelligence integration, build the network map visualization, implement report export, and polish the app for daily use.

**What you will learn:** How DNS record types work, how TLS certificates are structured, how threat intelligence APIs are used, and how to render node-graph visualizations in Flutter.

#### 7.1 mDNS / Bonjour Browser
Create `lib/domain/usecases/tools/mdns_usecase.dart` using `multicast_dns`.
- Send mDNS queries for common service types on the `224.0.0.251:5353` multicast address
- Parse responses: service name, hostname, IP, port, TXT key-value records
- Display grouped by service type with appropriate icons
- **Why mDNS is valuable:** mDNS (used by Bonjour/Avahi) reveals services that don't show up in a standard port scan because the device advertises them voluntarily. A Chromecast, AirPlay speaker, or network printer will announce itself here even before you know its IP.

#### 7.2 IP / Domain Reputation Check
Create `lib/domain/usecases/tools/reputation_usecase.dart`.
- APIs to integrate (user provides free-tier API keys in Settings):
  - **AbuseIPDB** (`https://api.abuseipdb.com/api/v2/check`) — abuse reports
  - **VirusTotal** (`https://www.virustotal.com/api/v3/ip_addresses/{ip}`) — malware/phishing
  - **ip-api.com** (free, no key) — geolocation + ISP + ASN
- Aggregate results into a single reputation card with threat level badge
- Integrate into Device Detail screen: one-tap reputation check for any discovered LAN IP or its gateway

#### 7.3 DNS Lookup Tool
Create `lib/domain/usecases/tools/dns_lookup_usecase.dart`.
- Use `dart:io` `InternetAddress.lookup()` for A/AAAA
- Use a DNS-over-HTTPS API (e.g., Cloudflare `1.1.1.1/dns-query`) for MX, TXT, CNAME, PTR, NS records
- Display all records in a structured expandable list

#### 7.4 SSL/TLS Certificate Checker
Create `lib/domain/usecases/tools/ssl_checker_usecase.dart`.
- Open a raw TLS socket to the target host on port 443
- Extract the certificate: subject, issuer, validity dates, SAN, key size, signature algorithm, cipher suite
- Flag: expired, self-signed, soon-to-expire (< 30 days), weak cipher (RC4, MD5, SHA1)
- **Why TLS inspection matters:** An expired or self-signed certificate on a device on your LAN (e.g., a router admin panel) is a security risk. Users often click through warnings — this tool makes the issue visible.

#### 7.5 HTTP Security Headers Analyzer
Create `lib/domain/usecases/tools/headers_analyzer_usecase.dart`.
- Make an HTTP HEAD (then GET) request to the target URL
- Check for each security header: presence, value, and whether the value is correctly configured
- Grade each header A/B/C/F and compute an overall score
- Show plain-language explanations for non-technical users

#### 7.6 Whois Lookup
- Use a public Whois REST API (e.g., `https://who-dat.as93.net/{domain}`)
- Display: registrar, registrant org, creation date, expiry date, nameservers, status flags

#### 7.7 Subnet Calculator
Create a pure Dart utility (no network calls needed):
- Input: any IP + CIDR notation (e.g., `192.168.1.50/24`)
- Output: network address, broadcast address, first/last host, total hosts, subnet mask, wildcard mask

#### 7.8 Network Map Graph View
Create `lib/presentation/screens/dashboard/network_map_widget.dart` using `graphview`.
- Central node: the gateway router (with external IP displayed)
- Connected nodes: all discovered LAN devices
- Node color: green (trusted), orange (unknown), red (has vulnerabilities)
- Tap a node → open Device Detail screen
- Pinch to zoom, drag to pan

#### 7.9 Report Export
Create `lib/domain/usecases/reports/export_report_usecase.dart`.
- Generate a JSON report: all devices, their ports, vulnerabilities, and alerts from the last scan
- Generate a PDF report using the `pdf` package: formatted table of devices, findings summary, timestamp
- Share via `share_plus`

#### 7.10 Settings Screen
Create `lib/presentation/screens/settings/settings_screen.dart`.
- API keys section: AbuseIPDB, VirusTotal (stored in `flutter_secure_storage`, never in plain SharedPreferences)
- Trusted devices list: view and remove trusted MACs
- Notification preferences: toggle each alert type
- Scan defaults: default port range, ping interval, scan concurrency
- Data management: clear scan history, clear packet capture DB
- About: app version, GitHub link, legal disclaimer

#### 7.11 Onboarding Flow
Create a 4-screen onboarding that runs only on first launch:
1. Welcome to GhostScan — what it does
2. Permissions explained — why Location, Bluetooth, Notifications are needed
3. Root mode — what changes with/without root
4. Legal disclaimer — agree before proceeding
- **Why onboarding matters:** Network scanning tools can be alarming to users who don't understand what they're seeing. A clear onboarding sets expectations, explains each permission honestly, and ensures the user consents to the legal disclaimer.

---

## 10. Coding Conventions

- All business logic lives in `domain/usecases/` — UI never calls repositories directly
- Use `freezed` for all entities and states
- Every screen has its own `ViewModel` (Riverpod `StateNotifier`)
- Native operations (root shell, VPN) are always wrapped in a `Service` class with a clean Dart interface
- Error handling: use `Either<Failure, T>` (from `fpdart`) for all use cases
- No hardcoded strings in UI — use a `AppStrings` constants class
- Async operations must show loading state and handle errors gracefully in the UI
- All network scanning is opt-in (user taps "Scan") — no background scanning without explicit user permission

---

## 11. Security & Legal Notes

- The app is for **personal, authorized network analysis only**
- No exploitation capabilities — vulnerability scanner is informational
- The vulnerability scanner must display a disclaimer on first use
- Packet capture must display a privacy notice (captured data stays on device)
- The pcap export file should be clearly labeled with a warning comment

---

---

## 12. Root-Level Files Reference

| File | Purpose |
|---|---|
| `pubspec.yaml` | Flutter package manifest and asset declarations |
| `pubspec.lock` | Auto-generated lock file (do not edit manually) |
| `analysis_options.yaml` | Dart linter rules |
| `devtools_options.yaml` | Flutter DevTools configuration |
| `ghostscan.iml` | IntelliJ/Android Studio module file (auto-generated) |
| `comands` | Personal notes / quick reference commands (not committed) |
| `flutter_01.png` | App screenshot / UI reference image |
| `.metadata` | Flutter SDK version tracking (auto-generated, do not edit) |
| `.gitignore` | Git ignore rules |
| `.flutter-plugins-dependencies` | Auto-generated plugin dependency graph |

---

*Last updated: 2026 — maintained alongside the codebase. Update this document when architecture or feature scope changes.*
