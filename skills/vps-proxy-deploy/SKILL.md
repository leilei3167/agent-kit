---
name: vps-proxy-deploy
description: >-
  Deploy a high-performance, anti-probing dual-protocol proxy server (sing-box with
  VLESS + XTLS-Vision + REALITY on TCP 443 and Hysteria2 with UDP port hopping) on
  any Linux VPS (Debian/Ubuntu, cloud-agnostic) and publish or update a private Clash
  (Mihomo) subscription via a Secret GitHub Gist. Use when the user provides VPS SSH
  or cloud CLI access and asks to set up a proxy server, bypass ISP UDP QoS, or
  generate a shareable Clash subscription URL.
---

# VPS Proxy Deploy (`sing-box` + Clash Mihomo + Secret GitHub Gist)

Deploy a production-ready dual-protocol proxy stack onto any Debian/Ubuntu VPS and publish a clean, auto-updating Clash (Mihomo) subscription via Secret GitHub Gist.

## Architecture Overview

- **Server Core**: Official `sing-box` serving two protocols on port `443`:
  1. **Primary (`VLESS + XTLS-Vision + REALITY`, TCP 443)**: No domain or self-signed cert needed; borrows a real TLS 1.3 + HTTP/2 website handshake (e.g. `www.microsoft.com`) to defeat active probing.
  2. **High-Speed Fallback (`Hysteria2`, UDP 443 + `nftables` Port Hopping `20000-50000`)**: QUIC-based congestion control with kernel-level UDP port redirection to bypass ISP single-port UDP throttling.
- **Host Tuning**: TCP `bbr` + `fq`, enlarged socket/TCP buffers, `tcp_mtu_probing=1`, and automatic 1 GB swap on low-RAM instances (`< 1500 MB`).
- **Subscription Delivery**: A **Secret (unlisted) GitHub Gist** (`public: false`) using the unversioned raw URL (omitting commit SHA) — zero third-party subscription converters, zero secret exposure on the VPS.

---

## Step-by-Step Workflow

### Step 1: Intake & Pre-Flight Checks

Confirm before touching the VPS:
1. **Access method**: Standard SSH (`ssh user@host` / key / port), or cloud CLI (`gcloud compute ssh`, etc.).
2. **Cloud / Host Firewall**: Ensure inbound **`TCP 443`**, **`UDP 443`**, and **`UDP 20000-50000`** are allowed in the cloud provider's security group / firewall (see [gist-subscription.md](./references/gist-subscription.md) for GCP / AWS / Oracle / general VPS notes).
3. **Subscription Mode**: Ask whether to create a **new Secret GitHub Gist** or **merge/update an existing Gist** (`gh auth status` locally).

### Step 2: Provision the VPS with `setup-sing-box.sh`

Upload and execute [setup-sing-box.sh](./scripts/setup-sing-box.sh) with `sudo` on the target Debian/Ubuntu VPS.

> [!IMPORTANT]
> On Windows hosts, always verify `setup-sing-box.sh` contains zero `\r` (CRLF) bytes before uploading, or strip `\r` remotely (`tr -d '\r'`).

Optional environment variables supported by the script:
- `PUBLIC_IP=<ip>` — Override auto-detected public IPv4 if needed.
- `HOP_START=20000` / `HOP_END=50000` — Customize UDP port hopping range.
- `HY2_SNI=www.bing.com` — Customize Hysteria2 self-signed cert CN and masquerade target.

### Step 3: Verify Deployment & E2E Smoke Tests

`setup-sing-box.sh` automatically runs:
- `sing-box check -c /etc/sing-box/config.json`
- `systemctl is-active sing-box` and `ss -tulnp` check on TCP/UDP `443`
- Three end-to-end SOCKS5 -> `https://www.google.com/generate_204` tests:
  - `vless_e2e_http`: `204`
  - `hy2_e2e_http`: `204`
  - `hy2_hop_e2e_http`: `204` (tests `nftables` `20000-50000 -> 443` redirect)

If the JSON output shows `"hairpin_blocked": true`, the cloud provider's NAT blocks a VM from reaching its own public IP locally; verify TCP/UDP `443` and hopped UDP reachability from the user's local machine instead.

### Step 4: Generate Clash (Mihomo) Configuration

Populate [clash-mihomo-template.yaml](./references/clash-mihomo-template.yaml) using the JSON values printed by `setup-sing-box.sh`.

> [!CAUTION]
> **NEVER write generated configs containing real IPs, UUIDs, keys, or passwords inside any Git repository.** Stage them in a temporary/scratch directory outside the repo and delete temporary JSON payloads after pushing to Gist.

Key configuration guardrails:
1. **Mihomo `vless` syntax**: ALWAYS use `client-fingerprint: chrome` (NEVER `fingerprint: chrome`, which Mihomo interprets as a certificate SHA256 pin).
2. **`sing-box` Reality server block**: `handshake: { server, server_port: 443 }` is required alongside `server_name`.
3. **Streamlined 5-group / 9-`.mrs` ruleset**:
   - Keeps `🚀 节点选择`, `📥 下载直连`, `🛡️ 主力优先`, `⚡ 自动测速`, plus optional backup group.
   - `📥 下载直连` defaults to `DIRECT` at the top of `rules:` and covers `Motrix.exe` + its underlying engine `aria2c.exe`, `qbittorrent.exe`, `Thunder.exe`, `BaiduNetdisk.exe`, `IDMan.exe`, and Steam game download CDNs (`steamcontent.com`, `steampipe.akamaized.net`, `steamserver.net`, `steam@cn`) while keeping Steam Store/Community on proxy.
   - Apple CN, Microsoft CN, CN domains, and CN IP route `DIRECT` inline without cluttering the UI.

### Step 5: Publish or Update Secret GitHub Gist

Follow [gist-subscription.md](./references/gist-subscription.md) to:
1. Create a **Secret Gist** (`gh gist create` without `--public`) or update an existing Gist non-interactively (`gh api --method PATCH`).
2. Verify `"public": false` via `gh api`.
3. Deliver the **unversioned fixed raw URL** (`https://gist.githubusercontent.com/<USER>/<GIST_ID>/raw/clash.yaml` — omitting the commit SHA so future edits keep the same link).
4. Note the 5-minute `gist.githubusercontent.com` Fastly CDN cache (`Cache-Control: max-age=300`) after updates.

### Step 6: Client Guidance & Safety Reminders

- **Client requirement**: Must use a **Mihomo (Clash Meta)** core client (Clash Verge Rev, Mihomo Party, FlClash, Clash Meta for Android).
- **Windows TUN Mode**: Install Clash Verge **Service Mode** and enable **Auto Launch** + **TUN Mode** normally — do **not** force "Run as Administrator" in `.exe` properties, or Windows may block auto-start on boot.
- **Cloud billing safety**: Remind the user about monthly egress quotas (e.g., GCP Always Free 200 GB/month on Standard Tier in eligible US regions vs. paid Premium Tier egress) and setting budget alerts.
