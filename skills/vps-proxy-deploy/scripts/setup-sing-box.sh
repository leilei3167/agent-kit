#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

LISTEN_PORT="${LISTEN_PORT:-443}"
ENABLE_HOP="${ENABLE_HOP:-true}"
HOP_START="${HOP_START:-20000}"
HOP_END="${HOP_END:-50000}"
HY2_SNI="${HY2_SNI:-www.bing.com}"
PUBLIC_IP="${PUBLIC_IP:-}"
NODE_PREFIX="${NODE_PREFIX:-VPS}"
NODE_PREFIX_SAFE=$(echo "$NODE_PREFIX" | tr ' ' '-')

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  echo "ERROR: Run this script as root (e.g. sudo bash setup-sing-box.sh)." >&2
  exit 1
fi

# 1. Detect OS family & architecture
if [ -r /etc/os-release ]; then
  # shellcheck source=/dev/null
  . /etc/os-release
else
  echo "ERROR: Cannot detect OS (/etc/os-release missing)." >&2
  exit 1
fi

PKG_MGR=""
if command -v apt-get >/dev/null 2>&1; then
  PKG_MGR="apt"
elif command -v dnf >/dev/null 2>&1; then
  PKG_MGR="dnf"
elif command -v yum >/dev/null 2>&1; then
  PKG_MGR="yum"
else
  echo "ERROR: Unsupported package manager (requires apt-get, dnf, or yum)." >&2
  exit 1
fi

UNAME_ARCH=$(uname -m)
case "$UNAME_ARCH" in
  x86_64|amd64) SB_ARCH="amd64" ;;
  aarch64|arm64) SB_ARCH="arm64" ;;
  *) echo "ERROR: Unsupported architecture: $UNAME_ARCH" >&2; exit 1 ;;
esac

# 2. Check port availability before mutating system state
if command -v ss >/dev/null 2>&1; then
  PORT_IN_USE=$(ss -tulnp | grep -E "[:.]${LISTEN_PORT}[[:space:]]" | grep -v 'sing-box' || true)
  if [ -n "$PORT_IN_USE" ]; then
    echo "ERROR: Port ${LISTEN_PORT} is already in use by another process:" >&2
    echo "$PORT_IN_USE" >&2
    echo "Re-run with a free port, e.g. LISTEN_PORT=8443" >&2
    exit 1
  fi
fi

# 3. Add 1 GB swapfile on low-memory VMs (< 1500 MB RAM)
MEM_MB=$(awk '/MemTotal:/ {printf "%d", $2/1024}' /proc/meminfo)
if [ "$MEM_MB" -lt 1500 ] && ! swapon --show | grep -q '/swapfile'; then
  if [ ! -f /swapfile ]; then
    fallocate -l 1G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none
    chmod 600 /swapfile
    mkswap /swapfile >/dev/null
  fi
  swapon /swapfile
  if ! grep -q '^/swapfile ' /etc/fstab; then
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
  fi
fi

# 4. Non-destructive TCP/UDP sysctl tuning (BBR + fq + 32MB buffers + MTU probing)
cat <<'EOF' > /etc/sysctl.d/99-proxy-tuning.conf
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
net.core.rmem_max=33554432
net.core.wmem_max=33554432
net.ipv4.tcp_rmem=4096 87380 33554432
net.ipv4.tcp_wmem=4096 65536 33554432
net.ipv4.tcp_fastopen=3
net.ipv4.tcp_mtu_probing=1
EOF
sysctl --system >/dev/null 2>&1 || true
BBR_STATUS=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "unknown")

# 5. Install base packages
if [ "$PKG_MGR" = "apt" ]; then
  apt-get update -qq
  apt-get install -y -qq curl openssl ca-certificates gnupg jq iproute2 nftables tar
else
  "$PKG_MGR" install -y -q curl openssl ca-certificates jq iproute nftables tar
fi

# 6. Install official sing-box
install_from_github() {
  local tag ver url
  tag=$(curl -fsSL https://api.github.com/repos/SagerNet/sing-box/releases/latest | jq -r '.tag_name')
  ver="${tag#v}"
  url="https://github.com/SagerNet/sing-box/releases/download/${tag}/sing-box-${ver}-linux-${SB_ARCH}.tar.gz"
  curl -fsSL "$url" -o /tmp/sing-box.tar.gz
  tar -xzf /tmp/sing-box.tar.gz -C /tmp
  install -m 0755 "/tmp/sing-box-${ver}-linux-${SB_ARCH}/sing-box" /usr/local/bin/sing-box
  rm -rf /tmp/sing-box.tar.gz "/tmp/sing-box-${ver}-linux-${SB_ARCH}"
  mkdir -p /etc/sing-box /var/lib/sing-box
  cat <<'UNIT' > /etc/systemd/system/sing-box.service
[Unit]
Description=sing-box service
Documentation=https://sing-box.sagernet.org
After=network.target nss-lookup.target network-online.target

[Service]
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE CAP_SYS_PTRACE CAP_DAC_READ_SEARCH
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE CAP_SYS_PTRACE CAP_DAC_READ_SEARCH
ExecStart=/usr/local/bin/sing-box -D /var/lib/sing-box -C /etc/sing-box run
ExecReload=/bin/kill -HUP $MAINPID
Restart=on-failure
RestartSec=10s
LimitNOFILE=infinity

[Install]
WantedBy=multi-user.target
UNIT
}

if ! command -v sing-box >/dev/null 2>&1; then
  if [ "$PKG_MGR" = "apt" ]; then
    mkdir -p /etc/apt/keyrings
    if curl -fsSL https://sing-box.app/gpg.key -o /etc/apt/keyrings/sagernet.asc && \
       chmod a+r /etc/apt/keyrings/sagernet.asc && \
       echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/sagernet.asc] https://deb.sagernet.org/ * *" > /etc/apt/sources.list.d/sagernet.list && \
       apt-get update -qq && \
       apt-get install -y -qq sing-box; then
      true
    else
      rm -f /etc/apt/sources.list.d/sagernet.list
      install_from_github
    fi
  else
    install_from_github
  fi
fi

SING_BOX_BIN=$(command -v sing-box)
SING_BOX_VER=$($SING_BOX_BIN version | head -n1 | awk '{print $NF}')

# 7. Re-check port after install (in case package post-install started default service)
PORT_IN_USE=$(ss -tulnp | grep -E "[:.]${LISTEN_PORT}[[:space:]]" | grep -v 'sing-box' || true)
if [ -n "$PORT_IN_USE" ]; then
  echo "ERROR: Port ${LISTEN_PORT} occupied: $PORT_IN_USE" >&2
  exit 1
fi

# 8. Open host firewall ports if UFW or firewalld is active
if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  ufw allow "${LISTEN_PORT}/tcp" >/dev/null
  ufw allow "${LISTEN_PORT}/udp" >/dev/null
  if [ "$ENABLE_HOP" = "true" ]; then
    ufw allow "${HOP_START}:${HOP_END}/udp" >/dev/null
  fi
fi
if command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then
  firewall-cmd --permanent --add-port="${LISTEN_PORT}/tcp" >/dev/null
  firewall-cmd --permanent --add-port="${LISTEN_PORT}/udp" >/dev/null
  if [ "$ENABLE_HOP" = "true" ]; then
    firewall-cmd --permanent --add-port="${HOP_START}-${HOP_END}/udp" >/dev/null
  fi
  firewall-cmd --reload >/dev/null
fi

# 9. Configure isolated non-destructive UDP port hopping (NEVER flush ruleset!)
HOP_METHOD="disabled"
if [ "$ENABLE_HOP" = "true" ]; then
  mkdir -p /etc/nftables.d
  cat <<EOF > /etc/nftables.d/singbox-hy2-hop.nft
table inet singbox_hy2_hop {
  chain prerouting {
    type nat hook prerouting priority dstnat; policy accept;
    udp dport ${HOP_START}-${HOP_END} redirect to :${LISTEN_PORT}
  }
}
EOF
  if nft delete table inet singbox_hy2_hop 2>/dev/null || true; nft -f /etc/nftables.d/singbox-hy2-hop.nft >/dev/null 2>&1; then
    HOP_METHOD="nftables"
    cat <<'EOF' > /etc/systemd/system/sing-box-hy2-hop.service
[Unit]
Description=sing-box Hysteria2 UDP port hopping rules
After=network.target nftables.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'nft delete table inet singbox_hy2_hop 2>/dev/null || true; exec nft -f /etc/nftables.d/singbox-hy2-hop.nft'
ExecStop=/bin/sh -c 'nft delete table inet singbox_hy2_hop 2>/dev/null || true'

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable --now sing-box-hy2-hop >/dev/null 2>&1 || true
  elif command -v iptables >/dev/null 2>&1; then
    HOP_METHOD="iptables"
    iptables -t nat -C PREROUTING -p udp --dport "${HOP_START}:${HOP_END}" -j REDIRECT --to-ports "${LISTEN_PORT}" 2>/dev/null || \
      iptables -t nat -A PREROUTING -p udp --dport "${HOP_START}:${HOP_END}" -j REDIRECT --to-ports "${LISTEN_PORT}"
  else
    echo "ERROR: Neither nftables nor iptables succeeded for UDP port hopping." >&2
    exit 1
  fi
fi

# 10. Detect IPv6 availability to prevent dual-stack bind failure on IPv4-only kernels
LISTEN_ADDR="0.0.0.0"
if [ "$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null || echo 1)" = "0" ] && \
   ip -6 addr show scope link >/dev/null 2>&1; then
  LISTEN_ADDR="::"
fi

# 11. Verify Reality camouflage SNI supporting TLSv1.3 + ALPN h2
SNI=""
for candidate in www.microsoft.com itunes.apple.com swdist.apple.com addons.mozilla.org; do
  OUT=$(timeout 8 openssl s_client -connect "${candidate}:443" -servername "${candidate}" -tls1_3 -alpn h2 </dev/null 2>/dev/null || true)
  if echo "$OUT" | grep -q "TLSv1.3" && echo "$OUT" | grep -q "ALPN protocol: h2"; then
    SNI="$candidate"
    break
  fi
done
if [ -z "$SNI" ]; then
  echo "ERROR: Failed to verify TLS 1.3 + h2 SNI candidate" >&2
  exit 1
fi

# 12. Generate fresh credentials and self-signed ECDSA cert for Hysteria2
mkdir -p /etc/sing-box
UUID=$($SING_BOX_BIN generate uuid)
KEYPAIR=$($SING_BOX_BIN generate reality-keypair)
PRIV_KEY=$(echo "$KEYPAIR" | awk '/PrivateKey:/ {print $2}')
PUB_KEY=$(echo "$KEYPAIR" | awk '/PublicKey:/ {print $2}')
SHORT_ID=$(openssl rand -hex 8)
HY2_PASS=$(openssl rand -hex 16)

openssl req -x509 -nodes -newkey ec:<(openssl ecparam -name prime256v1) \
  -keyout /etc/sing-box/hy2.key -out /etc/sing-box/hy2.crt \
  -subj "/CN=${HY2_SNI}" -days 3650 2>/dev/null

if id -u sing-box >/dev/null 2>&1; then
  chown -R sing-box:sing-box /etc/sing-box
fi
chmod 600 /etc/sing-box/hy2.key
chmod 644 /etc/sing-box/hy2.crt

# 13. Write /etc/sing-box/config.json (modern route action: sniff; fallback for <1.11)
write_config_modern() {
  cat <<EOF > /etc/sing-box/config.json
{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "inbounds": [
    {
      "type": "vless",
      "tag": "vless-reality-in",
      "listen": "${LISTEN_ADDR}",
      "listen_port": ${LISTEN_PORT},
      "users": [
        {
          "uuid": "${UUID}",
          "flow": "xtls-rprx-vision"
        }
      ],
      "tls": {
        "enabled": true,
        "server_name": "${SNI}",
        "reality": {
          "enabled": true,
          "handshake": {
            "server": "${SNI}",
            "server_port": 443
          },
          "private_key": "${PRIV_KEY}",
          "short_id": [
            "${SHORT_ID}"
          ]
        }
      }
    },
    {
      "type": "hysteria2",
      "tag": "hy2-in",
      "listen": "${LISTEN_ADDR}",
      "listen_port": ${LISTEN_PORT},
      "users": [
        {
          "password": "${HY2_PASS}"
        }
      ],
      "masquerade": "https://${HY2_SNI}",
      "tls": {
        "enabled": true,
        "certificate_path": "/etc/sing-box/hy2.crt",
        "key_path": "/etc/sing-box/hy2.key"
      }
    }
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ],
  "route": {
    "rules": [
      {
        "action": "sniff"
      }
    ],
    "final": "direct"
  }
}
EOF
}

write_config_legacy() {
  cat <<EOF > /etc/sing-box/config.json
{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "inbounds": [
    {
      "type": "vless",
      "tag": "vless-reality-in",
      "listen": "${LISTEN_ADDR}",
      "listen_port": ${LISTEN_PORT},
      "sniff": true,
      "users": [
        {
          "uuid": "${UUID}",
          "flow": "xtls-rprx-vision"
        }
      ],
      "tls": {
        "enabled": true,
        "server_name": "${SNI}",
        "reality": {
          "enabled": true,
          "handshake": {
            "server": "${SNI}",
            "server_port": 443
          },
          "private_key": "${PRIV_KEY}",
          "short_id": [
            "${SHORT_ID}"
          ]
        }
      }
    },
    {
      "type": "hysteria2",
      "tag": "hy2-in",
      "listen": "${LISTEN_ADDR}",
      "listen_port": ${LISTEN_PORT},
      "sniff": true,
      "users": [
        {
          "password": "${HY2_PASS}"
        }
      ],
      "masquerade": "https://${HY2_SNI}",
      "tls": {
        "enabled": true,
        "certificate_path": "/etc/sing-box/hy2.crt",
        "key_path": "/etc/sing-box/hy2.key"
      }
    }
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ],
  "route": {
    "final": "direct"
  }
}
EOF
}

write_config_modern
if ! $SING_BOX_BIN check -c /etc/sing-box/config.json >/dev/null 2>&1; then
  write_config_legacy
  $SING_BOX_BIN check -c /etc/sing-box/config.json
fi

if id -u sing-box >/dev/null 2>&1; then
  chown sing-box:sing-box /etc/sing-box/config.json
fi
chmod 640 /etc/sing-box/config.json

# 14. Start and verify systemd service
systemctl daemon-reload
systemctl enable sing-box >/dev/null 2>&1
systemctl restart sing-box
sleep 2

if [ "$(systemctl is-active sing-box)" != "active" ]; then
  journalctl -u sing-box -n 30 --no-pager >&2
  exit 1
fi

if ! ss -tulnp | grep -qE "tcp.*:${LISTEN_PORT}[[:space:]].*sing-box" || ! ss -tulnp | grep -qE "udp.*:${LISTEN_PORT}[[:space:]].*sing-box"; then
  ss -tulnp >&2
  exit 1
fi

# 15. Detect public IPv4 cloud-agnostically
EXTERNAL_IP="${PUBLIC_IP}"
if [ -z "$EXTERNAL_IP" ]; then
  for endpoint in https://api.ipify.org https://ifconfig.me/ip https://icanhazip.com; do
    CAND=$(curl -4 -fsSL --max-time 6 "$endpoint" 2>/dev/null | tr -d '[:space:]' || true)
    if [[ "$CAND" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      EXTERNAL_IP="$CAND"
      break
    fi
  done
fi
if [ -z "$EXTERNAL_IP" ]; then
  echo "ERROR: Unable to detect public IPv4; re-run with PUBLIC_IP=<ip>" >&2
  exit 1
fi

# 16. End-to-end smoke tests (VLESS, Hy2, and Hy2 Hop when enabled)
TEST_HOP_PORT=$(( (HOP_START + HOP_END) / 2 ))
VLESS_PID=""
HY2_PID=""
HY2_HOP_PID=""
cleanup() {
  [ -n "$VLESS_PID" ] && kill "$VLESS_PID" 2>/dev/null || true
  [ -n "$HY2_PID" ] && kill "$HY2_PID" 2>/dev/null || true
  [ -n "$HY2_HOP_PID" ] && kill "$HY2_HOP_PID" 2>/dev/null || true
  rm -f /tmp/test-vless.json /tmp/test-hy2.json /tmp/test-hy2-hop.json
}
trap cleanup EXIT

run_e2e_suite() {
  local target_ip="$1"
  cat <<EOF > /tmp/test-vless.json
{
  "log": {"level": "error"},
  "inbounds": [{"type": "socks", "tag": "socks-in", "listen": "127.0.0.1", "listen_port": 10811}],
  "outbounds": [{
    "type": "vless",
    "tag": "proxy",
    "server": "${target_ip}",
    "server_port": ${LISTEN_PORT},
    "uuid": "${UUID}",
    "flow": "xtls-rprx-vision",
    "packet_encoding": "xudp",
    "tls": {
      "enabled": true,
      "server_name": "${SNI}",
      "utls": {"enabled": true, "fingerprint": "chrome"},
      "reality": {"enabled": true, "public_key": "${PUB_KEY}", "short_id": "${SHORT_ID}"}
    }
  }],
  "route": {"final": "proxy"}
}
EOF

  cat <<EOF > /tmp/test-hy2.json
{
  "log": {"level": "error"},
  "inbounds": [{"type": "socks", "tag": "socks-in", "listen": "127.0.0.1", "listen_port": 10812}],
  "outbounds": [{
    "type": "hysteria2",
    "tag": "proxy",
    "server": "${target_ip}",
    "server_port": ${LISTEN_PORT},
    "password": "${HY2_PASS}",
    "tls": {"enabled": true, "server_name": "${HY2_SNI}", "insecure": true}
  }],
  "route": {"final": "proxy"}
}
EOF

  $SING_BOX_BIN run -c /tmp/test-vless.json >/dev/null 2>&1 &
  VLESS_PID=$!
  $SING_BOX_BIN run -c /tmp/test-hy2.json >/dev/null 2>&1 &
  HY2_PID=$!

  if [ "$ENABLE_HOP" = "true" ]; then
    cat <<EOF > /tmp/test-hy2-hop.json
{
  "log": {"level": "error"},
  "inbounds": [{"type": "socks", "tag": "socks-in", "listen": "127.0.0.1", "listen_port": 10813}],
  "outbounds": [{
    "type": "hysteria2",
    "tag": "proxy",
    "server": "${target_ip}",
    "server_port": ${TEST_HOP_PORT},
    "password": "${HY2_PASS}",
    "tls": {"enabled": true, "server_name": "${HY2_SNI}", "insecure": true}
  }],
  "route": {"final": "proxy"}
}
EOF
    $SING_BOX_BIN run -c /tmp/test-hy2-hop.json >/dev/null 2>&1 &
    HY2_HOP_PID=$!
  fi
  sleep 2

  VLESS_HTTP=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 8 --socks5-hostname 127.0.0.1:10811 https://www.google.com/generate_204 || echo "000")
  HY2_HTTP=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 8 --socks5-hostname 127.0.0.1:10812 https://www.google.com/generate_204 || echo "000")
  if [ "$ENABLE_HOP" = "true" ]; then
    HY2_HOP_HTTP=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 8 --socks5-hostname 127.0.0.1:10813 https://www.google.com/generate_204 || echo "000")
  else
    HY2_HOP_HTTP="skipped"
  fi

  [ -n "$VLESS_PID" ] && kill "$VLESS_PID" 2>/dev/null || true
  [ -n "$HY2_PID" ] && kill "$HY2_PID" 2>/dev/null || true
  [ -n "$HY2_HOP_PID" ] && kill "$HY2_HOP_PID" 2>/dev/null || true
  VLESS_PID=""; HY2_PID=""; HY2_HOP_PID=""
}

HAIRPIN_BLOCKED="false"
run_e2e_suite "$EXTERNAL_IP"
if [ "$VLESS_HTTP" != "204" ] || [ "$HY2_HTTP" != "204" ] || { [ "$ENABLE_HOP" = "true" ] && [ "$HY2_HOP_HTTP" != "204" ]; }; then
  HAIRPIN_BLOCKED="true"
  run_e2e_suite "127.0.0.1"
fi

if [ "$VLESS_HTTP" != "204" ] || [ "$HY2_HTTP" != "204" ] || { [ "$ENABLE_HOP" = "true" ] && [ "$HY2_HOP_HTTP" != "204" ]; }; then
  echo "ERROR: E2E check failed: vless=${VLESS_HTTP}, hy2=${HY2_HTTP}, hy2_hop=${HY2_HOP_HTTP}" >&2
  journalctl -u sing-box -n 30 --no-pager >&2
  exit 1
fi

VLESS_URI="vless://${UUID}@${EXTERNAL_IP}:${LISTEN_PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${SNI}&fp=chrome&pbk=${PUB_KEY}&sid=${SHORT_ID}&type=tcp#${NODE_PREFIX_SAFE}-VLESS-Reality"
if [ "$ENABLE_HOP" = "true" ]; then
  HY2_URI="hysteria2://${HY2_PASS}@${EXTERNAL_IP}:${LISTEN_PORT}?mport=${HOP_START}-${HOP_END}&sni=${HY2_SNI}&insecure=1#${NODE_PREFIX_SAFE}-Hysteria2-Hop"
  HOP_RANGE_OUT="${HOP_START}-${HOP_END}"
else
  HY2_URI="hysteria2://${HY2_PASS}@${EXTERNAL_IP}:${LISTEN_PORT}?sni=${HY2_SNI}&insecure=1#${NODE_PREFIX_SAFE}-Hysteria2"
  HOP_RANGE_OUT="disabled"
fi

jq -n \
  --arg external_ip "$EXTERNAL_IP" \
  --arg listen_port "$LISTEN_PORT" \
  --arg listen_addr "$LISTEN_ADDR" \
  --arg sni "$SNI" \
  --arg uuid "$UUID" \
  --arg public_key "$PUB_KEY" \
  --arg short_id "$SHORT_ID" \
  --arg hy2_password "$HY2_PASS" \
  --arg hy2_sni "$HY2_SNI" \
  --arg hop_range "$HOP_RANGE_OUT" \
  --arg hop_method "$HOP_METHOD" \
  --arg sing_box_version "$SING_BOX_VER" \
  --arg bbr "$BBR_STATUS" \
  --arg hairpin_blocked "$HAIRPIN_BLOCKED" \
  --arg vless_e2e_http "$VLESS_HTTP" \
  --arg hy2_e2e_http "$HY2_HTTP" \
  --arg hy2_hop_e2e_http "$HY2_HOP_HTTP" \
  --arg vless_uri "$VLESS_URI" \
  --arg hy2_uri "$HY2_URI" \
  '{
    external_ip: $external_ip,
    listen_port: ($listen_port | tonumber),
    listen_addr: $listen_addr,
    sni: $sni,
    uuid: $uuid,
    public_key: $public_key,
    short_id: $short_id,
    hy2_password: $hy2_password,
    hy2_sni: $hy2_sni,
    hop_range: $hop_range,
    hop_method: $hop_method,
    sing_box_version: $sing_box_version,
    bbr: $bbr,
    hairpin_blocked: ($hairpin_blocked == "true"),
    vless_e2e_http: $vless_e2e_http,
    hy2_e2e_http: $hy2_e2e_http,
    hy2_hop_e2e_http: $hy2_hop_e2e_http,
    vless_uri: $vless_uri,
    hy2_uri: $hy2_uri
  }'
