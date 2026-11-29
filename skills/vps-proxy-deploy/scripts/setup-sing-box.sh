#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

HOP_START="${HOP_START:-20000}"
HOP_END="${HOP_END:-50000}"
HY2_SNI="${HY2_SNI:-www.bing.com}"

# 1. Add 1 GB swapfile on low-memory VMs (< 1500 MB RAM)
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

# 2. High-throughput TCP/UDP sysctl tuning (BBR + fq + 32MB buffers + MTU probing)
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

# 3. Install base packages
apt-get update -qq
apt-get install -y -qq curl openssl ca-certificates gnupg jq iproute2 nftables

# 4. Detect architecture and install official sing-box
UNAME_ARCH=$(uname -m)
case "$UNAME_ARCH" in
  x86_64|amd64) SB_ARCH="amd64" ;;
  aarch64|arm64) SB_ARCH="arm64" ;;
  *) echo "ERROR: Unsupported architecture: $UNAME_ARCH" >&2; exit 1 ;;
esac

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
fi

SING_BOX_BIN=$(command -v sing-box)
SING_BOX_VER=$($SING_BOX_BIN version | head -n1 | awk '{print $NF}')

# 5. Open host firewall ports if UFW or firewalld is active
if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  ufw allow 443/tcp >/dev/null
  ufw allow 443/udp >/dev/null
  ufw allow "${HOP_START}:${HOP_END}/udp" >/dev/null
fi
if command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then
  firewall-cmd --permanent --add-port=443/tcp >/dev/null
  firewall-cmd --permanent --add-port=443/udp >/dev/null
  firewall-cmd --permanent --add-port="${HOP_START}-${HOP_END}/udp" >/dev/null
  firewall-cmd --reload >/dev/null
fi

# 6. Configure persistent UDP port hopping (HOP_START-HOP_END -> 443)
HOP_METHOD="nftables"
cat <<EOF > /etc/nftables.conf
#!/usr/sbin/nft -f

flush ruleset

table inet hy2_hop {
  chain prerouting {
    type nat hook prerouting priority dstnat; policy accept;
    udp dport ${HOP_START}-${HOP_END} redirect to :443
  }
}
EOF
if nft -f /etc/nftables.conf >/dev/null 2>&1; then
  systemctl enable nftables >/dev/null 2>&1 || true
  systemctl restart nftables >/dev/null 2>&1 || true
else
  HOP_METHOD="iptables"
  if command -v iptables >/dev/null 2>&1; then
    iptables -t nat -C PREROUTING -p udp --dport "${HOP_START}:${HOP_END}" -j REDIRECT --to-ports 443 2>/dev/null || \
      iptables -t nat -A PREROUTING -p udp --dport "${HOP_START}:${HOP_END}" -j REDIRECT --to-ports 443
  fi
fi

# 7. Verify Reality camouflage SNI supporting TLSv1.3 + ALPN h2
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

# 8. Generate fresh credentials and self-signed ECDSA cert for Hysteria2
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

# 9. Write /etc/sing-box/config.json (modern route action: sniff; fallback for <1.11)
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
      "listen": "::",
      "listen_port": 443,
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
      "listen": "::",
      "listen_port": 443,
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
      "listen": "::",
      "listen_port": 443,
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
      "listen": "::",
      "listen_port": 443,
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

# 10. Start and verify systemd service
systemctl daemon-reload
systemctl enable sing-box >/dev/null 2>&1
systemctl restart sing-box
sleep 2

if [ "$(systemctl is-active sing-box)" != "active" ]; then
  journalctl -u sing-box -n 30 --no-pager >&2
  exit 1
fi

if ! ss -tulnp | grep -qE 'tcp.*:443.*sing-box' || ! ss -tulnp | grep -qE 'udp.*:443.*sing-box'; then
  ss -tulnp >&2
  exit 1
fi

# 11. Detect public IPv4 cloud-agnostically
EXTERNAL_IP="${PUBLIC_IP:-}"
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

# 12. End-to-end smoke tests (VLESS:443, Hy2:443, Hy2:hopped_port)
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
    "server_port": 443,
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
    "server_port": 443,
    "password": "${HY2_PASS}",
    "tls": {"enabled": true, "server_name": "${HY2_SNI}", "insecure": true}
  }],
  "route": {"final": "proxy"}
}
EOF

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

  $SING_BOX_BIN run -c /tmp/test-vless.json >/dev/null 2>&1 &
  VLESS_PID=$!
  $SING_BOX_BIN run -c /tmp/test-hy2.json >/dev/null 2>&1 &
  HY2_PID=$!
  $SING_BOX_BIN run -c /tmp/test-hy2-hop.json >/dev/null 2>&1 &
  HY2_HOP_PID=$!
  sleep 2

  VLESS_HTTP=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 8 --socks5-hostname 127.0.0.1:10811 https://www.google.com/generate_204 || echo "000")
  HY2_HTTP=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 8 --socks5-hostname 127.0.0.1:10812 https://www.google.com/generate_204 || echo "000")
  HY2_HOP_HTTP=$(curl -sS -o /dev/null -w "%{http_code}" --max-time 8 --socks5-hostname 127.0.0.1:10813 https://www.google.com/generate_204 || echo "000")

  kill "$VLESS_PID" "$HY2_PID" "$HY2_HOP_PID" 2>/dev/null || true
  VLESS_PID=""; HY2_PID=""; HY2_HOP_PID=""
}

HAIRPIN_BLOCKED="false"
run_e2e_suite "$EXTERNAL_IP"
if [ "$VLESS_HTTP" != "204" ] || [ "$HY2_HTTP" != "204" ]; then
  HAIRPIN_BLOCKED="true"
  run_e2e_suite "127.0.0.1"
fi

if [ "$VLESS_HTTP" != "204" ] || [ "$HY2_HTTP" != "204" ]; then
  echo "ERROR: E2E check failed: vless=${VLESS_HTTP}, hy2=${HY2_HTTP}, hy2_hop=${HY2_HOP_HTTP}" >&2
  journalctl -u sing-box -n 30 --no-pager >&2
  exit 1
fi

jq -n \
  --arg external_ip "$EXTERNAL_IP" \
  --arg sni "$SNI" \
  --arg uuid "$UUID" \
  --arg public_key "$PUB_KEY" \
  --arg short_id "$SHORT_ID" \
  --arg hy2_password "$HY2_PASS" \
  --arg hy2_sni "$HY2_SNI" \
  --arg hop_range "${HOP_START}-${HOP_END}" \
  --arg hop_method "$HOP_METHOD" \
  --arg sing_box_version "$SING_BOX_VER" \
  --arg bbr "$BBR_STATUS" \
  --arg hairpin_blocked "$HAIRPIN_BLOCKED" \
  --arg vless_e2e_http "$VLESS_HTTP" \
  --arg hy2_e2e_http "$HY2_HTTP" \
  --arg hy2_hop_e2e_http "$HY2_HOP_HTTP" \
  '{
    external_ip: $external_ip,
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
    hy2_hop_e2e_http: $hy2_hop_e2e_http
  }'
