---
name: vps-proxy-deploy
description: >-
  Deploy a high-performance, anti-probing dual-protocol proxy server (sing-box with
  VLESS + XTLS-Vision + REALITY and Hysteria2 with non-destructive UDP port hopping)
  onto any Linux VPS (Debian/Ubuntu/Rocky/AlmaLinux/CentOS across BandwagonHost, DMIT,
  RackNerd, Vultr, GCP, AWS, Oracle Cloud, etc.) and deliver a ready-to-use Clash
  (Mihomo) subscription. Enforces guided intake questions and a mandatory pre-execution
  change checklist before modifying any VPS or cloud resource. Use when the user wants
  to turn a VPS into a proxy server, bypass ISP UDP QoS, or publish/update a private
  Clash subscription.
---

# VPS Proxy Deploy (`sing-box` + Clash Mihomo + Adaptive Subscription Delivery)

Deploy a production-ready, non-destructive dual-protocol proxy stack onto any Linux VPS and deliver a zero-leakage Clash (Mihomo) subscription.

## Architecture Overview

- **Server Core**: Official `sing-box` serving two protocols on `<LISTEN_PORT>` (default `443`):
  1. **Primary (`VLESS + XTLS-Vision + REALITY`, TCP `<LISTEN_PORT>`)**: Zero domain or self-signed cert required; borrows a verified TLS 1.3 + HTTP/2 handshake (e.g., `www.microsoft.com`) to defeat active probing.
  2. **High-Speed Fallback (`Hysteria2`, UDP `<LISTEN_PORT>` + isolated `nftables` Port Hopping `20000-50000`)**: QUIC congestion control with isolated kernel-level UDP port redirection (`table inet singbox_hy2_hop`) to bypass ISP single-port UDP throttling without disturbing Docker, UFW, or fail2ban rules.
- **Host Tuning**: TCP `bbr` + `fq`, 32 MB socket buffers, `tcp_mtu_probing=1`, and automatic 1 GB swap on low-RAM VPSes (`< 1500 MB`).
- **Delivery Modes**: Secret GitHub Gist fixed URL (default), temporary local LAN HTTP URL (no GitHub account required), or local YAML + `vless://`/`hysteria2://` share URIs.

---

## Phase 0: Guided Intake Interview (Start Here)

Extract everything the user already provided, and ask **only the missing items** in **one compact round** (use a multiple-choice question UI when available, or concise numbered choices in text).

1. **VPS Access & Execution Mode**:
   - **Auto SSH / Cloud CLI**: SSH host/IP, SSH port (remind BandwagonHost users of random 5-digit ports), username (`root` or sudo user), and SSH key path (or `gcloud` / `aws` instance details).
   - **Semi-Auto Mode (No Password Sharing)**: If the user uses password login or prefers not to share SSH access, never ask them to store passwords in files/scripts — generate the exact copy-paste one-liner after Phase 2 approval and ask them to paste back the final JSON output.
   > [!CAUTION]
   > **NEVER write SSH passwords into scripts, command arguments, logs, or repo files.**
2. **Deployment Mode & Node Label**:
   - **Fresh deployment** (new configuration) vs. **Merge/expand** (append new nodes into an existing Clash subscription).
   - Region/provider label for node names (e.g., `Bandwagon-LA`, `GCP-TW`, `DMIT-HK`).
3. **Port & Network Profile**:
   - **Standard dedicated-IP VPS (Recommended)**: Port `443` + UDP port hopping `20000-50000`.
   - **Custom / NAT / Port-restricted VPS**: Custom `LISTEN_PORT` (e.g., `8443`) and/or `ENABLE_HOP=false`.
4. **Subscription Delivery Preference**:
   - **Mode A — Secret GitHub Gist (Recommended)**: Fixed always-latest HTTPS URL across all devices (requires local `gh` CLI authenticated with `gist` scope).
   - **Mode B — Temporary Local LAN URL**: Local single-route HTTP server on same Wi-Fi for instant phone/tablet import, shut down right after import (zero GitHub needed).
   - **Mode C — Local YAML + Direct Share URIs**: Local Clash YAML file + `vless://` & `hysteria2://` links.

---

## Phase 1: Read-Only Pre-Flight Probe

When direct SSH or cloud CLI access is available, run **read-only** discovery first before proposing changes:
- OS distro & architecture (`cat /etc/os-release`, `uname -m`)
- Total memory & swap (`free -m`, `swapon --show`)
- Port conflict check on `LISTEN_PORT` (`ss -tulnp | grep ":${LISTEN_PORT} "`)
- Active host firewall (`ufw status`, `firewall-cmd --state`, `iptables -S INPUT`)
- IPv6 availability (`cat /proc/sys/net/ipv6/conf/all/disable_ipv6`)
- Existing `sing-box` service status if any

If `LISTEN_PORT` is already occupied (e.g., Nginx/Caddy on `443`), ask whether to switch `LISTEN_PORT` (e.g., `8443`) before proceeding.

---

## Phase 2: Mandatory Pre-Execution Review Checklist (HARD GATE)

> [!CAUTION]
> **MANDATORY STOP**: Before running ANY mutating command on the VPS, cloud firewall, or GitHub Gist, present a complete, concrete checklist of every planned change to the user and **wait for explicit confirmation**. Never skip this gate.

Format the checklist clearly covering all 5 sections:
1. **Target & Access**: Host/IP, distro/arch, SSH user/port, execution mode (`Auto` vs. `Semi-Auto`).
2. **Exact VPS Changes**:
   - Swap: Only create `/swapfile` (1 GB) if RAM `< 1500 MB` and no swap exists.
   - Kernel tuning: Write `/etc/sysctl.d/99-proxy-tuning.conf` (`bbr`, `fq`, 32 MB buffers, `tcp_mtu_probing=1`).
   - Packages & binary: Install `curl`, `openssl`, `ca-certificates`, `jq`, `iproute2`/`iproute`, `nftables`, `tar`, and official `sing-box`.
   - Proxy service & files: Write `/etc/sing-box/{config.json,hy2.crt,hy2.key}` and run `sing-box.service` on TCP/UDP `<LISTEN_PORT>` (`::` or `0.0.0.0`).
   - Host firewall: Open `<LISTEN_PORT>/tcp`, `<LISTEN_PORT>/udp`, and (if hopping enabled) `<HOP_START>-<HOP_END>/udp` on active `ufw`/`firewalld`.
   - Port hopping (if enabled): Add **isolated** `/etc/nftables.d/singbox-hy2-hop.nft` (`table inet singbox_hy2_hop`) + `sing-box-hy2-hop.service` (**explicitly guarantee existing Docker/UFW/fail2ban/nftables rules are NOT flushed**).
3. **Cloud / Panel Firewall Ports**: Exact inbound ports the user or agent will open (`TCP <LISTEN_PORT>`, `UDP <LISTEN_PORT>`, and `UDP <HOP_START>-<HOP_END>` if enabled).
4. **Local Staging & Subscription Action**: Staging directory **outside any Git repository**, and whether creating/updating a Secret Gist, starting a temporary LAN server, or exporting local YAML + URIs.
5. **Rollback / Uninstall Path**: Reference the clean uninstall commands in [provider-notes.md](./references/provider-notes.md).

**Only proceed to Phase 3 after the user explicitly confirms the checklist.**

---

## Phase 3: Provisioning & Verification

1. Upload and run [setup-sing-box.sh](./scripts/setup-sing-box.sh) with optional env vars (`LISTEN_PORT`, `ENABLE_HOP`, `HOP_START`, `HOP_END`, `HY2_SNI`, `PUBLIC_IP`, `NODE_PREFIX`).
   - If logged in as `root`, run `bash /tmp/setup-sing-box.sh`; if non-root sudo user, run `sudo bash /tmp/setup-sing-box.sh`.
   - On Windows hosts, **verify zero `\r` (CRLF) bytes** before uploading, or strip `\r` remotely (`tr -d '\r'`).
   - In Semi-Auto Mode, give the user a clean one-line command (base64 or curl-from-raw) and wait for their JSON output.
2. Verify JSON output fields:
   - `sing_box_version`, `bbr: "bbr"`, `hop_method`
   - `vless_e2e_http: "204"`, `hy2_e2e_http: "204"`, and (if `ENABLE_HOP=true`) `hy2_hop_e2e_http: "204"`
   - Ready-to-use `vless_uri` and `hy2_uri`
   - If `"hairpin_blocked": true`, loopback passed while the provider's NAT blocks VM-to-own-public-IP hairpinning — confirm external reachability from the user's client/local check.

---

## Phase 4: Clash (Mihomo) Config & Adaptive Delivery

Populate [clash-mihomo-template.yaml](./references/clash-mihomo-template.yaml) using the verified JSON values.

> [!CAUTION]
> **NEVER write rendered configs containing real IPs, UUIDs, keys, or passwords inside any Git repository.** Always stage them in an untracked temp/scratch directory and delete temporary Gist PATCH JSON files immediately after pushing.

Critical config rules:
1. **Mihomo `vless` syntax**: ALWAYS use `client-fingerprint: chrome` (NEVER `fingerprint: chrome`, which Mihomo treats as a TLS cert SHA256 pin).
2. **`sing-box` Reality server block**: Keep `handshake: { server, server_port: 443 }` alongside `server_name`.
3. **Hop disabled (`ENABLE_HOP=false`)**: Omit `ports:` and `hop-interval:` from the Hysteria2 proxy entry in Clash YAML.
4. **Streamlined 4–5 group / 9-`.mrs` layout**: Keeps `🚀 节点选择`, `📥 下载直连` (Win/Mac/Linux downloaders including `Motrix`/`aria2c` + Steam game-download CDNs `steamcontent.com`, `steampipe.akamaized.net`, `steamserver.net`, `steam@cn`), `🛡️ 主力优先`, `⚡ 自动测速`, plus inline CN/Apple/Microsoft direct rules and `telegram_ip`.

Deliver using the chosen mode in [gist-subscription.md](./references/gist-subscription.md) (Mode A Secret Gist, Mode B Temporary LAN HTTP URL, or Mode C Local YAML + URIs).

---

## Phase 5: Client Setup, Rollback & Cloud Guardrails

- **Client Core**: Requires a **Mihomo (Clash Meta)** core client (Clash Verge Rev, Mihomo Party, FlClash, Clash Meta for Android).
- **Windows TUN Mode**: Enable **Service Mode** + **Auto Launch** + **TUN Mode** — do **not** enable "Run as Administrator" on the `.exe` compatibility properties, or Windows may block boot auto-launch.
- **Provider Tips & Rollback**: Refer to [provider-notes.md](./references/provider-notes.md) for BandwagonHost, GCP, AWS, Oracle Cloud, and clean uninstall steps.
