package com.ghostscan.ghostscan

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.net.NetworkInterface
import com.ghostscan.ghostscan.vpn.GhostVpnService

class MainActivity : FlutterActivity() {

    companion object {
        private const val ARP_CHANNEL      = "com.ghostscan/arp"
        private const val VPN_CHANNEL      = "com.ghostscan/vpn"
        private const val VPN_EVT_CHANNEL  = "com.ghostscan/vpn_results"
        private const val SETTINGS_CHANNEL = "com.ghostscan/settings"
        private const val VPN_REQUEST_CODE = 1001

        init {
            System.loadLibrary("arp_helper")
        }
    }

    /** JNI bridge — implemented in arp_helper.cpp. */
    external fun queryArpNative(iface: String, ips: Array<String>): HashMap<String, String>

    /**
     * Holds the pending MethodChannel.Result while the system VPN permission
     * dialog is open.  Completed in [onActivityResult].
     */
    private var pendingVpnResult: MethodChannel.Result? = null

    // ───────────────────────────────────────────── Flutter engine ──────────

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── ARP channel (JNI ioctl bridge) ────────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ARP_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "queryArp" -> {
                        try {
                            val ips   = (call.arguments as? List<*>)
                                ?.filterIsInstance<String>() ?: emptyList()
                            val iface = detectWifiIface()
                            result.success(queryArpNative(iface, ips.toTypedArray()))
                        } catch (_: Exception) {
                            result.success(emptyMap<String, String>())
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ── VPN control channel ───────────────────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VPN_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // Returns true if VPN permission is already granted
                    // (i.e. no dialog needs to be shown).
                    "vpnHasPermission" -> {
                        result.success(VpnService.prepare(this) == null)
                    }

                    // Shows the Android "Connection request" system dialog.
                    // Returns true/false via onActivityResult.
                    "prepareVpn" -> {
                        val intent = VpnService.prepare(this)
                        if (intent == null) {
                            result.success(true) // already granted
                        } else {
                            pendingVpnResult = result
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, VPN_REQUEST_CODE)
                        }
                    }

                    // Starts GhostVpnService with the given subnet and alive IPs.
                    "startVpnScan" -> {
                        val args     = call.arguments as? Map<*, *>
                        val subnet   = args?.get("subnet")   as? String ?: ""
                        val aliveIps = (args?.get("aliveIps") as? List<*>)
                            ?.filterIsInstance<String>() ?: emptyList()
                        val svcIntent = Intent(this, GhostVpnService::class.java).apply {
                            action = GhostVpnService.ACTION_START
                            putExtra(GhostVpnService.EXTRA_SUBNET, subnet)
                            putStringArrayListExtra(
                                GhostVpnService.EXTRA_ALIVE_IPS,
                                ArrayList(aliveIps),
                            )
                        }
                        startService(svcIntent)
                        result.success(null)
                    }

                    // Stops GhostVpnService.
                    "stopVpnScan" -> {
                        startService(
                            Intent(this, GhostVpnService::class.java).apply {
                                action = GhostVpnService.ACTION_STOP
                            }
                        )
                        result.success(null)
                    }

                        // Starts GhostVpnService in traffic-capture mode.
                        "startVpnCapture" -> {
                            val args = call.arguments as? Map<*, *>
                            val mode = args?.get("mode") as? String ?: "dns"
                            startService(Intent(this, GhostVpnService::class.java).apply {
                                action = GhostVpnService.ACTION_START_CAPTURE
                                putExtra(GhostVpnService.EXTRA_CAPTURE_MODE, mode)
                            })
                            result.success(null)
                        }

                        // Stops the capture-mode VPN service (reuses the same STOP action).
                        "stopVpnCapture" -> {
                            startService(Intent(this, GhostVpnService::class.java).apply {
                                action = GhostVpnService.ACTION_STOP
                            })
                            result.success(null)
                        }

                        else -> result.notImplemented()
                }
            }

        // ── Settings channel ──────────────────────────────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SETTINGS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openLocationSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // ── VPN results EventChannel ──────────────────────────────────────
        // Stores the EventSink in GhostVpnService.eventSink so the running
        // service can post results back to Flutter.
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, VPN_EVT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink) {
                    GhostVpnService.eventSink = sink
                }
                override fun onCancel(args: Any?) {
                    GhostVpnService.eventSink = null
                }
            })
    }

    // ───────────────────────────────────────────── Activity result ─────────

    @Deprecated("Deprecated but still required for VPN permission flow")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VPN_REQUEST_CODE) {
            pendingVpnResult?.success(resultCode == Activity.RESULT_OK)
            pendingVpnResult = null
        }
    }

    // ───────────────────────────────────────────── Helpers ─────────────────

    /** Returns the name of the first active WiFi-like interface (fallback: "wlan0"). */
    private fun detectWifiIface(): String {
        try {
            NetworkInterface.getNetworkInterfaces()?.toList()?.forEach { iface ->
                if (iface.isUp && !iface.isLoopback &&
                    (iface.name.startsWith("wlan") || iface.name.startsWith("ap")))
                    return iface.name
            }
        } catch (_: Exception) {}
        return "wlan0"
    }
}
