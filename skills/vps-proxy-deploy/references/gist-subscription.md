# Private GitHub Gist Subscription & Multi-Cloud Firewall Notes

## 1. Why Secret GitHub Gist (Instead of Third-Party Subconverters)

- **Zero credential leakage**: Never paste proxy credentials or private Gist URLs into public online subscription converters (`subconverter` backends see your server IP, UUID, Reality keys, and passwords).
- **Fixed always-latest URL**: Omitting the commit SHA from the raw Gist URL ensures updates keep the exact same link for all clients:
  ```text
  https://gist.githubusercontent.com/<GITHUB_USERNAME>/<GIST_ID>/raw/clash.yaml
  ```
- **Unlisted privacy**: A Secret Gist (`"public": false`) is not indexed in search engines or public profiles.

---

## 2. Create or Update a Secret Gist via `gh` CLI

### Prerequisites

```bash
gh auth status   # Must show token scope includes 'gist'
```

### Create a New Secret Gist

> Strictly omit `--public`. Do NOT store the rendered YAML inside any Git repo.

```bash
gh gist create /tmp/clash.yaml --desc "Private Clash Mihomo Subscription"
```

Verify `"public": false` immediately:

```bash
gh api gists/<GIST_ID> --jq "{id: .id, public: .public, html_url: .html_url}"
```

### Update an Existing Gist Non-Interactively (Same Fixed URL)

Build a JSON patch payload outside any Git repo and send via `PATCH`:

```bash
node -e '
const fs = require("fs");
const content = fs.readFileSync("/tmp/clash.yaml", "utf8");
fs.writeFileSync("/tmp/gist_patch.json", JSON.stringify({
  description: "Private Clash Mihomo Subscription",
  files: { "clash.yaml": { content } }
}));
'

gh api --method PATCH gists/<GIST_ID> --input /tmp/gist_patch.json --jq "{id: .id, public: .public, updated_at: .updated_at}"
rm -f /tmp/gist_patch.json
```

### CDN Cache Notice

`gist.githubusercontent.com` serves unversioned raw URLs behind a **5-minute Fastly CDN cache** (`Cache-Control: max-age=300`). After running `PATCH`, wait up to 5 minutes before refreshing the subscription in Clash if you want the unversioned URL to reflect the latest edit.

---

## 3. Cloud Provider Firewall Checklist

`setup-sing-box.sh` opens host firewalls (`ufw` / `firewalld`) automatically, but **cloud control-plane security groups / VPC firewalls** must also allow:

- `TCP 443` (VLESS-Reality)
- `UDP 443` (Hysteria2 base port)
- `UDP 20000-50000` (Hysteria2 port hopping)

| Cloud Provider | Where to Open Ports | Notes |
|---|---|---|
| **Google Cloud (GCP)** | VPC Network -> Firewall (`--rules=tcp:443,udp:443,udp:20000-50000` with `--target-tags`) | Always Free `e2-micro` requires `us-west1`/`us-central1`/`us-east1`, `pd-standard` <= 30 GB, `STANDARD` network tier (200 GB/mo free egress). Paid `PREMIUM` tier uses Google global backbone. |
| **AWS EC2 / Lightsail** | Security Group / Lightsail Networking firewall | Ensure inbound `TCP 443`, `UDP 443`, `UDP 20000-50000` from `0.0.0.0/0`. |
| **Oracle Cloud (OCI)** | VCN -> Subnet Security List (Ingress Rules) | OCI Ubuntu/Debian images also ship restrictive `iptables` rules by default; `setup-sing-box.sh` uses `nftables`, verify `iptables -L INPUT` if traffic drops. |
| **Vultr / DigitalOcean / Hetzner / Alibaba Intl** | Cloud Firewall / Security Group (if attached) | Many bare instances have no upstream firewall unless one is attached in the panel. |
