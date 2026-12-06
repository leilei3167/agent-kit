# Multi-Cloud Provider Notes & Rollback Reference

## 1. Cloud / VPS Provider Checklist

`setup-sing-box.sh` opens active host firewalls (`ufw` / `firewalld`) automatically, but upstream cloud control-plane firewalls must also allow inbound **`TCP <LISTEN_PORT>`**, **`UDP <LISTEN_PORT>`**, and (if hopping enabled) **`UDP <HOP_START>-<HOP_END>`**.

| Provider | SSH / Access Notes | Firewall / Special Caveats |
|---|---|---|
| **BandwagonHost (搬瓦工)** | KiwiVM assigns a **random 5-digit SSH port** (e.g., `2xxxx`) and initial `root` password. Often no `sudo` needed when logging in as `root`. | Usually no upstream firewall block. Prefer **Semi-Auto Mode** if using password login so passwords are never written to scripts/logs. |
| **Google Cloud (GCP)** | `gcloud compute ssh <vm> --zone=<zone> --project=<id>` | Create VPC firewall rule allowing `tcp:443,udp:443,udp:20000-50000`. Always Free `e2-micro` requires `us-west1`/`us-central1`/`us-east1`, `pd-standard <= 30 GB`, and `STANDARD` network tier (200 GB/mo free egress). |
| **AWS EC2 / Lightsail** | Default users: `admin` (Debian) or `ubuntu` (Ubuntu) with `.pem` key. | Open `TCP 443`, `UDP 443`, `UDP 20000-50000` in Security Group / Lightsail Networking. |
| **Oracle Cloud (OCI)** | Default users: `ubuntu` or `opc` with SSH key. | 1) Open ports in **VCN -> Subnet Security List**. 2) OCI Ubuntu/Debian images ship restrictive `iptables` rules by default — check `iptables -L INPUT --line-numbers` and insert ACCEPT before any `REJECT` rule if traffic drops. |
| **DMIT / RackNerd / Vultr / DigitalOcean / Hetzner / Aliyun Intl** | Standard `root` SSH or key auth on port `22`. | If a Cloud Firewall / Security Group is attached in the panel, allow `TCP/UDP 443` and `UDP 20000-50000`. On NAT VPSes with restricted ports, run with `LISTEN_PORT=<assigned_port> ENABLE_HOP=false`. |

---

## 2. Clean Uninstall / Rollback on VPS

To completely remove everything installed by `setup-sing-box.sh` without disturbing unrelated Docker, UFW, or system services:

```bash
# 1. Stop and disable proxy & port-hopping services
sudo systemctl disable --now sing-box sing-box-hy2-hop 2>/dev/null || true

# 2. Remove isolated nftables table (does NOT flush other tables)
sudo nft delete table inet singbox_hy2_hop 2>/dev/null || true

# 3. Remove config, systemd units, and sysctl drop-in
sudo rm -rf /etc/sing-box /var/lib/sing-box \
  /etc/nftables.d/singbox-hy2-hop.nft \
  /etc/systemd/system/sing-box-hy2-hop.service \
  /etc/sysctl.d/99-proxy-tuning.conf
sudo systemctl daemon-reload
sudo sysctl --system

# 4. Optional: remove sing-box package/binary
# Debian/Ubuntu: sudo apt-get remove -y sing-box
# GitHub tarball install: sudo rm -f /usr/local/bin/sing-box /etc/systemd/system/sing-box.service
```
