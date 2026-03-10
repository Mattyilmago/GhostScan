// arp_helper.cpp
// JNI bridge: queries the kernel ARP cache via ioctl(SIOCGARP) for a list
// of IP addresses.
//
// SELinux policy on Android 10+:
//   - /proc/net/arp  → blocked (proc_net type, untrusted_app has no access)
//   - ioctl(SIOCGARP) on udp_socket → blocked on strict builds (Pixel, AOSP
//     Android 12+). Works on some OEM builds (Xiaomi, older Samsung).
//
// On strictly hardened devices this always returns an empty map.
// The only reliable path on those devices is root (su -c cat /proc/net/arp).
//
// Called from Kotlin via: queryArpNative(iface: String, ips: Array<String>)
// Returns: HashMap<String, String>  (IP → MAC, e.g. "192.168.1.1" → "aa:bb:cc:dd:ee:ff")

#include <jni.h>
#include <sys/socket.h>
#include <sys/ioctl.h>
#include <net/if_arp.h> // struct arpreq
#include <netinet/in.h> // struct sockaddr_in
#include <arpa/inet.h>  // inet_pton
#include <unistd.h>     // close
#include <cstring>      // memset, strncpy
#include <cstdio>       // snprintf

// Fallback definitions in case older NDK headers don't supply them.
#ifndef SIOCGARP
#define SIOCGARP 0x8954
#endif
#ifndef ATF_COM
#define ATF_COM 0x02
#endif

extern "C" JNIEXPORT jobject JNICALL
Java_com_ghostscan_ghostscan_MainActivity_queryArpNative(
    JNIEnv *env, jobject /* thiz */,
    jstring iface_j, jobjectArray ips_j)
{

    // Build an empty HashMap to return results.
    jclass mapClass = env->FindClass("java/util/HashMap");
    jmethodID mapInit = env->GetMethodID(mapClass, "<init>", "()V");
    jmethodID mapPut = env->GetMethodID(mapClass, "put",
                                        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;");
    jobject result = env->NewObject(mapClass, mapInit);

    const char *iface = env->GetStringUTFChars(iface_j, nullptr);

    // Open a UDP socket — needed only to issue ioctl calls; no data is sent.
    int sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0)
    {
        env->ReleaseStringUTFChars(iface_j, iface);
        return result;
    }

    jsize count = env->GetArrayLength(ips_j);
    for (jsize i = 0; i < count; i++)
    {
        auto ip_j = (jstring)env->GetObjectArrayElement(ips_j, i);
        const char *ip = env->GetStringUTFChars(ip_j, nullptr);

        struct arpreq req;
        memset(&req, 0, sizeof(req));

        // Fill in target IP address.
        auto *sin = reinterpret_cast<struct sockaddr_in *>(&req.arp_pa);
        sin->sin_family = AF_INET;

        if (inet_pton(AF_INET, ip, &sin->sin_addr) == 1)
        {
            // Bind request to WiFi interface (e.g. "wlan0").
            strncpy(req.arp_dev, iface, sizeof(req.arp_dev) - 1);

            // SIOCGARP asks the kernel: "what MAC do you have for this IP?"
            // ATF_COM means the entry is complete (has a real MAC).
            if (ioctl(sock, SIOCGARP, &req) == 0 && (req.arp_flags & ATF_COM))
            {
                auto *mac = reinterpret_cast<unsigned char *>(req.arp_ha.sa_data);

                // Reject all-zero placeholder MACs.
                bool allZero = true;
                for (int j = 0; j < 6; j++)
                {
                    if (mac[j] != 0)
                    {
                        allZero = false;
                        break;
                    }
                }

                if (!allZero)
                {
                    char mac_str[18];
                    snprintf(mac_str, sizeof(mac_str),
                             "%02x:%02x:%02x:%02x:%02x:%02x",
                             mac[0], mac[1], mac[2], mac[3], mac[4], mac[5]);
                    jstring mac_jstr = env->NewStringUTF(mac_str);
                    env->CallObjectMethod(result, mapPut, ip_j, mac_jstr);
                    env->DeleteLocalRef(mac_jstr);
                }
            }
        }

        env->ReleaseStringUTFChars(ip_j, ip);
        env->DeleteLocalRef(ip_j);
    }

    close(sock);
    env->ReleaseStringUTFChars(iface_j, iface);
    return result;
}
