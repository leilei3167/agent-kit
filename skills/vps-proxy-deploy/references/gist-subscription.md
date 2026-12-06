# Clash Subscription Delivery Modes

Choose the delivery mode that fits the user's environment and tooling. Never run proxy credentials through third-party public subscription converters (`subconverter`).

---

## Mode A: Secret GitHub Gist (Recommended for Multi-Device & Sharing)

- **Privacy**: Secret Gists (`"public": false`) are unlisted and unindexed.
- **Fixed Always-Latest URL**: Omit the commit SHA so future edits propagate without changing the subscription URL:
  ```text
  https://gist.githubusercontent.com/<GITHUB_USERNAME>/<GIST_ID>/raw/clash.yaml
  ```

### Prerequisites

```bash
gh auth status   # Token scopes must include 'gist'
```

### Create a New Secret Gist

> Strictly omit `--public`, and stage `/tmp/clash.yaml` outside any Git repository.

```bash
gh gist create /tmp/clash.yaml --desc "Private Clash Mihomo Subscription"
```

Verify `"public": false` immediately:

```bash
gh api gists/<GIST_ID> --jq "{id: .id, public: .public, html_url: .html_url}"
```

### Update / Merge Into an Existing Gist Non-Interactively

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

`gist.githubusercontent.com` serves unversioned raw URLs behind a **5-minute Fastly CDN cache** (`Cache-Control: max-age=300`). After updating via `PATCH`, wait up to 5 minutes before refreshing in Clash.

---

## Mode B: Temporary Local LAN HTTP Subscription (Zero GitHub Needed)

Best when the user has no `gh` CLI / GitHub account and wants to import a full YAML profile onto a phone or tablet on the same Wi-Fi without exposing credentials over the public internet:

1. Determine the host's real LAN IPv4 (e.g., `192.168.x.x` via `ipconfig` / `ifconfig` — ignore loopback and virtual adapters).
2. Launch a temporary HTTP server in the background (Node.js or Python) bound to `0.0.0.0:18765` (fallback `18766`, `18767`, `0`):
   - Generate a random 24-char hex `<TOKEN>` and serve **ONLY** `GET` & `HEAD` on `/<TOKEN>/clash.yaml` with `Content-Type: text/yaml; charset=utf-8` and `Cache-Control: no-store`.
   - Return `404 Not Found` for all other paths (no directory listing!).
3. Verify `HEAD` (`200 OK`), `GET` (`200 OK`), and `/` (`404`).
4. Deliver `http://<LAN_IP>:<PORT>/<TOKEN>/clash.yaml` (plus `127.0.0.1` for local PC import).
5. **Stop the temporary server immediately** once the user confirms import on their devices. (If a phone times out, check Windows Defender Firewall private-network inbound port or router AP isolation.)

---

## Mode C: Local YAML File + Direct Share URIs

When neither Gist nor LAN HTTP is desired:
1. Save the rendered Clash YAML to a safe non-Git path (e.g., scratch/desktop) and provide the clickable file path for local import.
2. Also display the `vless_uri` and `hy2_uri` returned by `setup-sing-box.sh` so the user can import individual nodes via clipboard in Clash, v2rayN, Shadowrocket, or FlClash.
