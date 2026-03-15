package com.ghostscan.ghostscan.vpn

import android.content.Intent
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.net.VpnService
import android.net.wifi.WifiManager
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.EventChannel
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.MulticastSocket
import java.net.NetworkInterface
import java.net.Socket
import java.util.concurrent.Callable
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import kotlin.random.Random

/**
 * Short-lived local VPN service used to:
 *
 *  1. Establish a TUN interface (gives us a VPN execution context and is
 *     the foundation for future packet-capture features in the Analyze screen).
 *
 *  2. Attempt ARP table reads from the Kotlin service thread.
 *     Android 10+ SELinux policy blocks /proc/net/arp and SIOCGARP for the
 *     untrusted_app domain regardless of thread origin, so this will still
 *     return nothing on strict builds — it is tried anyway for OEM kernels
 *     that may have looser policies.
 *
 *  3. Send an SSDP M-SEARCH multicast and collect unicast replies.
 *     SSDP works without any special permission: we send a UDP datagram to
 *     239.255.255.250:1900 (protected so it bypasses the TUN) and receive
 *     unicast replies that contain SERVER / model information.
 *     This reliably enriches device names for routers, Windows PCs, smart TVs
 *     and any UPnP-capable device on the LAN.
 *
 * Results are streamed to Flutter via a static [EventChannel.EventSink] that
 * is wired by [MainActivity] when the EventChannel listener is attached.
 *
 * The service is self-terminating: it stops automatically when the scan
 * completes or after [SSDP_TIMEOUT_MS] elapses.
 */
class GhostVpnService : VpnService() {

    // ─────────────────────────────────────────────────────────── companion ──

    companion object {
        const val ACTION_START    = "com.ghostscan.vpn.START"
        const val ACTION_STOP     = "com.ghostscan.vpn.STOP"
        const val EXTRA_SUBNET    = "subnet"
        const val EXTRA_ALIVE_IPS = "alive_ips"
        const val ACTION_START_CAPTURE = "com.ghostscan.vpn.START_CAPTURE"
        const val EXTRA_CAPTURE_MODE = "capture_mode"
        private const val DISCOVERY_TIMEOUT_MS = 5_000L
        private const val NETBIOS_PER_IP_MS    = 1_000
        private const val TUN_MTU              = 1_500
        private const val MAX_EVENTS_PER_DRAIN = 256
        private const val MAX_FLOW_QUEUE = 8_000
        private const val DIAG_EMIT_INTERVAL_MS = 800L
        private const val TCP_RELAY_IDLE_TIMEOUT_MS = 12_000L
        private const val MAX_TCP_RELAYS = 160
        private const val TCP_METRICS_EMIT_INTERVAL_MS = 5_000L
        private const val TCP_CONNECT_TIMEOUT_MS = 2_500L
        private const val TCP_HANDSHAKE_TIMEOUT_MS = 4_000L
        private const val TCP_HALF_CLOSE_TIMEOUT_MS = 3_000L
        private const val UDP_FLOW_EMIT_THROTTLE_MS = 3_000L
        private const val MAX_EVENT_HEX_BYTES = 256

        private val MDNS_SERVICES = listOf(
            "_googlecast._tcp.local",       // Chromecast / Google Home
            "_adb._tcp.local",              // Android Debug Bridge (legacy)
            "_adb-tls-connect._tcp.local",  // Android wireless debugging
            "_airplay._tcp.local",          // Apple AirPlay (iPhone, iPad, Mac, Apple TV)
            "_raop._tcp.local",             // AirPlay audio (AirPort Express, older Apple)
            "_companion-link._tcp.local",   // watchOS / iOS companion link
            "_homekit._tcp.local",          // HomeKit accessories
            "_spotify-connect._tcp.local",  // Spotify Connect speakers
            "_http._tcp.local",             // Generic HTTP services
            "_smb._tcp.local",              // Samba / Windows shares
            "_ipp._tcp.local",              // IPP printers
            "_apple-mobdev2._tcp.local",    // Apple mobile device pairing (Xcode)
            "_androidtvremote2._tcp.local", // Android TV remote
            "_workstation._tcp.local",      // Avahi workstation (Linux / macOS)
            "_sftp-ssh._tcp.local",         // SFTP / SSH servers
            "_device-info._tcp.local",      // Generic device-info (TCP)
            "_device-info._udp.local",      // Apple device-info (UDP)
            "_services._dns-sd._udp.local", // DNS-SD service enumeration
        )

        // Unicast fallback: include high-signal service queries, not only
        // generic DNS-SD enumeration, to obtain richer device labels.
        private val MDNS_UNICAST_SERVICES = listOf(
            "_services._dns-sd._udp.local",
            "_googlecast._tcp.local",
            "_airplay._tcp.local",
            "_raop._tcp.local",
            "_spotify-connect._tcp.local",
            "_homekit._tcp.local",
            "_androidtvremote2._tcp.local",
            "_apple-mobdev2._tcp.local",
            "_workstation._tcp.local",
            "_http._tcp.local",
        )

        /**
         * Set by [MainActivity]'s EventChannel StreamHandler; written from
         * the main thread, read from [GhostVpnWorker] via [emit].
         */
        @Volatile
        var eventSink: EventChannel.EventSink? = null
    }

    // ─────────────────────────────────────────────────────────── state ──────

    private var tun: ParcelFileDescriptor? = null
    private val running = AtomicBoolean(false)
    private val sessionCounter = AtomicLong(0)
    @Volatile private var activeSessionId: Long = 0L
    @Volatile private var activeMode: String = "idle"
    private val tunOutLock = Any()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val eventQueue = ConcurrentLinkedQueue<Map<String, Any>>()
    private val eventQueueSize = AtomicInteger(0)
    private val drainScheduled = AtomicBoolean(false)
    private val droppedFlowEvents = AtomicLong(0)
    @Volatile private var lastDiagEmitMs = 0L
    private val tcpRelayDataInEvents = AtomicLong(0)
    private val tcpRelayDataOutEvents = AtomicLong(0)
    private val tcpRelayDataInBytes = AtomicLong(0)
    private val tcpRelayDataOutBytes = AtomicLong(0)
    private val tcpRelayReadTimeouts = AtomicLong(0)
    private val tcpRelayReadEof = AtomicLong(0)
    private val tcpRelayReadErrors = AtomicLong(0)
    private val tcpRelayPayloadBeforeConnect = AtomicLong(0)
    private val tcpRelayConnectErrors = AtomicLong(0)
    private val tcpSessions = ConcurrentHashMap<String, TcpSessionMeta>()
    private val tcpRelays = ConcurrentHashMap<String, TcpRelaySession>()
    private val tcpRelayExec = Executors.newCachedThreadPool()
    private val udpFlowLastEmit = ConcurrentHashMap<String, Long>()

    private data class TcpSessionMeta(
        var state: String,
        var lastSeenMs: Long,
        val srcIp: String,
        val srcPort: Int,
        val dstIp: String,
        val dstPort: Int,
    )

    private data class TcpRelaySession(
        val key: String,
        val srcIp: String,
        val srcPort: Int,
        val dstIp: String,
        val dstPort: Int,
        val socket: Socket,
        val isIpv6: Boolean,
        val createdAtMs: Long = System.currentTimeMillis(),
        @Volatile var connected: Boolean = false,
        @Volatile var connectedAtMs: Long = 0,
        @Volatile var lastSeenMs: Long = System.currentTimeMillis(),
        @Volatile var lastClientActivityMs: Long = System.currentTimeMillis(),
        @Volatile var lastServerActivityMs: Long = System.currentTimeMillis(),
        val bytesUp: AtomicLong = AtomicLong(0),
        val bytesDown: AtomicLong = AtomicLong(0),
        val pendingUp: AtomicLong = AtomicLong(0),
        val pendingDown: AtomicLong = AtomicLong(0),
        val lastMetricsEmitMs: AtomicLong = AtomicLong(System.currentTimeMillis()),
        @Volatile var clientNextSeq: Long = 0,
        @Volatile var serverNextSeq: Long = 0,
        @Volatile var handshaked: Boolean = false,
        @Volatile var sawClientFin: Boolean = false,
        @Volatile var sawServerFin: Boolean = false,
    )

    // ─────────────────────────────────────────────────────────── lifecycle ──

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP || intent == null) {
            emit("capture_stopped", emptyMap<String, String>())
            teardown(activeSessionId, force = true)
            return START_NOT_STICKY
        }
        when (intent.action) {
            ACTION_START_CAPTURE -> {
                val sessionId = beginNewSession("capture")
                Thread({
                    runCapture(sessionId)
                }, "GhostCaptureWorker").apply { isDaemon = true; start() }
            }
            else -> { // ACTION_START — discovery mode (default)
                val sessionId = beginNewSession("discovery")
                val subnet   = intent.getStringExtra(EXTRA_SUBNET) ?: autoDetectSubnet()
                val aliveIps = intent.getStringArrayListExtra(EXTRA_ALIVE_IPS)?.toList()
                               ?: emptyList()
                Thread({ runScan(subnet, aliveIps, sessionId) }, "GhostVpnWorker").apply {
                    isDaemon = true; start()
                }
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        teardown(activeSessionId, force = true)
        super.onDestroy()
    }

    // ─────────────────────────────────────────────────────────── scan flow ──

    private fun runScan(subnet: String, aliveIps: List<String>, sessionId: Long) {
        try {
            if (!isSessionActive(sessionId)) return
            // ── 1. Establish minimal TUN ──────────────────────────────────
            // Routes only the dummy 10.99.99.0/30 block through TUN so that
            // no real LAN traffic is intercepted.  The primary purpose at
            // this stage is to hold the VPN context open; future releases
            // will add real routes for packet capture.
            tun = Builder()
                .setSession("GhostScan")
                .setMtu(TUN_MTU)
                .addAddress("10.99.99.1", 30)
                .addRoute("10.99.99.0", 30)
                .establish()

            if (tun == null) {
                if (isSessionActive(sessionId)) {
                    emit("error", mapOf("message" to "TUN establish failed"))
                }
                return
            }
            if (!isSessionActive(sessionId)) return
            running.set(true)

            // ── 2. ARP table read (best-effort) ───────────────────────────
            val arpMacs = readArpFromServiceContext(aliveIps)
            if (isSessionActive(sessionId) && arpMacs.isNotEmpty()) {
                emit("arp", arpMacs)
            }

            // ── 3. SSDP + NetBIOS + mDNS concurrently ────────────────────
            val exec = Executors.newFixedThreadPool(3)
            val ssdpF    = exec.submit(Callable<Map<String, String>> { discoverViaSsdp(aliveIps) })
            val netbiosF = exec.submit(Callable<Map<String, String>> { discoverViaNetBios(aliveIps) })
            val mdnsF    = exec.submit(Callable<Map<String, String>> { discoverViaMdns(aliveIps) })
            exec.shutdown()

            fun <T> safeGet(f: java.util.concurrent.Future<T>, default: T): T =
                try { f.get(8, TimeUnit.SECONDS) } catch (_: Exception) { default }

            val ssdpResults    = safeGet(ssdpF,    emptyMap<String, String>())
            val netbiosResults = safeGet(netbiosF, emptyMap<String, String>())
            val mdnsResults    = safeGet(mdnsF,    emptyMap<String, String>())

            if (isSessionActive(sessionId) && ssdpResults.isNotEmpty()) {
                emit("ssdp", ssdpResults)
            }
            if (isSessionActive(sessionId) && netbiosResults.isNotEmpty()) {
                emit("netbios", netbiosResults)
            }
            if (isSessionActive(sessionId) && mdnsResults.isNotEmpty()) {
                emit("mdns", mdnsResults)
            }

        } catch (e: Exception) {
            if (isSessionActive(sessionId)) {
                emit("error", mapOf("message" to (e.message ?: "unknown error")))
            }
        } finally {
            if (isSessionActive(sessionId)) {
                emit("done", emptyMap<String, String>())
            }
            teardown(sessionId)
        }
    }

    // ─────────────────────────────────────────────────────────── ARP read ──

    /**
     * Attempts to read ARP / neighbour data from the current process context.
     * On strict Android 10+ (Pixel, Samsung, Realme with AOSP SELinux) both
     * methods will be denied; on some OEM builds they may succeed.
     */
    private fun readArpFromServiceContext(targetIps: List<String>): Map<String, String> {
        val result = mutableMapOf<String, String>()

        // `ip neigh show` — only reliable method on Android 10+ no-root.
        // /proc/net/arp is blocked by SELinux (proc_net type, untrusted_app
        // has no read permission) and only generates AVC denied audit entries.
        try {
            val proc = Runtime.getRuntime().exec(arrayOf("/system/bin/ip", "neigh", "show"))
            proc.inputStream.bufferedReader().readLines().forEach { line ->
                if ("FAILED" in line || "INCOMPLETE" in line) return@forEach
                val cols = line.trim().split(Regex("\\s+"))
                val idx  = cols.indexOf("lladdr")
                if (idx != -1 && idx + 1 < cols.size) {
                    val ip  = cols[0]
                    val mac = cols[idx + 1]
                    if (isValidMac(mac) && (targetIps.isEmpty() || ip in targetIps))
                        result[ip] = mac
                }
            }
            proc.waitFor()
        } catch (_: Exception) {}

        return result
    }

    // ─────────────────────────────────────────────────────────── SSDP ───────

    /**
     * Sends an SSDP M-SEARCH on the local network and collects unicast replies.
     *
     * The socket is protected ([protect]) so traffic bypasses the TUN and
     * reaches the WiFi interface directly, avoiding routing loops.
     *
     * Returns a map of IP → SERVER-header string (e.g.
     * "Linux/5.4 UPnP/1.0 MiniUPnPd/2.1") for every device that replies.
     */
    private fun discoverViaSsdp(filterIps: List<String>): Map<String, String> {
        val result = mutableMapOf<String, String>()
        try {
            val query = ("M-SEARCH * HTTP/1.1\r\n" +
                         "HOST: 239.255.255.250:1900\r\n" +
                         "MAN: \"ssdp:discover\"\r\n" +
                         "MX: 3\r\n" +
                         "ST: ssdp:all\r\n\r\n").toByteArray(Charsets.UTF_8)

            val socket = DatagramSocket()
            protect(socket) // bypass TUN — goes directly to WiFi

            socket.soTimeout = 1000 // 1 s per receive call
            socket.send(
                DatagramPacket(
                    query, query.size,
                    InetAddress.getByName("239.255.255.250"), 1900,
                )
            )

            val buf      = ByteArray(4096)
            val deadline = System.currentTimeMillis() + DISCOVERY_TIMEOUT_MS
            while (System.currentTimeMillis() < deadline) {
                try {
                    val pkt = DatagramPacket(buf, buf.size)
                    socket.receive(pkt)
                    val ip   = pkt.address.hostAddress ?: continue
                    val text = String(pkt.data, 0, pkt.length, Charsets.UTF_8)
                    val info = parseSsdpResponse(text) ?: continue
                    if (filterIps.isEmpty() || ip in filterIps) {
                        result[ip] = info
                    }
                } catch (_: java.net.SocketTimeoutException) {
                    // expected — keep looping until deadline
                }
            }
            socket.close()
        } catch (_: Exception) {}
        return result
    }

    private fun parseSsdpResponse(text: String): String? {
        if (!text.startsWith("HTTP/1.1 200") && !text.startsWith("NOTIFY")) return null
        // Prefer SERVER header ("Linux/5.4 UPnP/1.0 MiniUPnPd/2.1")
        return text.lines()
            .firstOrNull { it.startsWith("SERVER:", ignoreCase = true) }
            ?.substringAfter(":")
            ?.trim()
    }

    // ─────────────────────────────────────────────────────────── NetBIOS ───

    /**
     * Sends NetBIOS Node Status (NBSTAT) requests to each alive IP on UDP/137.
     * Returns IP → "PCNAME (WORKGROUP)" for Windows/Samba devices that reply.
     */
    private fun discoverViaNetBios(targetIps: List<String>): Map<String, String> {
        if (targetIps.isEmpty()) return emptyMap()
        val result = ConcurrentHashMap<String, String>()
        val query  = buildNetBiosQuery()
        val pool   = Executors.newFixedThreadPool(minOf(targetIps.size, 20))
        targetIps.forEach { ip ->
            pool.submit {
                try {
                    DatagramSocket().use { sock ->
                        protect(sock)
                        sock.soTimeout = NETBIOS_PER_IP_MS
                        sock.send(DatagramPacket(query, query.size, InetAddress.getByName(ip), 137))
                        val buf = ByteArray(1_024)
                        val pkt = DatagramPacket(buf, buf.size)
                        sock.receive(pkt)
                        parseNetBiosResponse(pkt.data, pkt.length)?.let { name ->
                            // Follow up with SMB probe to retrieve the Windows OS version string.
                            val os = probeSmb(ip)
                            result[ip] = if (os != null) "$name\n$os" else name
                        }
                    }
                } catch (_: Exception) {}
            }
        }
        pool.shutdown()
        // NBSTAT(1 s) + SMB probe(1.2 s) + margin = 3.5 s per-thread ceiling.
        pool.awaitTermination(3_500L, TimeUnit.MILLISECONDS)
        return result
    }

    /**
     * Probes TCP port 445 for a Windows OS version string via an SMB1 NEGOTIATE
     * exchange.  The SMB1 NEGOTIATE response (when extended security is not
     * negotiated) contains a null-terminated UTF-16LE ServerOS field, e.g.
     * "Windows 10 Home 19041" or "Windows Server 2022 Standard 20348".
     *
     * Falls back to the string "Windows" when a connection succeeds but the
     * OS string is unavailable (SMB1 disabled / extended security in use).
     * Returns null when port 445 is unreachable.
     */
    private fun probeSmb(ip: String): String? {
        return try {
            Socket().use { sock ->
                protect(sock)
                sock.connect(InetSocketAddress(ip, 445), 1_200)
                sock.soTimeout = 1_200
                // SMB1 NEGOTIATE over direct TCP (NetBIOS session header + SMB header +
                // WordCount + ByteCount + one dialect "NT LM 0.12").
                // Flags2 = 0xC001: UNICODE | NT_STATUS | LONG_NAMES, no ext-security bit.
                val req = byteArrayOf(
                    // NetBIOS session header: type=0, 3-byte length = 47 (0x2F)
                    0x00, 0x00, 0x00, 0x2F,
                    // SMB1 header (32 bytes)
                    0xFF.toByte(), 0x53, 0x4D, 0x42, // \xFFSMB
                    0x72,                             // Command: NEGOTIATE
                    0x00, 0x00, 0x00, 0x00,           // Status = 0
                    0x08,                             // Flags
                    0x01, 0xC0.toByte(),              // Flags2 (little-endian 0xC001)
                    0x00, 0x00,                       // PIDHigh
                    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // SecuritySig
                    0x00, 0x00,                       // Reserved
                    0xFF.toByte(), 0xFF.toByte(),     // TID
                    0xFF.toByte(), 0xFE.toByte(),     // PIDLow
                    0x00, 0x00,                       // UID
                    0x40, 0x00,                       // MID
                    // NEGOTIATE body
                    0x00,                             // WordCount = 0
                    0x0C, 0x00,                       // ByteCount = 12
                    0x02, 0x4E, 0x54, 0x20, 0x4C, 0x4D, 0x20,
                    0x30, 0x2E, 0x31, 0x32, 0x00,    // \x02NT LM 0.12\x00
                )
                sock.outputStream.write(req)
                val resp = ByteArray(512)
                val read = sock.inputStream.read(resp)
                if (read < 37) return "Windows"
                // Verify \xFF SMB signature in response
                if (resp[4] != 0xFF.toByte() || resp[5] != 0x53.toByte()) return null
                val wordCount = resp[36].toInt() and 0xFF
                if (wordCount < 17) return "Windows"
                // Capabilities field is at full-packet offset 56–59 (little-endian).
                // Bit 31 (MSB of byte[59]) = CAP_EXTENDED_SECURITY.
                val extSec = (resp[59].toInt() and 0x80) != 0
                if (extSec) return "Windows"
                // Non-extended: skip ChallengeLength bytes at offset 70, then parse
                // the first null-terminated UTF-16LE string starting at offset 73.
                val challengeLen = resp[70].toInt() and 0xFF
                val strOff = 73 + challengeLen
                if (strOff >= read) return "Windows"
                val sb = StringBuilder()
                var i = strOff
                while (i + 1 < read) {
                    val ch = (resp[i].toInt() and 0xFF) or ((resp[i + 1].toInt() and 0xFF) shl 8)
                    i += 2
                    if (ch == 0) break
                    if (ch in 32..126) sb.append(ch.toChar())
                }
                val os = sb.toString().trim()
                if (os.isNotEmpty()) os else "Windows"
            }
        } catch (_: Exception) { null }
    }

    /** Builds a 50-byte NetBIOS NBSTAT query for the wildcard "*" name. */
    private fun buildNetBiosQuery(): ByteArray {
        val pkt = ByteArray(50)
        pkt[0] = 0x00; pkt[1] = 0x01          // Transaction ID
        pkt[4] = 0x00; pkt[5] = 0x01          // QDCOUNT = 1
        pkt[12] = 0x20                          // Name length = 32
        pkt[13] = 'C'.code.toByte(); pkt[14] = 'K'.code.toByte() // "*" encoded
        for (i in 15..44) pkt[i] = 'A'.code.toByte()             // 15×null encoded
        pkt[47] = 0x21                          // Type: NBSTAT
        pkt[49] = 0x01                          // Class: IN
        return pkt
    }

    /**
     * Parses a NetBIOS Node Status response.
     * Returns "MACHINE (WORKGROUP)" or "MACHINE" on success.
     */
    private fun parseNetBiosResponse(data: ByteArray, len: Int): String? {
        if (len < 57) return null
        if (data[2].toInt() and 0x80 == 0) return null // not a response
        val qdCount  = ((data[4].toInt() and 0xFF) shl 8) or (data[5].toInt() and 0xFF)
        // RDATA offset: header(12) + optional question(38) + answer name(34) + type/class/TTL/rdlen(10)
        val rdataOff = 12 + (if (qdCount > 0) 38 else 0) + 44
        if (rdataOff >= len) return null
        val numNames = data[rdataOff].toInt() and 0xFF
        if (numNames == 0 || numNames > 50) return null
        val base = rdataOff + 1
        if (base + numNames * 18 > len) return null
        var machine: String? = null; var workgroup: String? = null
        for (i in 0 until numNames) {
            val off     = base + i * 18
            val name    = String(data, off, 15, Charsets.US_ASCII).trimEnd()
            val type    = data[off + 15].toInt() and 0xFF
            val isGroup = (data[off + 16].toInt() and 0x80) != 0
            if (type == 0x00 && !isGroup && machine == null && name.isNotBlank()) machine = name
            if ((type == 0x00 && isGroup) || type == 0x1C)
                if (workgroup == null && name.isNotBlank()) workgroup = name
        }
        return machine?.let { if (workgroup != null && workgroup != it) "$it ($workgroup)" else it }
    }

    // ─────────────────────────────────────────────────────────── mDNS ──────

    /**
     * Sends mDNS PTR queries for common service types to 224.0.0.251:5353 and
     * listens for responses on a [MulticastSocket] joined to the WiFi interface.
     *
     * A plain [DatagramSocket] cannot receive multicast packets (devices respond
     * to 224.0.0.251, not back to our unicast address), so we MUST use
     * [MulticastSocket] with an explicit [MulticastSocket.joinGroup] call on the
     * WiFi interface to receive those replies.
     *
     * Returns IP → "DeviceName [service]" for each device that responds.
     * Covers: Chromecast, Apple TV, iPhone/iPad (AirPlay/Companion),
     * Spotify speakers, Linux/macOS workstations, network printers.
     */
    private fun discoverViaMdns(filterIps: List<String>): Map<String, String> {
        val result = mutableMapOf<String, String>()
        val group  = InetAddress.getByName("224.0.0.251")
        var multicastLock: WifiManager.MulticastLock? = null
        try {
            // Many Android OEMs throttle/drop multicast to apps unless a
            // MulticastLock is held (even with active WiFi).
            val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            multicastLock = wifi?.createMulticastLock("ghostscan_mdns")
            multicastLock?.setReferenceCounted(false)
            multicastLock?.acquire()

            // MulticastSocket(5353) sets SO_REUSEADDR so it can co-exist with
            // Android’s NSD service that also binds port 5353.
            MulticastSocket(5353).use { socket ->
                protect(socket)
                socket.soTimeout = 1_500
                // Join the mDNS multicast group on the WiFi interface so that
                // multicast responses from other devices actually reach us.
                try {
                    val wifiIface = getWifiInterface()
                    if (wifiIface != null)
                        socket.joinGroup(InetSocketAddress(group, 5353), wifiIface)
                    else
                        @Suppress("DEPRECATION") socket.joinGroup(group)
                } catch (_: Exception) {}
                // Send PTR queries in batches to keep each UDP packet small.
                for (batch in MDNS_SERVICES.chunked(4)) {
                    try {
                        val q = buildMdnsQuery(batch)
                        socket.send(DatagramPacket(q, q.size, group, 5353))
                    } catch (_: Exception) {}
                }
                val buf      = ByteArray(4096)
                val deadline = System.currentTimeMillis() + DISCOVERY_TIMEOUT_MS
                while (System.currentTimeMillis() < deadline) {
                    try {
                        val pkt = DatagramPacket(buf, buf.size)
                        socket.receive(pkt)
                        val ip = pkt.address.hostAddress ?: continue
                        // Keep filter advisory only: mDNS can reveal devices
                        // that did not answer TCP probes but are still alive.
                        val info = parseMdnsResponse(pkt.data, pkt.length) ?: continue
                        val previous = result[ip]
                        if (previous == null || mdnsInfoScore(info) > mdnsInfoScore(previous)) {
                            result[ip] = info
                        }
                    } catch (_: java.net.SocketTimeoutException) {}
                }
                try { @Suppress("DEPRECATION") socket.leaveGroup(group) } catch (_: Exception) {}
            }

            // OEM fallback: some stacks drop multicast responses even with
            // MulticastLock. Probe alive IPs directly on UDP/5353.
            if (result.isEmpty() && filterIps.isNotEmpty()) {
                result.putAll(discoverViaMdnsUnicast(filterIps))
            }
        } catch (_: Exception) {
        } finally {
            try { multicastLock?.release() } catch (_: Exception) {}
        }
        return result
    }

    /**
     * Fallback for OEMs where multicast mDNS reception is unreliable.
     * Sends DNS-SD PTR queries directly to known alive IPs on UDP/5353.
     */
    private fun discoverViaMdnsUnicast(targetIps: List<String>): Map<String, String> {
        if (targetIps.isEmpty()) return emptyMap()
        val result = ConcurrentHashMap<String, String>()
        val pool = Executors.newFixedThreadPool(minOf(targetIps.size, 12))

        targetIps.forEach { ip ->
            pool.submit {
                try {
                    DatagramSocket().use { sock ->
                        protect(sock)
                        sock.soTimeout = 700

                        // Send both generic enumeration and targeted service queries.
                        for (batch in MDNS_UNICAST_SERVICES.chunked(4)) {
                            val q = buildMdnsQuery(batch)
                            sock.send(DatagramPacket(q, q.size, InetAddress.getByName(ip), 5353))
                        }

                        val deadline = System.currentTimeMillis() + 1800L
                        val buf = ByteArray(4096)
                        while (System.currentTimeMillis() < deadline) {
                            try {
                                val pkt = DatagramPacket(buf, buf.size)
                                sock.receive(pkt)
                                val srcIp = pkt.address.hostAddress ?: continue
                                if (srcIp != ip) continue
                                val info = parseMdnsResponse(pkt.data, pkt.length) ?: continue
                                result.compute(srcIp) { _, old ->
                                    if (old == null || mdnsInfoScore(info) > mdnsInfoScore(old)) {
                                        info
                                    } else {
                                        old
                                    }
                                }
                            } catch (_: java.net.SocketTimeoutException) {
                                break
                            }
                        }
                    }
                } catch (_: Exception) {}
            }
        }

        pool.shutdown()
        pool.awaitTermination(3_000L, TimeUnit.MILLISECONDS)
        return result
    }

    private fun buildMdnsQuery(serviceTypes: List<String>): ByteArray {
        val buf = java.io.ByteArrayOutputStream()
        buf.write(byteArrayOf(0, 0, 0, 0))                       // ID=0, Flags=0
        buf.write(byteArrayOf(0, serviceTypes.size.toByte()))    // QDCOUNT
        buf.write(byteArrayOf(0, 0, 0, 0, 0, 0))                 // AN+NS+AR=0
        for (svc in serviceTypes) {
            for (label in svc.split(".")) {
                if (label.isEmpty()) continue
                val b = label.toByteArray(Charsets.US_ASCII)
                buf.write(b.size); buf.write(b)
            }
            buf.write(0)
            buf.write(byteArrayOf(0, 12, 0, 1)) // Type PTR, Class IN
        }
        return buf.toByteArray()
    }

    /**
     * Parses a raw mDNS/DNS UDP payload.
     * Extracts PTR instance names (e.g. "iPhone._airplay._tcp.local" → "iPhone [airplay]")
     * and A record hostnames as fallback.
     */
    private fun parseMdnsResponse(data: ByteArray, len: Int): String? {
        if (len < 12) return null
        return try {
        val qdCount = ((data[4].toInt() and 0xFF) shl 8) or (data[5].toInt() and 0xFF)
        val anCount = ((data[6].toInt() and 0xFF) shl 8) or (data[7].toInt() and 0xFF)
        val nsCount = ((data[8].toInt() and 0xFF) shl 8) or (data[9].toInt() and 0xFF)
        val arCount = ((data[10].toInt() and 0xFF) shl 8) or (data[11].toInt() and 0xFF)
        var pos = 12
        repeat(qdCount) { if (pos < len) { pos = skipDnsName(data, len, pos); pos += 4 } }
        var friendly: String? = null
        var service:  String? = null
        val serviceHints = linkedSetOf<String>()
        val txtHints = linkedMapOf<String, String>()
        repeat(anCount + nsCount + arCount) {
            if (pos >= len) return@repeat
            val (rrName, nameEnd) = readDnsName(data, len, pos)
            if (nameEnd + 10 > len) { pos = len; return@repeat }
            val rrType  = ((data[nameEnd].toInt() and 0xFF) shl 8) or (data[nameEnd + 1].toInt() and 0xFF)
            val rdLen   = ((data[nameEnd + 8].toInt() and 0xFF) shl 8) or (data[nameEnd + 9].toInt() and 0xFF)
            val rdStart = nameEnd + 10
            pos = rdStart + rdLen
            if (pos > len) return@repeat
            extractMdnsService(rrName)?.let {
                serviceHints.add(it)
                if (service == null) service = it
            }
            when (rrType) {
                12 -> { // PTR: rrName="_airplay._tcp.local", RDATA="iPhone._airplay._tcp.local"
                    val (target, _) = readDnsName(data, len, rdStart)
                    val first = target.split(".").firstOrNull()?.trim().orEmpty()
                    if (first.isNotBlank() && !first.startsWith("_")) {
                        if (friendly == null) {
                            friendly = first
                        }
                        if (service == null) {
                            service = rrName.split(".").firstOrNull()?.removePrefix("_")?.ifBlank { null }
                        }
                    } else if (first.startsWith("_")) {
                        val svc = first.removePrefix("_").ifBlank { null }
                        if (svc != null) {
                            serviceHints.add(svc)
                            if (service == null) service = svc
                        }
                    }
                }
                1  -> { // A record: rrName is hostname like "device.local"
                    if (friendly == null) {
                        val host = rrName.split(".").firstOrNull() ?: return@repeat
                        if (host.isNotBlank() && !host.startsWith("_"))
                            friendly = host.replace("-", " ")
                    }
                }
                33 -> { // SRV: rrName often contains service instance
                    if (friendly == null) {
                        val host = rrName.split(".").firstOrNull()?.trim().orEmpty()
                        if (host.isNotBlank() && !host.startsWith("_")) {
                            friendly = host
                        }
                    }
                }
                16 -> { // TXT record: key=value hints (mac, id, model, etc.)
                    val txt = parseDnsTxt(data, rdStart, rdLen)
                    for ((k, v) in txt) {
                        val key = k.lowercase()
                        if (v.isBlank()) continue
                        if (key in setOf("mac", "id", "model", "serial", "md", "pv")) {
                            if (!txtHints.containsKey(key)) txtHints[key] = v
                        }
                    }
                }
            }
        }
        val base = when {
            friendly != null -> service?.let { svc -> "$friendly [$svc]" } ?: friendly
            service != null -> "mDNS responder [$service]"
            serviceHints.isNotEmpty() -> "mDNS responder [${serviceHints.first()}]"
            else -> null
        } ?: return null
        if (txtHints.isEmpty()) return base
        val txtFlat = txtHints.entries.joinToString(";") { "${it.key}=${it.value}" }
        "$base | $txtFlat"
        } catch (_: Exception) { null }
    }

    private fun extractMdnsService(name: String): String? {
        val first = name.split(".").firstOrNull()?.trim().orEmpty()
        if (!first.startsWith("_")) return null
        return first.removePrefix("_").ifBlank { null }
    }

    private fun mdnsInfoScore(info: String): Int {
        var score = 0
        if (!info.startsWith("mDNS responder [")) score += 3
        if (info.contains("[") && info.contains("]")) score += 2
        if (info.contains(" | ")) score += 2
        return score
    }

    /** Parses DNS TXT RDATA (sequence of length-prefixed strings) into key-value pairs. */
    private fun parseDnsTxt(data: ByteArray, start: Int, len: Int): Map<String, String> {
        val out = linkedMapOf<String, String>()
        var i = start
        val end = start + len
        while (i < end) {
            val n = data[i].toInt() and 0xFF
            i++
            if (n <= 0 || i + n > end) break
            val item = try { String(data, i, n, Charsets.UTF_8) } catch (_: Exception) { "" }
            i += n
            if (item.isBlank()) continue
            val eq = item.indexOf('=')
            if (eq <= 0 || eq >= item.length - 1) continue
            val key = item.substring(0, eq).trim().lowercase()
            val value = item.substring(eq + 1).trim()
            if (key.isNotBlank() && value.isNotBlank()) {
                if (!out.containsKey(key)) out[key] = value
            }
        }
        return out
    }

    /** Reads a DNS name handling compression pointers. Returns (name, endOffset). */
    private fun readDnsName(data: ByteArray, len: Int, offset: Int): Pair<String, Int> {
        val labels = mutableListOf<String>()
        var pos = offset; var endPos = -1; var jumps = 0
        while (pos < len && jumps < 20) {
            val b = data[pos].toInt() and 0xFF
            if (b == 0) { if (endPos < 0) endPos = pos + 1; break }
            if (b and 0xC0 == 0xC0) {
                if (endPos < 0) endPos = pos + 2
                pos = ((b and 0x3F) shl 8) or (data[pos + 1].toInt() and 0xFF)
                jumps++; continue
            }
            pos++
            if (pos + b <= len) try { labels.add(String(data, pos, b, Charsets.UTF_8)) } catch (_: Exception) {}
            pos += b
        }
        if (endPos < 0) endPos = pos + 1
        return Pair(labels.joinToString("."), endPos)
    }

    /** Skips a DNS name (handling compression) and returns position after it. */
    private fun skipDnsName(data: ByteArray, len: Int, offset: Int): Int {
        var pos = offset; var jumps = 0
        while (pos < len && jumps < 20) {
            val b = data[pos].toInt() and 0xFF
            if (b == 0) return pos + 1
            if (b and 0xC0 == 0xC0) return pos + 2
            pos += b + 1; jumps++
        }
        return pos + 1
    }

    private fun isValidMac(mac: String): Boolean =
        mac.contains(":") &&
        mac != "00:00:00:00:00:00" &&
        mac != "ff:ff:ff:ff:ff:ff"

    /** Returns the first active WiFi [NetworkInterface] (wlan* / ap*), or null. */
    private fun getWifiInterface(): NetworkInterface? =
        NetworkInterface.getNetworkInterfaces()?.toList()?.firstOrNull { iface ->
            iface.isUp && !iface.isLoopback &&
            (iface.name.startsWith("wlan") || iface.name.startsWith("ap"))
        }

    @Suppress("SameReturnValue")
    private fun autoDetectSubnet(): String {
        try {
            NetworkInterface.getNetworkInterfaces()?.toList()?.forEach { iface ->
                if (iface.isUp && !iface.isLoopback &&
                    (iface.name.startsWith("wlan") || iface.name.startsWith("ap")))
                {
                    iface.interfaceAddresses.forEach { ia ->
                        if (ia.address is Inet4Address) {
                            val parts = ia.address.hostAddress!!.split(".")
                            return "${parts[0]}.${parts[1]}.${parts[2]}.0"
                        }
                    }
                }
            }
        } catch (_: Exception) {}
        return "192.168.1.0"
    }

    /**
     * Posts [data] to the Flutter EventChannel on the main thread.
     * Safe to call from any background thread.
     */
    // ──────────────────────────────────────── capture mode section ──────────

    /**
     * Capture mode: full-tunnel monitor for the phone traffic.
     *
     * UDP packets are forwarded (including DNS) and reflected back into the TUN.
     * TCP/ICMP/ICMPv6 are currently tracked as flow metadata only.
     */
    private fun runCapture(sessionId: Long) {
        if (!isSessionActive(sessionId)) return
        // Detect the DNS servers configured on the active network.
        val systemDns = detectSystemDns()

        val builder = Builder()
            .setSession("GhostScan Monitor")
            .setMtu(TUN_MTU)
            .addAddress("10.99.99.2", 24)
        builder.addRoute("0.0.0.0", 0)
        try {
            builder
                .addAddress("fd00:1:fd00:1::1", 64)
                .addRoute("::", 0)
        } catch (_: Exception) {
            // Some devices reject IPv6 TUN setup; IPv4 still works.
        }
        for (dns in systemDns) {
            try { builder.addDnsServer(dns) } catch (_: Exception) {}
        }
        if (systemDns.isEmpty()) {
            builder.addDnsServer("1.1.1.1")
        }

        tun = builder.establish() ?: run {
            if (isSessionActive(sessionId)) {
                emit("capture_error", mapOf("message" to "TUN establish failed"))
            }
            return
        }
        if (!isSessionActive(sessionId)) return
        running.set(true)
        emit("capture_started", emptyMap<String, String>())

        val tunIn  = java.io.FileInputStream(tun!!.fileDescriptor)
        val tunOut = java.io.FileOutputStream(tun!!.fileDescriptor)
        val pool   = java.util.concurrent.Executors.newFixedThreadPool(16)
        val buf    = ByteArray(TUN_MTU)

        try {
            var lastCleanupMs = 0L
            while (running.get() && isSessionActive(sessionId)) {
                val len = try { tunIn.read(buf) } catch (_: Exception) { break }
                if (len < 0) break
                if (len < 20) continue
                val pkt = buf.copyOf(len)
                pool.submit { handleCapturePacket(pkt, len, tunOut) }
                val now = System.currentTimeMillis()
                if (now - lastCleanupMs >= 1_000L) {
                    lastCleanupMs = now
                    cleanupTcpRelays(now)
                }
            }
        } finally {
            tcpSessions.clear()
            closeAllTcpRelays()
            pool.shutdownNow()
            if (isSessionActive(sessionId)) {
                emit("capture_stopped", emptyMap<String, String>())
            }
            teardown(sessionId)
        }
    }

    private fun handleCapturePacket(
        pkt: ByteArray,
        len: Int,
        tunOut: java.io.FileOutputStream,
    ) {
        if (len <= 0) return
        val version = (pkt[0].toInt() ushr 4) and 0x0F
        when (version) {
            4 -> {
                if (len < 20) return
                val ihl   = (pkt[0].toInt() and 0x0F) * 4
                val proto = pkt[9].toInt() and 0xFF
                val srcIp = formatCaptureIpv4(pkt, 12)
                val dstIp = formatCaptureIpv4(pkt, 16)
                when (proto) {
                    17 -> handleCaptureUdp(pkt, len, ihl, srcIp, dstIp, tunOut)
                    6  -> handleCaptureTcp(pkt, len, ihl, srcIp, dstIp, tunOut, false)
                    1  -> emit("flow", mapOf(
                        "proto" to "ICMP", "srcIp" to srcIp, "dstIp" to dstIp,
                        "payloadHex" to toHexLimited(pkt, ihl, len - ihl),
                        "payloadLen" to maxOf(0, len - ihl).toString(),
                        "len"   to len.toString(), "ts" to System.currentTimeMillis().toString(),
                    ))
                }
            }
            6 -> {
                if (len < 40) return
                val nextHeader = pkt[6].toInt() and 0xFF
                val srcIp = formatCaptureIpv6(pkt, 8)
                val dstIp = formatCaptureIpv6(pkt, 24)
                val l4Offset = 40
                when (nextHeader) {
                    17 -> handleCaptureUdp(pkt, len, l4Offset, srcIp, dstIp, tunOut)
                    6  -> handleCaptureTcp(pkt, len, l4Offset, srcIp, dstIp, tunOut, true)
                    58 -> emit("flow", mapOf(
                        "proto" to "ICMPv6", "srcIp" to srcIp, "dstIp" to dstIp,
                        "payloadHex" to toHexLimited(pkt, l4Offset, len - l4Offset),
                        "payloadLen" to maxOf(0, len - l4Offset).toString(),
                        "len"   to len.toString(), "ts" to System.currentTimeMillis().toString(),
                    ))
                }
            }
        }
    }

    private fun emitTcpFlow(
        pkt: ByteArray,
        len: Int,
        l4Offset: Int,
        srcIp: String,
        dstIp: String,
    ): String {
        if (l4Offset + 14 > len) return ""
        val sp = ((pkt[l4Offset].toInt()     and 0xFF) shl 8) or (pkt[l4Offset + 1].toInt() and 0xFF)
        val dp = ((pkt[l4Offset + 2].toInt() and 0xFF) shl 8) or (pkt[l4Offset + 3].toInt() and 0xFF)
        val fl = pkt[l4Offset + 13].toInt() and 0xFF
        val dataOffset = ((pkt[l4Offset + 12].toInt() ushr 4) and 0x0F) * 4
        val payloadLen = if (dataOffset >= 20 && l4Offset + dataOffset <= len) {
            len - (l4Offset + dataOffset)
        } else {
            0
        }
        // Raw TCP flow emission is metadata-only (control/state). Direction-aware
        // payload bytes are emitted separately from relay paths (out/in). Keeping
        // payload out here avoids duplicate TCP-DATA events and queue saturation.
        val payloadHex = ""
        val payloadLenForRawEvent = 0
        val tcpState = updateTcpSession(srcIp, sp, dstIp, dp, fl)
        emit("flow", mapOf(
            "proto" to "TCP",
            "srcIp" to srcIp, "srcPort" to sp.toString(),
            "dstIp" to dstIp, "dstPort" to dp.toString(),
            "flags" to buildTcpFlagsStr(fl),
            "sessionState" to tcpState,
            "payloadHex" to payloadHex,
            "payloadLen" to payloadLenForRawEvent.toString(),
            "len"   to len.toString(),
            "ts"    to System.currentTimeMillis().toString(),
        ))
        return tcpState
    }

    private fun handleCaptureTcp(
        pkt: ByteArray,
        len: Int,
        l4Offset: Int,
        srcIp: String,
        dstIp: String,
        tunOut: java.io.FileOutputStream,
        isIpv6: Boolean,
    ) {
        if (l4Offset + 20 > len) return

        val srcPort = ((pkt[l4Offset].toInt() and 0xFF) shl 8) or (pkt[l4Offset + 1].toInt() and 0xFF)
        val dstPort = ((pkt[l4Offset + 2].toInt() and 0xFF) shl 8) or (pkt[l4Offset + 3].toInt() and 0xFF)
        val seqNum = readU32(pkt, l4Offset + 4)
        val ackNum = readU32(pkt, l4Offset + 8)
        val dataOffset = ((pkt[l4Offset + 12].toInt() ushr 4) and 0x0F) * 4
        if (dataOffset < 20 || l4Offset + dataOffset > len) {
            emitTcpFlow(pkt, len, l4Offset, srcIp, dstIp)
            return
        }

        val flags = pkt[l4Offset + 13].toInt() and 0xFF
        val syn = flags and 0x02 != 0
        val ack = flags and 0x10 != 0
        val fin = flags and 0x01 != 0
        val rst = flags and 0x04 != 0

        val payloadOffset = l4Offset + dataOffset
        val payloadLen = len - payloadOffset
        val tcpState = emitTcpFlow(pkt, len, l4Offset, srcIp, dstIp)
        val key = "$srcIp:$srcPort->$dstIp:$dstPort"
        val existingRelay = tcpRelays[key]
        val relay = existingRelay ?: if (syn && !ack) {
            ensureTcpRelay(key, srcIp, srcPort, dstIp, dstPort, isIpv6, tunOut)
        } else {
            null
        }

        if (relay == null) {
            if (rst || fin) {
                tcpSessions.remove(key)
            }
            return
        }

        relay.lastSeenMs = System.currentTimeMillis()
        relay.lastClientActivityMs = relay.lastSeenMs

        if (syn && !ack) {
            if (relay.clientNextSeq == 0L) {
                relay.clientNextSeq = (seqNum + 1L) and 0xFFFFFFFFL
                val serverIsn = Random.nextInt(1, Int.MAX_VALUE).toLong() and 0xFFFFFFFFL
                relay.serverNextSeq = (serverIsn + 1L) and 0xFFFFFFFFL
                sendTcpPacketToTun(
                    tunOut = tunOut,
                    isIpv6 = relay.isIpv6,
                    srcIp = relay.dstIp,
                    dstIp = relay.srcIp,
                    srcPort = relay.dstPort,
                    dstPort = relay.srcPort,
                    seq = serverIsn,
                    ack = relay.clientNextSeq,
                    flags = 0x12, // SYN + ACK
                    payload = ByteArray(0),
                )
            }
        }

        if (ack && !relay.handshaked && relay.serverNextSeq != 0L && ackNum == relay.serverNextSeq) {
            relay.handshaked = true
        }

        if (payloadLen > 0) {
            if (!relay.connected) {
                tcpRelayPayloadBeforeConnect.incrementAndGet()
            } else {
                try {
                    relay.socket.getOutputStream().write(pkt, payloadOffset, payloadLen)
                    relay.bytesUp.addAndGet(payloadLen.toLong())
                    tcpRelayDataOutEvents.incrementAndGet()
                    tcpRelayDataOutBytes.addAndGet(payloadLen.toLong())
                    relay.pendingUp.addAndGet(payloadLen.toLong())
                    relay.lastSeenMs = System.currentTimeMillis()
                    relay.clientNextSeq = (seqNum + payloadLen.toLong()) and 0xFFFFFFFFL
                    emit("flow", mapOf(
                        "proto" to "TCP",
                        "srcIp" to srcIp,
                        "srcPort" to srcPort.toString(),
                        "dstIp" to dstIp,
                        "dstPort" to dstPort.toString(),
                        "direction" to "out",
                        "sessionState" to tcpState,
                        "payloadHex" to toHexLimited(pkt, payloadOffset, payloadLen),
                        "payloadLen" to payloadLen.toString(),
                        "len" to payloadLen.toString(),
                        "ts" to System.currentTimeMillis().toString(),
                    ))
                    sendTcpPacketToTun(
                        tunOut = tunOut,
                        isIpv6 = relay.isIpv6,
                        srcIp = relay.dstIp,
                        dstIp = relay.srcIp,
                        srcPort = relay.dstPort,
                        dstPort = relay.srcPort,
                        seq = relay.serverNextSeq,
                        ack = relay.clientNextSeq,
                        flags = 0x10, // ACK
                        payload = ByteArray(0),
                    )
                    maybeEmitRelayMetrics(relay)
                } catch (_: Exception) {
                    emit("flow", mapOf(
                        "proto" to "TCP",
                        "srcIp" to srcIp,
                        "srcPort" to srcPort.toString(),
                        "dstIp" to dstIp,
                        "dstPort" to dstPort.toString(),
                        "direction" to "out",
                        "sessionState" to "RELAY_ERROR",
                        "error" to "socket_write_failed",
                        "payloadHex" to toHexLimited(pkt, payloadOffset, payloadLen),
                        "payloadLen" to payloadLen.toString(),
                        "len" to payloadLen.toString(),
                        "ts" to System.currentTimeMillis().toString(),
                    ))
                    closeTcpRelay(key)
                }
            }
        }

        if (fin) {
            relay.sawClientFin = true
            relay.clientNextSeq = (seqNum + 1L) and 0xFFFFFFFFL
            sendTcpPacketToTun(
                tunOut = tunOut,
                isIpv6 = relay.isIpv6,
                srcIp = relay.dstIp,
                dstIp = relay.srcIp,
                srcPort = relay.dstPort,
                dstPort = relay.srcPort,
                seq = relay.serverNextSeq,
                ack = relay.clientNextSeq,
                flags = 0x10,
                payload = ByteArray(0),
            )
        }

        if (rst) {
            relay.sawClientFin = true
            relay.sawServerFin = true
        }

        if ((relay.sawClientFin && relay.sawServerFin) || rst) {
            closeTcpRelay(key)
        }
    }

    private fun ensureTcpRelay(
        key: String,
        srcIp: String,
        srcPort: Int,
        dstIp: String,
        dstPort: Int,
        isIpv6: Boolean,
        tunOut: java.io.FileOutputStream,
    ): TcpRelaySession? {
        tcpRelays[key]?.let { return it }
        cleanupTcpRelays()
        if (tcpRelays.size >= MAX_TCP_RELAYS) {
            emit("flow", mapOf(
                "proto" to "TCP",
                "srcIp" to srcIp,
                "srcPort" to srcPort.toString(),
                "dstIp" to dstIp,
                "dstPort" to dstPort.toString(),
                "direction" to "out",
                "sessionState" to "RELAY_LIMIT",
                "error" to "max_relays_reached",
                "len" to "0",
                "ts" to System.currentTimeMillis().toString(),
            ))
            return null
        }
        val socket = Socket()
        val candidate = TcpRelaySession(
            key = key,
            srcIp = srcIp,
            srcPort = srcPort,
            dstIp = dstIp,
            dstPort = dstPort,
            socket = socket,
            isIpv6 = isIpv6,
        )
        val existing = tcpRelays.putIfAbsent(key, candidate)
        if (existing != null) {
            try { socket.close() } catch (_: Exception) {}
            return existing
        }

        tcpRelayExec.submit {
            try {
                protect(socket)
                socket.connect(InetSocketAddress(dstIp, dstPort), 1_500)
                socket.soTimeout = 3_000
                candidate.connected = true
                candidate.connectedAtMs = System.currentTimeMillis()
                candidate.lastSeenMs = System.currentTimeMillis()
                candidate.lastServerActivityMs = candidate.lastSeenMs

                emit("flow", mapOf(
                    "proto" to "TCP",
                    "srcIp" to srcIp,
                    "srcPort" to srcPort.toString(),
                    "dstIp" to dstIp,
                    "dstPort" to dstPort.toString(),
                    "direction" to "out",
                    "sessionState" to "RELAY_CONNECTED",
                    "payloadLen" to "0",
                    "len" to "0",
                    "ts" to System.currentTimeMillis().toString(),
                ))

                // Emit a mirrored inbound control event so the UI also shows
                // remote -> device direction during TCP session establishment.
                emit("flow", mapOf(
                    "proto" to "TCP",
                    "srcIp" to dstIp,
                    "srcPort" to dstPort.toString(),
                    "dstIp" to srcIp,
                    "dstPort" to srcPort.toString(),
                    "direction" to "in",
                    "sessionState" to "ESTABLISHED",
                    "flags" to "SYN ACK",
                    "payloadLen" to "0",
                    "len" to "0",
                    "ts" to System.currentTimeMillis().toString(),
                ))

                val buf = ByteArray(8192)
                while (running.get() && candidate.connected) {
                    val n = try {
                        socket.getInputStream().read(buf)
                    } catch (_: java.net.SocketTimeoutException) {
                        // No inbound bytes in this window: keep relay alive.
                        tcpRelayReadTimeouts.incrementAndGet()
                        continue
                    } catch (_: Exception) {
                        tcpRelayReadErrors.incrementAndGet()
                        -1
                    }
                    if (n < 0) {
                        tcpRelayReadEof.incrementAndGet()
                        break
                    }
                    if (n == 0) continue
                    candidate.bytesDown.addAndGet(n.toLong())
                    tcpRelayDataInEvents.incrementAndGet()
                    tcpRelayDataInBytes.addAndGet(n.toLong())
                    candidate.pendingDown.addAndGet(n.toLong())
                    candidate.lastSeenMs = System.currentTimeMillis()
                    candidate.lastServerActivityMs = candidate.lastSeenMs
                    val payload = buf.copyOf(n)
                    emit("flow", mapOf(
                        "proto" to "TCP",
                        "srcIp" to candidate.dstIp,
                        "srcPort" to candidate.dstPort.toString(),
                        "dstIp" to candidate.srcIp,
                        "dstPort" to candidate.srcPort.toString(),
                        "direction" to "in",
                        "sessionState" to "RELAY_DATA",
                        "payloadHex" to toHexLimited(payload, 0, payload.size),
                        "payloadLen" to n.toString(),
                        "len" to n.toString(),
                        "ts" to System.currentTimeMillis().toString(),
                    ))
                    sendTcpPacketToTun(
                        tunOut = tunOut,
                        isIpv6 = candidate.isIpv6,
                        srcIp = candidate.dstIp,
                        dstIp = candidate.srcIp,
                        srcPort = candidate.dstPort,
                        dstPort = candidate.srcPort,
                        seq = candidate.serverNextSeq,
                        ack = candidate.clientNextSeq,
                        flags = 0x18, // PSH + ACK
                        payload = payload,
                    )
                    candidate.serverNextSeq = (candidate.serverNextSeq + n.toLong()) and 0xFFFFFFFFL
                    maybeEmitRelayMetrics(candidate)
                }

                maybeEmitRelayMetrics(candidate, force = true)

                candidate.sawServerFin = true
                emit("flow", mapOf(
                    "proto" to "TCP",
                    "srcIp" to candidate.dstIp,
                    "srcPort" to candidate.dstPort.toString(),
                    "dstIp" to candidate.srcIp,
                    "dstPort" to candidate.srcPort.toString(),
                    "direction" to "in",
                    "sessionState" to "FIN_WAIT",
                    "flags" to "FIN ACK",
                    "payloadLen" to "0",
                    "len" to "0",
                    "ts" to System.currentTimeMillis().toString(),
                ))
                sendTcpPacketToTun(
                    tunOut = tunOut,
                    isIpv6 = candidate.isIpv6,
                    srcIp = candidate.dstIp,
                    dstIp = candidate.srcIp,
                    srcPort = candidate.dstPort,
                    dstPort = candidate.srcPort,
                    seq = candidate.serverNextSeq,
                    ack = candidate.clientNextSeq,
                    flags = 0x11, // FIN + ACK
                    payload = ByteArray(0),
                )
                candidate.serverNextSeq = (candidate.serverNextSeq + 1L) and 0xFFFFFFFFL
            } catch (_: Exception) {
                tcpRelayConnectErrors.incrementAndGet()
                emit("flow", mapOf(
                    "proto" to "TCP",
                    "srcIp" to srcIp,
                    "srcPort" to srcPort.toString(),
                    "dstIp" to dstIp,
                    "dstPort" to dstPort.toString(),
                    "direction" to "out",
                    "sessionState" to "RELAY_CONNECT_ERROR",
                    "error" to "tcp_connect_failed",
                    "len" to "0",
                    "ts" to System.currentTimeMillis().toString(),
                ))
            } finally {
                closeTcpRelay(key)
            }
        }

        return candidate
    }

    private fun closeTcpRelay(key: String) {
        val relay = tcpRelays.remove(key) ?: return
        relay.connected = false
        maybeEmitRelayMetrics(relay, force = true)
        tcpSessions.remove(key)
        try { relay.socket.close() } catch (_: Exception) {}
    }

    private fun closeAllTcpRelays() {
        val keys = tcpRelays.keys.toList()
        for (k in keys) closeTcpRelay(k)
    }

    private fun cleanupTcpRelays(nowMs: Long = System.currentTimeMillis()) {
        val idleCutoff = nowMs - TCP_RELAY_IDLE_TIMEOUT_MS
        val stale = tcpRelays.entries
            .filter { (_, relay) ->
                when {
                    !relay.connected -> nowMs - relay.createdAtMs > TCP_CONNECT_TIMEOUT_MS
                    !relay.handshaked -> nowMs - relay.connectedAtMs > TCP_HANDSHAKE_TIMEOUT_MS
                    relay.sawClientFin || relay.sawServerFin -> nowMs - relay.lastSeenMs > TCP_HALF_CLOSE_TIMEOUT_MS
                    else -> relay.lastSeenMs < idleCutoff
                }
            }
            .map { it.key }
        for (key in stale) closeTcpRelay(key)

        val overflow = tcpRelays.size - MAX_TCP_RELAYS
        if (overflow > 0) {
            val oldKeys = tcpRelays.entries
                .sortedBy { it.value.lastSeenMs }
                .take(overflow)
                .map { it.key }
            for (key in oldKeys) closeTcpRelay(key)
        }

        // Purge stale UDP throttle entries (older than 4× window)
        val udpCutoff = nowMs - UDP_FLOW_EMIT_THROTTLE_MS * 4
        udpFlowLastEmit.entries.removeIf { it.value < udpCutoff }
    }

    private fun maybeEmitRelayMetrics(relay: TcpRelaySession, force: Boolean = false) {
        val now = System.currentTimeMillis()
        val last = relay.lastMetricsEmitMs.get()
        if (!force && now - last < TCP_METRICS_EMIT_INTERVAL_MS) return
        if (!relay.lastMetricsEmitMs.compareAndSet(last, now) && !force) return

        val up = relay.pendingUp.getAndSet(0)
        val down = relay.pendingDown.getAndSet(0)
        if (!force && up == 0L && down == 0L) return

        emit("flow", mapOf(
            "proto" to "TCP",
            "srcIp" to relay.srcIp,
            "srcPort" to relay.srcPort.toString(),
            "dstIp" to relay.dstIp,
            "dstPort" to relay.dstPort.toString(),
            "direction" to "agg",
            "sessionState" to "RELAY_METRICS",
            "upBytes" to up.toString(),
            "downBytes" to down.toString(),
            "len" to (up + down).toString(),
            "ts" to now.toString(),
        ))
    }

    private fun sendTcpPacketToTun(
        tunOut: java.io.FileOutputStream,
        isIpv6: Boolean,
        srcIp: String,
        dstIp: String,
        srcPort: Int,
        dstPort: Int,
        seq: Long,
        ack: Long,
        flags: Int,
        payload: ByteArray,
    ) {
        val packet = buildTcpIpPacket(
            srcIpStr = srcIp,
            dstIpStr = dstIp,
            srcPort = srcPort,
            dstPort = dstPort,
            seq = seq,
            ack = ack,
            flags = flags,
            payload = payload,
            forceIpv6 = isIpv6,
        )
        synchronized(tunOutLock) { tunOut.write(packet) }
    }

    private fun handleCaptureUdp(
        pkt: ByteArray, len: Int, l4Offset: Int,
        srcIp: String, dstIp: String,
        tunOut: java.io.FileOutputStream,
    ) {
        if (l4Offset + 8 > len) return
        val sp     = ((pkt[l4Offset].toInt()     and 0xFF) shl 8) or (pkt[l4Offset + 1].toInt() and 0xFF)
        val dp     = ((pkt[l4Offset + 2].toInt() and 0xFF) shl 8) or (pkt[l4Offset + 3].toInt() and 0xFF)
        val payOff = l4Offset + 8
        val payLen = len - payOff
        if (payLen <= 0) return
        if (dp == 53) {
            forwardDnsQuery(pkt, payOff, payLen, srcIp, sp, dstIp, tunOut)
        } else {
            forwardGenericUdp(pkt, payOff, payLen, srcIp, sp, dstIp, dp, tunOut)
        }
    }

    private fun forwardGenericUdp(
        pkt: ByteArray,
        payOff: Int,
        payLen: Int,
        srcIp: String,
        srcPort: Int,
        dstIp: String,
        dstPort: Int,
        tunOut: java.io.FileOutputStream,
    ) {
        val payload = pkt.copyOfRange(payOff, payOff + payLen)
        val startMs = System.currentTimeMillis()
        val udpKey = "$srcIp:$srcPort->$dstIp:$dstPort"
        val lastEmit = udpFlowLastEmit[udpKey] ?: 0L
        val shouldEmit = (startMs - lastEmit) >= UDP_FLOW_EMIT_THROTTLE_MS
        if (shouldEmit) udpFlowLastEmit[udpKey] = startMs
        try {
            DatagramSocket().use { sock ->
                protect(sock)
                sock.soTimeout = 2_000
                sock.send(
                    DatagramPacket(
                        payload,
                        payload.size,
                        InetAddress.getByName(dstIp),
                        dstPort,
                    )
                )

                if (shouldEmit) {
                    emit("flow", mapOf(
                        "proto"   to "UDP",
                        "srcIp"   to srcIp,
                        "srcPort" to srcPort.toString(),
                        "dstIp"   to dstIp,
                        "dstPort" to dstPort.toString(),
                        "direction" to "out",
                        "payloadHex" to toHexLimited(payload, 0, payload.size),
                        "payloadLen" to payload.size.toString(),
                        "len"     to payload.size.toString(),
                        "ts"      to startMs.toString(),
                    ))
                }

                val rbuf = ByteArray(8192)
                val rpkt = DatagramPacket(rbuf, rbuf.size)
                sock.receive(rpkt)
                val resp = rbuf.copyOf(rpkt.length)

                val backPacket = buildUdpIpPacket(
                    srcIpStr = rpkt.address.hostAddress ?: dstIp,
                    dstIpStr = srcIp,
                    srcPort = rpkt.port,
                    dstPort = srcPort,
                    payload = resp,
                )
                synchronized(tunOutLock) { tunOut.write(backPacket) }
                if (shouldEmit) {
                    emit("flow", mapOf(
                        "proto"   to "UDP",
                        "srcIp"   to (rpkt.address.hostAddress ?: dstIp),
                        "srcPort" to rpkt.port.toString(),
                        "dstIp"   to srcIp,
                        "dstPort" to srcPort.toString(),
                        "direction" to "in",
                        "payloadHex" to toHexLimited(resp, 0, resp.size),
                        "payloadLen" to resp.size.toString(),
                        "len"     to resp.size.toString(),
                        "ts"      to System.currentTimeMillis().toString(),
                    ))
                }
            }
        } catch (_: Exception) {
            // Emit error only once per throttle window to avoid flooding
            if (shouldEmit) {
                emit("flow", mapOf(
                    "proto"   to "UDP",
                    "srcIp"   to srcIp,
                    "srcPort" to srcPort.toString(),
                    "dstIp"   to dstIp,
                    "dstPort" to dstPort.toString(),
                    "direction" to "out",
                    "error"   to "timeout_or_send_error",
                    "payloadHex" to toHexLimited(payload, 0, payload.size),
                    "payloadLen" to payload.size.toString(),
                    "len"     to payload.size.toString(),
                    "ts"      to startMs.toString(),
                ))
            }
        }
    }

    private fun updateTcpSession(
        srcIp: String,
        srcPort: Int,
        dstIp: String,
        dstPort: Int,
        flags: Int,
    ): String {
        val key = "$srcIp:$srcPort->$dstIp:$dstPort"
        val now = System.currentTimeMillis()

        val syn = flags and 0x02 != 0
        val ack = flags and 0x10 != 0
        val fin = flags and 0x01 != 0
        val rst = flags and 0x04 != 0

        val state = when {
            rst -> "RST"
            fin -> "FIN_WAIT"
            syn && !ack -> "SYN_SENT"
            syn && ack -> "SYN_ACK"
            ack -> "ESTABLISHED"
            else -> "UNKNOWN"
        }

        val session = tcpSessions[key]
        var changed = false
        if (session == null) {
            tcpSessions[key] = TcpSessionMeta(state, now, srcIp, srcPort, dstIp, dstPort)
            changed = true
        } else {
            if (session.state != state) {
                changed = true
            }
            session.state = state
            session.lastSeenMs = now
        }

        if (rst || fin) {
            tcpSessions.remove(key)
        }

        if (tcpSessions.size > 2000) {
            val toRemove = tcpSessions.entries
                .sortedBy { it.value.lastSeenMs }
                .take(tcpSessions.size - 1800)
                .map { it.key }
            toRemove.forEach { tcpSessions.remove(it) }
        }

        if (changed) {
            emit("tcp_session", mapOf(
                "id" to key,
                "state" to state,
                "srcIp" to srcIp,
                "srcPort" to srcPort.toString(),
                "dstIp" to dstIp,
                "dstPort" to dstPort.toString(),
                "ts" to now.toString(),
            ))
        }

        return state
    }

    /**
     * Forwards a DNS/UDP query to the real [dnsServer] via a [protect]ed socket,
     * then writes the response back into the TUN so the originating app gets
     * its reply.  Emits a structured "dns" event regardless of success/failure.
     */
    private fun forwardDnsQuery(
        pkt: ByteArray, payOff: Int, payLen: Int,
        srcIp: String, srcPort: Int, dnsServer: String,
        tunOut: java.io.FileOutputStream,
    ) {
        val dnsBytes = pkt.copyOfRange(payOff, payOff + payLen)
        val domain   = captureExtractDnsDomain(dnsBytes) ?: "<unknown>"
        val qtype    = captureExtractDnsQueryType(dnsBytes)
        val startMs  = System.currentTimeMillis()
        try {
            val sock = java.net.DatagramSocket()
            protect(sock)
            sock.soTimeout = 4_000
            sock.send(java.net.DatagramPacket(
                dnsBytes, dnsBytes.size,
                java.net.InetAddress.getByName(dnsServer), 53))
            val rbuf = ByteArray(4_096)
            val rpkt = java.net.DatagramPacket(rbuf, rbuf.size)
            sock.receive(rpkt)
            sock.close()
            val resp    = rbuf.copyOf(rpkt.length)
            val answers = captureExtractDnsAnswers(resp)
            emit("dns", mapOf(
                "domain"    to domain,
                "qtype"     to qtype,
                "answers"   to answers,
                "server"    to dnsServer,
                "queryHex"  to toHexLimited(dnsBytes, 0, dnsBytes.size),
                "answerHex" to toHexLimited(resp, 0, resp.size),
                "latencyMs" to (System.currentTimeMillis() - startMs).toString(),
                "ts"        to startMs.toString(),
            ))
            val responseIpPkt = buildUdpIpPacket(dnsServer, srcIp, 53, srcPort, resp)
            synchronized(tunOutLock) { tunOut.write(responseIpPkt) }
        } catch (_: Exception) {
            emit("dns", mapOf(
                "domain"    to domain,
                "qtype"     to qtype,
                "answers"   to "",
                "server"    to dnsServer,
                "queryHex"  to toHexLimited(dnsBytes, 0, dnsBytes.size),
                "answerHex" to "",
                "latencyMs" to "-1",
                "ts"        to startMs.toString(),
            ))
        }
    }

    private fun toHexLimited(data: ByteArray, offset: Int, length: Int): String {
        if (length <= 0 || offset < 0 || offset >= data.size) return ""
        val safeLen = minOf(length, data.size - offset, MAX_EVENT_HEX_BYTES)
        val out = StringBuilder(safeLen * 2)
        for (i in 0 until safeLen) {
            val v = data[offset + i].toInt() and 0xFF
            out.append("0123456789abcdef"[v ushr 4])
            out.append("0123456789abcdef"[v and 0x0F])
        }
        return out.toString()
    }

    /** Extracts the QNAME from the first DNS question section. */
    private fun captureExtractDnsDomain(dns: ByteArray): String? {
        if (dns.size < 13) return null
        var pos = 12
        val labels = mutableListOf<String>()
        while (pos < dns.size) {
            val len = dns[pos].toInt() and 0xFF
            if (len == 0) break
            if (len and 0xC0 == 0xC0) break  // compression pointer in query — bail
            pos++
            if (pos + len > dns.size) return null
            labels.add(String(dns, pos, len, Charsets.UTF_8))
            pos += len
        }
        return labels.ifEmpty { return null }.joinToString(".")
    }

    /** Returns the QTYPE string for the first DNS question. */
    private fun captureExtractDnsQueryType(dns: ByteArray): String {
        var pos = 12
        while (pos < dns.size) {
            val len = dns[pos].toInt() and 0xFF
            if (len == 0) { pos++; break }
            if (len and 0xC0 == 0xC0) { pos += 2; break }
            pos += len + 1
        }
        if (pos + 2 > dns.size) return "?"
        return when (((dns[pos].toInt() and 0xFF) shl 8) or (dns[pos + 1].toInt() and 0xFF)) {
            1   -> "A"; 28  -> "AAAA"; 5   -> "CNAME"; 15  -> "MX"
            16  -> "TXT"; 2 -> "NS"; 12 -> "PTR"; 33 -> "SRV"; 255 -> "ANY"
            else -> "?"
        }
    }

    /**
     * Extracts A / AAAA / CNAME records from a DNS response.
     * Returns them as a comma-separated string (e.g. "1.2.3.4,→alias.example.com").
     */
    private fun captureExtractDnsAnswers(dns: ByteArray): String {
        if (dns.size < 12) return ""
        val qdCount = ((dns[4].toInt() and 0xFF) shl 8) or (dns[5].toInt() and 0xFF)
        val anCount = ((dns[6].toInt() and 0xFF) shl 8) or (dns[7].toInt() and 0xFF)
        if (anCount == 0) return ""

        var pos = 12
        // Skip question section.
        repeat(qdCount) {
            val (_, end) = readDnsName(dns, dns.size, pos)
            pos = end + 4  // QTYPE(2) + QCLASS(2)
        }
        val results = mutableListOf<String>()
        repeat(anCount) {
            if (pos >= dns.size) return@repeat
            val (_, nameEnd) = readDnsName(dns, dns.size, pos)
            pos = nameEnd
            if (pos + 10 > dns.size) return@repeat
            val rtype = ((dns[pos].toInt() and 0xFF) shl 8) or (dns[pos + 1].toInt() and 0xFF)
            pos += 8  // type(2)+class(2)+ttl(4)
            val rdlen = ((dns[pos].toInt() and 0xFF) shl 8) or (dns[pos + 1].toInt() and 0xFF)
            pos += 2
            if (pos + rdlen > dns.size) { pos += rdlen; return@repeat }
            when (rtype) {
                1  -> if (rdlen == 4) results.add(
                    "${dns[pos].toInt() and 0xFF}.${dns[pos+1].toInt() and 0xFF}" +
                    ".${dns[pos+2].toInt() and 0xFF}.${dns[pos+3].toInt() and 0xFF}")
                28 -> if (rdlen == 16) results.add(
                    (0 until 8).joinToString(":") {
                        String.format("%x",
                            ((dns[pos + it * 2].toInt() and 0xFF) shl 8) or
                            (dns[pos + it * 2 + 1].toInt() and 0xFF))
                    })
                5  -> { val (cn, _) = readDnsName(dns, dns.size, pos); results.add("→$cn") }
            }
            pos += rdlen
        }
        return results.joinToString(",")
    }

    /**
     * Builds a raw UDP packet (IPv4 or IPv6) for writing back into the TUN.
     */
    private fun buildUdpIpPacket(
        srcIpStr: String, dstIpStr: String,
        srcPort: Int, dstPort: Int,
        payload: ByteArray,
    ): ByteArray {
        val srcAddr = java.net.InetAddress.getByName(srcIpStr)
        val dstAddr = java.net.InetAddress.getByName(dstIpStr)
        val srcIp = srcAddr.address
        val dstIp = dstAddr.address
        return if (srcIp.size == 4 && dstIp.size == 4) {
            buildUdpIpv4Packet(srcIp, dstIp, srcPort, dstPort, payload)
        } else if (srcIp.size == 16 && dstIp.size == 16) {
            buildUdpIpv6Packet(srcIp, dstIp, srcPort, dstPort, payload)
        } else {
            throw IllegalArgumentException("IP family mismatch: $srcIpStr -> $dstIpStr")
        }
    }

    private fun buildUdpIpv4Packet(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray,
    ): ByteArray {
        val udpLen = 8 + payload.size
        val ipLen  = 20 + udpLen
        val p      = ByteArray(ipLen)
        // IPv4 header (20 bytes)
        p[0]  = 0x45.toByte()                              // Version=4, IHL=5
        p[2]  = (ipLen ushr 8).toByte(); p[3] = ipLen.toByte()
        p[8]  = 64; p[9] = 17                              // TTL=64, Protocol=UDP
        System.arraycopy(srcIp, 0, p, 12, 4)
        System.arraycopy(dstIp, 0, p, 16, 4)
        val ipChk = ipv4Checksum(p, 0, 20)
        p[10] = (ipChk ushr 8).toByte(); p[11] = ipChk.toByte()
        // UDP header (8 bytes)
        p[20] = (srcPort ushr 8).toByte(); p[21] = srcPort.toByte()
        p[22] = (dstPort ushr 8).toByte(); p[23] = dstPort.toByte()
        p[24] = (udpLen ushr 8).toByte(); p[25] = udpLen.toByte()
        // p[26], p[27] = UDP checksum = 0x0000 (valid, optional for IPv4)
        System.arraycopy(payload, 0, p, 28, payload.size)
        return p
    }

    private fun buildUdpIpv6Packet(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray,
    ): ByteArray {
        val udpLen = 8 + payload.size
        val p = ByteArray(40 + udpLen)
        p[0] = 0x60.toByte() // Version 6
        p[4] = (udpLen ushr 8).toByte()
        p[5] = udpLen.toByte()
        p[6] = 17 // Next header: UDP
        p[7] = 64 // Hop limit
        System.arraycopy(srcIp, 0, p, 8, 16)
        System.arraycopy(dstIp, 0, p, 24, 16)

        val udpOff = 40
        p[udpOff] = (srcPort ushr 8).toByte()
        p[udpOff + 1] = srcPort.toByte()
        p[udpOff + 2] = (dstPort ushr 8).toByte()
        p[udpOff + 3] = dstPort.toByte()
        p[udpOff + 4] = (udpLen ushr 8).toByte()
        p[udpOff + 5] = udpLen.toByte()
        p[udpOff + 6] = 0
        p[udpOff + 7] = 0
        System.arraycopy(payload, 0, p, udpOff + 8, payload.size)

        val pseudo = ByteArray(40 + udpLen + (udpLen % 2))
        System.arraycopy(srcIp, 0, pseudo, 0, 16)
        System.arraycopy(dstIp, 0, pseudo, 16, 16)
        pseudo[32] = (udpLen ushr 24).toByte()
        pseudo[33] = (udpLen ushr 16).toByte()
        pseudo[34] = (udpLen ushr 8).toByte()
        pseudo[35] = udpLen.toByte()
        pseudo[39] = 17
        System.arraycopy(p, udpOff, pseudo, 40, udpLen)

        val csum = internetChecksum(pseudo, 0, pseudo.size).let { if (it == 0) 0xFFFF else it }
        p[udpOff + 6] = (csum ushr 8).toByte()
        p[udpOff + 7] = csum.toByte()
        return p
    }

    private fun buildTcpIpPacket(
        srcIpStr: String,
        dstIpStr: String,
        srcPort: Int,
        dstPort: Int,
        seq: Long,
        ack: Long,
        flags: Int,
        payload: ByteArray,
        forceIpv6: Boolean,
    ): ByteArray {
        val srcAddr = InetAddress.getByName(srcIpStr).address
        val dstAddr = InetAddress.getByName(dstIpStr).address
        return if (forceIpv6 || (srcAddr.size == 16 && dstAddr.size == 16)) {
            buildTcpIpv6Packet(srcAddr, dstAddr, srcPort, dstPort, seq, ack, flags, payload)
        } else {
            buildTcpIpv4Packet(srcAddr, dstAddr, srcPort, dstPort, seq, ack, flags, payload)
        }
    }

    private fun buildTcpIpv4Packet(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        seq: Long,
        ack: Long,
        flags: Int,
        payload: ByteArray,
    ): ByteArray {
        val tcpLen = 20 + payload.size
        val ipLen = 20 + tcpLen
        val p = ByteArray(ipLen)
        p[0] = 0x45.toByte()
        p[2] = (ipLen ushr 8).toByte(); p[3] = ipLen.toByte()
        p[8] = 64
        p[9] = 6
        System.arraycopy(srcIp, 0, p, 12, 4)
        System.arraycopy(dstIp, 0, p, 16, 4)

        val tcpOff = 20
        writeU16(p, tcpOff, srcPort)
        writeU16(p, tcpOff + 2, dstPort)
        writeU32(p, tcpOff + 4, seq)
        writeU32(p, tcpOff + 8, ack)
        p[tcpOff + 12] = (5 shl 4).toByte()
        p[tcpOff + 13] = (flags and 0xFF).toByte()
        writeU16(p, tcpOff + 14, 65535)
        writeU16(p, tcpOff + 16, 0)
        writeU16(p, tcpOff + 18, 0)
        System.arraycopy(payload, 0, p, tcpOff + 20, payload.size)

        val pseudo = ByteArray(12 + tcpLen + (tcpLen % 2))
        System.arraycopy(srcIp, 0, pseudo, 0, 4)
        System.arraycopy(dstIp, 0, pseudo, 4, 4)
        pseudo[8] = 0
        pseudo[9] = 6
        writeU16(pseudo, 10, tcpLen)
        System.arraycopy(p, tcpOff, pseudo, 12, tcpLen)
        val tcpCsum = internetChecksum(pseudo, 0, pseudo.size)
        writeU16(p, tcpOff + 16, if (tcpCsum == 0) 0xFFFF else tcpCsum)

        val ipChk = ipv4Checksum(p, 0, 20)
        writeU16(p, 10, ipChk)
        return p
    }

    private fun buildTcpIpv6Packet(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        seq: Long,
        ack: Long,
        flags: Int,
        payload: ByteArray,
    ): ByteArray {
        val tcpLen = 20 + payload.size
        val p = ByteArray(40 + tcpLen)
        p[0] = 0x60.toByte()
        writeU16(p, 4, tcpLen)
        p[6] = 6
        p[7] = 64
        System.arraycopy(srcIp, 0, p, 8, 16)
        System.arraycopy(dstIp, 0, p, 24, 16)

        val tcpOff = 40
        writeU16(p, tcpOff, srcPort)
        writeU16(p, tcpOff + 2, dstPort)
        writeU32(p, tcpOff + 4, seq)
        writeU32(p, tcpOff + 8, ack)
        p[tcpOff + 12] = (5 shl 4).toByte()
        p[tcpOff + 13] = (flags and 0xFF).toByte()
        writeU16(p, tcpOff + 14, 65535)
        writeU16(p, tcpOff + 16, 0)
        writeU16(p, tcpOff + 18, 0)
        System.arraycopy(payload, 0, p, tcpOff + 20, payload.size)

        val pseudo = ByteArray(40 + tcpLen + (tcpLen % 2))
        System.arraycopy(srcIp, 0, pseudo, 0, 16)
        System.arraycopy(dstIp, 0, pseudo, 16, 16)
        writeU32(pseudo, 32, tcpLen.toLong())
        pseudo[39] = 6
        System.arraycopy(p, tcpOff, pseudo, 40, tcpLen)
        val tcpCsum = internetChecksum(pseudo, 0, pseudo.size)
        writeU16(p, tcpOff + 16, if (tcpCsum == 0) 0xFFFF else tcpCsum)
        return p
    }

    private fun ipv4Checksum(data: ByteArray, offset: Int, length: Int): Int {
        var sum = 0L
        var i   = offset
        while (i < offset + length - 1) {
            sum += ((data[i].toInt() and 0xFF).toLong() shl 8) or
                   (data[i + 1].toInt() and 0xFF).toLong()
            i += 2
        }
        if (length % 2 != 0)
            sum += (data[offset + length - 1].toInt() and 0xFF).toLong() shl 8
        while (sum ushr 16 != 0L) sum = (sum and 0xFFFF) + (sum ushr 16)
        return sum.inv().toInt() and 0xFFFF
    }

    private fun internetChecksum(data: ByteArray, offset: Int, length: Int): Int {
        var sum = 0L
        var i = offset
        val end = offset + length
        while (i + 1 < end) {
            sum += ((data[i].toInt() and 0xFF).toLong() shl 8) or
                (data[i + 1].toInt() and 0xFF).toLong()
            i += 2
        }
        if (i < end) {
            sum += (data[i].toInt() and 0xFF).toLong() shl 8
        }
        while (sum ushr 16 != 0L) sum = (sum and 0xFFFF) + (sum ushr 16)
        return sum.inv().toInt() and 0xFFFF
    }

    private fun writeU16(buf: ByteArray, off: Int, value: Int) {
        buf[off] = ((value ushr 8) and 0xFF).toByte()
        buf[off + 1] = (value and 0xFF).toByte()
    }

    private fun writeU32(buf: ByteArray, off: Int, value: Long) {
        val v = value and 0xFFFFFFFFL
        buf[off] = ((v ushr 24) and 0xFF).toByte()
        buf[off + 1] = ((v ushr 16) and 0xFF).toByte()
        buf[off + 2] = ((v ushr 8) and 0xFF).toByte()
        buf[off + 3] = (v and 0xFF).toByte()
    }

    private fun readU32(buf: ByteArray, off: Int): Long {
        return ((buf[off].toLong() and 0xFF) shl 24) or
            ((buf[off + 1].toLong() and 0xFF) shl 16) or
            ((buf[off + 2].toLong() and 0xFF) shl 8) or
            (buf[off + 3].toLong() and 0xFF)
    }

    private fun formatCaptureIpv4(data: ByteArray, offset: Int): String =
        "${data[offset].toInt() and 0xFF}.${data[offset+1].toInt() and 0xFF}" +
        ".${data[offset+2].toInt() and 0xFF}.${data[offset+3].toInt() and 0xFF}"

    private fun formatCaptureIpv6(data: ByteArray, offset: Int): String {
        if (offset + 16 > data.size) return "::"
        return try {
            InetAddress.getByAddress(data.copyOfRange(offset, offset + 16)).hostAddress
        } catch (_: Exception) {
            "::"
        }
    }

    private fun buildTcpFlagsStr(flags: Int) = buildString {
        if (flags and 0x02 != 0) append("SYN ")
        if (flags and 0x10 != 0) append("ACK ")
        if (flags and 0x01 != 0) append("FIN ")
        if (flags and 0x04 != 0) append("RST ")
        if (flags and 0x08 != 0) append("PSH ")
    }.trim().ifEmpty { "0x${flags.toString(16)}" }

    /** Returns DNS server addresses for the currently active network (IPv4 + IPv6). */
    private fun detectSystemDns(): List<String> {
        val result = mutableListOf<String>()
        try {
            val cm    = getSystemService(android.net.ConnectivityManager::class.java)
            val props = cm.getLinkProperties(cm.activeNetwork ?: return result) ?: return result
            props.dnsServers.forEach {
                it.hostAddress?.let { ip -> result.add(ip) }
            }
        } catch (_: Exception) {}
        return result
    }

    // ──────────────────────────────────────────────────────────────────────────
    private fun emit(type: String, data: Any) {
        if (!running.get() &&
            type != "capture_stopped" &&
            type != "capture_error" &&
            type != "done" &&
            type != "error") {
            return
        }

        // Drop high-frequency telemetry when queue is already backlogged.
        if ((type == "flow" || type == "tcp_session") && eventQueueSize.get() >= MAX_FLOW_QUEUE) {
            droppedFlowEvents.incrementAndGet()
            return
        }

        val payload = mapOf("type" to type, "data" to data)
        eventQueue.add(payload)
        eventQueueSize.incrementAndGet()
        scheduleDrain()
    }

    private fun scheduleDrain() {
        if (drainScheduled.compareAndSet(false, true)) {
            mainHandler.post(drainRunnable)
        }
    }

    private val drainRunnable = object : Runnable {
        override fun run() {
            val sink = eventSink
            if (sink == null) {
                clearEventQueue()
                drainScheduled.set(false)
                return
            }

            val now = System.currentTimeMillis()
            if (now - lastDiagEmitMs >= DIAG_EMIT_INTERVAL_MS) {
                lastDiagEmitMs = now
                sink.success(
                    mapOf(
                        "type" to "diag",
                        "data" to mapOf(
                            "queueSize" to eventQueueSize.get().toString(),
                            "flowDropped" to droppedFlowEvents.get().toString(),
                            "activeRelays" to tcpRelays.size.toString(),
                            "tcpRelayDataInEvents" to tcpRelayDataInEvents.get().toString(),
                            "tcpRelayDataOutEvents" to tcpRelayDataOutEvents.get().toString(),
                            "tcpRelayDataInBytes" to tcpRelayDataInBytes.get().toString(),
                            "tcpRelayDataOutBytes" to tcpRelayDataOutBytes.get().toString(),
                            "tcpRelayReadTimeouts" to tcpRelayReadTimeouts.get().toString(),
                            "tcpRelayReadEof" to tcpRelayReadEof.get().toString(),
                            "tcpRelayReadErrors" to tcpRelayReadErrors.get().toString(),
                            "tcpRelayPayloadBeforeConnect" to tcpRelayPayloadBeforeConnect.get().toString(),
                            "tcpRelayConnectErrors" to tcpRelayConnectErrors.get().toString(),
                            "running" to running.get().toString(),
                            "sessionId" to activeSessionId.toString(),
                            "mode" to activeMode,
                            "tunActive" to (tun != null).toString(),
                        ),
                    ),
                )
            }

            var sent = 0
            while (sent < MAX_EVENTS_PER_DRAIN) {
                val evt = eventQueue.poll() ?: break
                eventQueueSize.decrementAndGet()
                sink.success(evt)
                sent++
            }

            if (eventQueue.isEmpty()) {
                drainScheduled.set(false)
                // Lost race: new events arrived after we checked empty.
                if (eventQueue.isNotEmpty() && drainScheduled.compareAndSet(false, true)) {
                    mainHandler.post(this)
                }
            } else {
                // Yield to avoid starving UI and keep queue moving.
                mainHandler.postDelayed(this, 8)
            }
        }
    }

    private fun clearEventQueue() {
        eventQueue.clear()
        eventQueueSize.set(0)
    }

    private fun beginNewSession(mode: String): Long {
        val newSessionId = sessionCounter.incrementAndGet()
        activeSessionId = newSessionId
        activeMode = mode

        // Force previous workers to observe shutdown quickly.
        running.set(false)
        closeAllTcpRelays()
        tcpSessions.clear()
        udpFlowLastEmit.clear()
        mainHandler.removeCallbacks(drainRunnable)
        drainScheduled.set(false)
        clearEventQueue()
        droppedFlowEvents.set(0)
        tcpRelayDataInEvents.set(0)
        tcpRelayDataOutEvents.set(0)
        tcpRelayDataInBytes.set(0)
        tcpRelayDataOutBytes.set(0)
        tcpRelayReadTimeouts.set(0)
        tcpRelayReadEof.set(0)
        tcpRelayReadErrors.set(0)
        tcpRelayPayloadBeforeConnect.set(0)
        tcpRelayConnectErrors.set(0)
        lastDiagEmitMs = 0L
        try { tun?.close() } catch (_: Exception) {}
        tun = null

        return newSessionId
    }

    private fun isSessionActive(sessionId: Long): Boolean = activeSessionId == sessionId

    private fun teardown(sessionId: Long, force: Boolean = false) {
        if (!force && !isSessionActive(sessionId)) return
        running.set(false)
        closeAllTcpRelays()
        tcpSessions.clear()
        udpFlowLastEmit.clear()
        mainHandler.removeCallbacks(drainRunnable)
        drainScheduled.set(false)
        clearEventQueue()
        droppedFlowEvents.set(0)
        lastDiagEmitMs = 0L
        try { tun?.close() } catch (_: Exception) {}
        tun = null
        if (force || activeSessionId == sessionId) {
            activeSessionId = 0L
            activeMode = "idle"
        }
        stopSelf()
    }
}
