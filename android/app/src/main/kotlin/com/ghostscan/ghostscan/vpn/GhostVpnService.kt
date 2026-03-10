package com.ghostscan.ghostscan.vpn

import android.content.Intent
import android.net.VpnService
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
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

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

        private const val DISCOVERY_TIMEOUT_MS = 5_000L
        private const val NETBIOS_PER_IP_MS    = 1_000
        private const val TUN_MTU              = 1_500

        private val MDNS_SERVICES = listOf(
            "_googlecast._tcp.local",       // Chromecast / Google Home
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
            "_device-info._udp.local",      // Apple device-info
            "_services._dns-sd._udp.local", // DNS-SD service enumeration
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

    // ─────────────────────────────────────────────────────────── lifecycle ──

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP || intent == null) {
            teardown()
            return START_NOT_STICKY
        }

        val subnet   = intent.getStringExtra(EXTRA_SUBNET) ?: autoDetectSubnet()
        val aliveIps = intent.getStringArrayListExtra(EXTRA_ALIVE_IPS)?.toList()
                       ?: emptyList()

        Thread({ runScan(subnet, aliveIps) }, "GhostVpnWorker").apply {
            isDaemon = true
            start()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        teardown()
        super.onDestroy()
    }

    // ─────────────────────────────────────────────────────────── scan flow ──

    private fun runScan(subnet: String, aliveIps: List<String>) {
        try {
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
                emit("error", mapOf("message" to "TUN establish failed"))
                return
            }
            running.set(true)

            // ── 2. ARP table read (best-effort) ───────────────────────────
            val arpMacs = readArpFromServiceContext(aliveIps)
            if (arpMacs.isNotEmpty()) {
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

            if (ssdpResults.isNotEmpty())    emit("ssdp",    ssdpResults)
            if (netbiosResults.isNotEmpty()) emit("netbios", netbiosResults)
            if (mdnsResults.isNotEmpty())    emit("mdns",    mdnsResults)

        } catch (e: Exception) {
            emit("error", mapOf("message" to (e.message ?: "unknown error")))
        } finally {
            emit("done", emptyMap<String, String>())
            teardown()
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

        // Method A: /proc/net/arp file
        try {
            java.io.File("/proc/net/arp").readLines().drop(1).forEach { line ->
                val cols = line.trim().split(Regex("\\s+"))
                if (cols.size >= 4) {
                    val ip  = cols[0]
                    val mac = cols[3]
                    if (isValidMac(mac) && (targetIps.isEmpty() || ip in targetIps))
                        result[ip] = mac
                }
            }
        } catch (_: Exception) {}

        // Method B: `ip neigh show`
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
                    val sock = DatagramSocket()
                    protect(sock)
                    sock.soTimeout = NETBIOS_PER_IP_MS
                    sock.send(DatagramPacket(query, query.size, InetAddress.getByName(ip), 137))
                    val buf = ByteArray(1_024)
                    val pkt = DatagramPacket(buf, buf.size)
                    sock.receive(pkt)
                    sock.close()
                    parseNetBiosResponse(pkt.data, pkt.length)?.let { name ->
                        // Follow up with SMB probe to retrieve the Windows OS version string.
                        val os = probeSmb(ip)
                        result[ip] = if (os != null) "$name\n$os" else name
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
        try {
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
                        if (filterIps.isNotEmpty() && ip !in filterIps) continue
                        if (ip in result) continue
                        val info = parseMdnsResponse(pkt.data, pkt.length) ?: continue
                        result[ip] = info
                    } catch (_: java.net.SocketTimeoutException) {}
                }
                try { @Suppress("DEPRECATION") socket.leaveGroup(group) } catch (_: Exception) {}
            }
        } catch (_: Exception) {}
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
        val arCount = ((data[10].toInt() and 0xFF) shl 8) or (data[11].toInt() and 0xFF)
        var pos = 12
        repeat(qdCount) { if (pos < len) { pos = skipDnsName(data, len, pos); pos += 4 } }
        var friendly: String? = null
        var service:  String? = null
        repeat(anCount + arCount) {
            if (pos >= len) return@repeat
            val (rrName, nameEnd) = readDnsName(data, len, pos)
            if (nameEnd + 10 > len) { pos = len; return@repeat }
            val rrType  = ((data[nameEnd].toInt() and 0xFF) shl 8) or (data[nameEnd + 1].toInt() and 0xFF)
            val rdLen   = ((data[nameEnd + 8].toInt() and 0xFF) shl 8) or (data[nameEnd + 9].toInt() and 0xFF)
            val rdStart = nameEnd + 10
            pos = rdStart + rdLen
            if (pos > len) return@repeat
            when (rrType) {
                12 -> { // PTR: rrName="_airplay._tcp.local", RDATA="iPhone._airplay._tcp.local"
                    if (friendly != null) return@repeat
                    val (target, _) = readDnsName(data, len, rdStart)
                    val first = target.split(".").firstOrNull() ?: return@repeat
                    if (first.isBlank() || first.startsWith("_")) return@repeat
                    friendly = first
                    service  = rrName.split(".").firstOrNull()?.removePrefix("_")?.ifBlank { null }
                }
                1  -> { // A record: rrName is hostname like "device.local"
                    if (friendly == null) {
                        val host = rrName.split(".").firstOrNull() ?: return@repeat
                        if (host.isNotBlank() && !host.startsWith("_"))
                            friendly = host.replace("-", " ")
                    }
                }
            }
        }
        friendly?.let { name -> service?.let { svc -> "$name [$svc]" } ?: name }
        } catch (_: Exception) { null }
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
    private fun emit(type: String, data: Any) {
        val sink    = eventSink ?: return
        val payload = mapOf("type" to type, "data" to data)
        android.os.Handler(android.os.Looper.getMainLooper()).post {
            sink.success(payload)
        }
    }

    private fun teardown() {
        running.set(false)
        try { tun?.close() } catch (_: Exception) {}
        tun = null
        stopSelf()
    }
}
