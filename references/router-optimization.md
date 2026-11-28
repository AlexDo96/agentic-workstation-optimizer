# Router & Gateway Inspection and Optimization Guide

Use this reference when diagnosing or tuning a local router / ONT gateway (e.g., `192.168.1.1`) via browser automation or user-guided configuration.

---

## 1. Enterprise vs. Home Boundary

- **Enterprise / Company Office:**
  - In a company environment, **always run read-only diagnostics first** (`ping <gateway>`, `arp -a`, `pathping -n -q 3 -h 4 8.8.8.8`) to determine if packet loss or latency originates at the local Wi-Fi AP/switch (`Hop 1`) or upstream ISP (`Hop 2–3`).
  - **Never** log into or modify a company router/firewall unless the user explicitly provides credentials and authorizes changes.
  - If `Hop 1` latency is high (`>5ms` on LAN or `>15ms` on Wi-Fi), report the exact MAC address and IP of the bottlenecked gateway/switch to the user or IT team.

---

## 2. Identifying Mesh vs. Direct ONT Architecture

1. Run `arp -a` or `Get-NetNeighbor -IPAddress <GatewayIP>` to inspect the Default Gateway's **MAC Address** (`LinkLayerAddress`).
2. Compare the Gateway MAC address against the sticker of the physical router near the user's desk:
   - **If the MAC addresses differ:** The user's PC is plugged into a **Mesh Satellite / Extender node** (e.g., `SDMC NR3053`), while `192.168.1.1` is hosted by the **Main GPON ONT** (e.g., `SDMC NPE3036GV`).
   - Use the **Main ONT's credentials** (printed on the bottom of the main fiber modem) to log into `https://192.168.1.1`.
3. Once logged into the Main ONT (`Status -> Device -> ETH LAN Port Status`):
   - If all `LAN1–LAN4` ports show `Down` while the Mesh satellite is active, the Mesh satellite is using **5GHz Wireless Backhaul**.
   - Therefore, maximizing the **5GHz Channel Bandwidth (`160MHz`)** on the Main ONT directly multiplies the wired Ethernet speed coming out of the Mesh satellite!

---

## 3. High-Impact Router Optimizations

### A. Unlock 5GHz `160MHz` Channel Bandwidth (Wi-Fi 6 AX3000)
- Navigate to **Network -> WLAN Advanced -> 5G Basic Configuration**.
- Change **Channel Bandwidth** from `80MHz` (or `20/40MHz`) to **`20/40/80/160MHz`** (or `160MHz`).
- Ensure **Mode** includes `ax` (`a,n,ac,ax`), **Transmission Power** is `100%`, and **Enable WMM** is `On`.

### B. Create a Dedicated Pure-5GHz SSID Without Breaking Existing Devices
Many ISP Mesh routers lock `BandSteering = On` on `SSID Index 1` (combining 2.4GHz and 5GHz under one name), causing phones and laptops to drop down to slow 2.4GHz while smart-home/office IoT devices depend on `SSID Index 1`.
- **Best Practice (Zero-Downtime Split):**
  1. Leave **`SSID Index 1`** untouched so existing 2.4GHz IoT devices and Mesh backhaul links stay connected.
  2. Navigate to **Network -> WLAN**, select **`SSID Index : 2`**.
  3. Turn **OFF `BandSteering`** on `SSID Index 2`.
  4. Leave `2.4G Basic Configuration -> Enable SSID` **OFF**.
  5. Turn **ON** `5G Basic Configuration -> Enable SSID`.
  6. Set **SSID Name** to `<CurrentWiFiName> 5G` with the same WPA2 password.
  7. Connect mobile phones, tablets, and laptops to `<CurrentWiFiName> 5G` to lock them onto the 5GHz `160MHz` band permanently.

### C. Disable NAT Session Limit Overhead
- Navigate to **Security -> Session Limit**.
- Many GPON ONTs enable a per-IP NAT connection counter by default (e.g., `Session ConnlimitMax = 3500`), which taxes the router's CPU on every packet and increases ping under load (Bufferbloat).
- Set **`Session Enable : Off`** (unless running a public guest network prone to torrent abuse).

### D. Enable UPnP & Reserve Static DHCP IP
- **UPnP (`Application -> UPnP`):** Enable `UPnP` so real-time communication apps, dev tunnels, and games can open direct NAT mappings without relay latency.
- **DHCP Static IP (`Network -> LAN -> DHCP Static IP`):** Bind the workstation's MAC address to its current IPv4 address so port mappings and QoS rules remain permanent.

---

## 4. Advanced Router Tuning (MikroTik / OpenWrt / AsusWRT)

If your home network uses a dedicated router behind a bridged ONT (e.g., MikroTik RouterOS 7+, OpenWrt, AsusWRT-Merlin):

### A. Control Bufferbloat with SQM / FQ-CoDel (While Keeping FastTrack)
- If `diagnose-network-ai.ps1` reports high **Loaded Ping** (`Bufferbloat Grade C or D`), enable **FQ-CoDel** or **CAKE** Smart Queue Management (SQM) on your WAN interface.
- **MikroTik RouterOS 7+:** Configure an `fq-codel` interface queue on the WAN/bridge interface rather than simple queues so `FastTrack` stays active for 1 Gbps fiber throughput without maxing out router CPU.
- **OpenWrt (`luci-app-sqm`):** Select `cake` with `piece_of_cake.qos` and set ingress/egress ceilings to `~90-95%` of your measured line speed.

### B. Enable Native IPv6 to Bypass ISP CGNAT
- Many ISPs (e.g., Viettel, FPT, VNPT) place residential IPv4 customers behind Carrier-Grade NAT (CGNAT), adding extra hops and 10-20ms of latency.
- Enabling **Native IPv6 (DHCPv6-PD / SLAAC)** on your home router gives devices direct global IPv6 routing, often dropping WAN ping to Cloudflare (`2606:4700:4700::1111`) and global CDNs by 10-15ms.
- *Note:* Use `diagnose-network-ai.ps1` to verify `Cloudflare Ping IPv4 vs IPv6`. Only rely on IPv6 at home when external IPv6 connectivity is confirmed; keep `NODE_OPTIONS=--dns-result-order=ipv4first` on corporate networks with broken IPv6 routes.

### C. Router-Level DNS Cache + Prefetch (`dnsproxy` / `unbound` / `NextDNS IPv6`)
- Enable local DNS caching and **prefetch** on your router (or local `dnsproxy` / AdGuard Home / Pi-hole instance) and increase the DNS cache size (`cache-size`).
- Repeat DNS lookups drop from `25-125 ms` down to `< 5 ms`.
- If using encrypted DNS (NextDNS / Cloudflare DoH / DoT), configure both IPv4 and IPv6 upstreams so IPv6-capable clients resolve directly without fallback delays.

### D. Safe Wi-Fi Channel Selection (Avoid Dropping IoT Devices)
1. Run `scripts/scan-wifi-channels.ps1` (uses native Windows `netsh wlan` or an attached Android phone via `adb`) to find the least congested 2.4GHz (`1`, `6`, `11`) and 5GHz channels.
2. Before changing the router's 2.4GHz channel, inspect the connected clients list to ensure smart speakers, cameras, and IoT devices are not pinned to a legacy region/channel (avoid channels `12-13` for US-spec IoT devices).
3. Clean up unused firewall rules and disable verbose firewall logging to keep router CPU usage low under load.
