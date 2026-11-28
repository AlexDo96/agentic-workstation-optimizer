# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.3.0] - 2026-11-28

### Added
- **Hardware Latency & Input Stability (`scripts/optimize-workstation.ps1`):**
  - Disables `PCIe Link State Power Management (ASPM = Off)` and `USB Selective Suspend = Disabled` in the active power plan to eliminate micro-stutters on GPUs, gaming mice, and wireless controllers (e.g. Xbox Wireless Adapter).
  - Adds a clear warning in `-Mode Gaming` / `-Mode All` when Cloudflare WARP is running in the background.
  - Disables NIC Receive Segment Coalescing (`RSC`) when enabled to reduce online game ping jitter.
- **Local AI VRAM Guardrails & Defender Dev/AI Exclusions (`scripts/optimize-workstation.ps1`, `scripts/optimize-wsl2.ps1`):**
  - Sets `OLLAMA_MAX_LOADED_MODELS=1` and `OLLAMA_KEEP_ALIVE=10m` (backed up and restored in `backup-and-rollback.ps1`) so 12GB–16GB GPUs avoid spilling models into slow system RAM and release VRAM automatically when switching to games.
  - Auto-caps WSL2 `memory=` in `~/.wslconfig` to ~50% of host physical RAM (4GB–16GB) to prevent memory starvation on Windows.
  - Adds targeted Windows Defender real-time scan exclusions for standard local AI/Dev cache directories (`~/.ollama`, `ms-playwright`, `npm-cache`, `uv/cache`).
- **RAM XMP Audit, TCP Congestion Provider & DNS Speed Race (`scripts/diagnose-network-ai.ps1`):**
  - Detects RAM configured clock speed and warns if DDR4 is stuck at base JEDEC `2133 MHz` (XMP disabled in BIOS).
  - Benchmarks live DNS lookup latency across Cloudflare (`1.1.1.1`), Google (`8.8.8.8`), and Quad9 (`9.9.9.9`) so users can pick the fastest resolver for their ISP route.
- **Advanced GPU Reference (`references/gpu-tensor-unlock.md`):**
  - Added technical documentation for `Zagitta/gpu-unlock` (NVIDIA RTX 20/30/40 Tensor Core FP16/BF16/TF32 half-rate unlock), covering Linux kernel module vs. Windows UEFI pre-boot, AI vs. Gaming impact, and Secure Boot / thermal caveats.

## [2.2.0] - 2026-11-28

### Added
- **Bufferbloat Diagnostics (`scripts/diagnose-network-ai.ps1`):** Measures concurrent Loaded Ping to `1.1.1.1` during the 25MB Cloudflare download, calculates latency inflation (`+X ms`), and reports a Bufferbloat grade (`A+` through `D`).
- **DNS Cache Tuning & Benchmark (`scripts/optimize-workstation.ps1`, `scripts/diagnose-network-ai.ps1`, `scripts/backup-and-rollback.ps1`):**
  - Tunes Windows DNS Client Cache (`MaxCacheTtl = 86400s`, `MaxCacheEntryTtlLimit = 86400s`, `MaxNegativeCacheTtl = 5s`) with automatic backup and rollback.
  - Benchmarks upstream vs. local cached DNS resolution latency and compares Cloudflare IPv4 (`1.1.1.1`) vs. Native IPv6 (`2606:4700:4700::1111`) ping to detect ISP CGNAT overhead.
- **Wi-Fi Spectrum & Channel Congestion Scanner (`scripts/scan-wifi-channels.ps1`):**
  - Scans nearby 2.4GHz and 5GHz APs using native Windows `netsh wlan show networks mode=bssid`, with automatic fallback to an attached Android phone over `adb` for Ethernet-only desktop PCs.
- **Advanced Router Guide (`references/router-optimization.md`):**
  - Added guidance for MikroTik / OpenWrt / AsusWRT routers covering SQM / FQ-CoDel (keeping FastTrack enabled), Native IPv6 to bypass CGNAT, router DNS cache + prefetch (`dnsproxy` / `NextDNS IPv6`), and safe IoT-aware channel changes.

## [2.1.0] - 2026-11-08

### Added
- **Hardware & Software Optimization (`scripts/optimize-workstation.ps1`):**
  - Unlocks and activates the Windows `Ultimate Performance` power scheme (`e9a42b02-d5df-448d-aa00-03f14749eb61`, fallback to `High performance`) with `100%` AC minimum/maximum processor state.
  - Configures foreground CPU scheduling (`Win32PrioritySeparation = 38` / `0x26`) and disables background power throttling (`PowerThrottlingOff = 1`).
  - Consolidates `svchost.exe` service processes (`SvcHostSplitThresholdInKB`) to match installed physical RAM.
  - Enables DirectX Windowed Flip Model (`SwapEffectUpgradeEnable=1;`), Auto Game Mode, disables background `GameDVR` screen recording, and sets `MMCSS Tasks\Games` priority (`GPU Priority = 8`, `Priority = 6`).
  - Disables legacy NTFS 8.3 short filename creation (`8dot3name set 1`) and verifies SSD TRIM (`DisableDeleteNotify = 0`).
  - Reduces UI menu delay (`MenuShowDelay = 10`), disables background Microsoft Store app wakeups, and disables Windows Update P2P uploads (`DODownloadMode = 0`).
- **Execution Modes (`-Mode All | Work | Gaming`):**
  - `-Mode All` (Default): Full optimization for home PCs (Hardware, Software, Gaming, Network, Testing & AI).
  - `-Mode Work`: Safe optimization for company/office PCs (skips gaming registry tweaks and never touches corporate DNS, Active Directory, or VPN profiles).
  - `-Mode Gaming`: Dedicated mode for low-latency gaming and frame pacing.
- **Physical RAM Working-Set Trim (`scripts/free-ai-resources.ps1`):**
  - Calls native Win32 `EmptyWorkingSet` (`psapi.dll`) across idle background processes to reclaim physical system RAM alongside unloading idle Ollama models and closing orphaned WebDriver processes.
- **Real-world Benchmarks & Evidence:**
  - Added before/after Speedtest screenshots (`assets/`) and PowerShell verification logs to `README.md` and `README.vi.md`.
- **Open-Source Governance & CI:**
  - Added `LICENSE` (MIT), `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `package.json`, and GitHub Actions syntax/smoke-test workflow (`.github/workflows/ci.yml`).

## [2.0.0] - 2026-11-07

### Changed
- Renamed project from `network-ai-optimizer` to `agentic-workstation-optimizer` to reflect expanded scope across networking, corporate Cloud AI connectivity, QA automation, WSL2, and local AI.
- Rewrote all English and Vietnamese documentation in a straightforward developer tone.

### Added
- Automatic system state snapshot and 1-command rollback (`scripts/backup-and-rollback.ps1`).
- Corporate network compatibility: IPv4 DNS priority for Node.js (`--dns-result-order=ipv4first`), Windows SChannel SSL trust (`NODE_USE_SYSTEM_CA=1`, `git http.sslBackend=schannel`), and non-fragmented VPN MTU probing.
- Ephemeral port expansion (`MaxUserPort = 65534`, `TcpTimedWaitDelay = 30`) for parallel Playwright, Appium, and API test suites.
- WSL2 Mirrored Networking and gradual RAM reclaim configuration (`scripts/optimize-wsl2.ps1`).
- Dedicated `network-doctor` subagent for Claude Code, Google Antigravity, and OpenCode.

## [1.0.0] - 2026-11-07

### Added
- Initial release with Windows TCP stack unthrottling (`NetworkThrottlingIndex`), NIC hardware buffer tuning (`2048`), power-saving sleep state disabling (`EEE`, `ULP`, `ITR`), Cloud AI latency diagnostics, and universal multi-agent installer (`install.ps1`).
