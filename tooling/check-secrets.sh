#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

python3 - "$REPO_ROOT" <<'PYEOF'
import os
import re
import sys

repo_root = sys.argv[1]
violations = []
scanned = 0

token_patterns = [
    ("Private Key Header", re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----")),
    ("GitHub Token", re.compile(r"(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}")),
    ("OpenAI-style Key", re.compile(r"(?<![A-Za-z0-9])sk-[A-Za-z0-9]{16,}")),
    ("Google API Key", re.compile(r"AIza[0-9A-Za-z_-]{30,}")),
    ("AWS Access Key", re.compile(r"AKIA[0-9A-Z]{16}")),
    ("Secret Gist URL", re.compile(r"https?://gist\.github(usercontent)?\.com/[^/\s]+/[0-9a-fA-F]{20,40}")),
    ("GCP Billing Account ID", re.compile(r"(?<![0-9A-F-])[0-9A-F]{6}-[0-9A-F]{6}-[0-9A-F]{6}(?![0-9A-F-])")),
]

uuid_re = re.compile(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
ip_re = re.compile(r"(?<![0-9.])(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(?![0-9.])")
email_re = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")

allowed_dns = {"1.1.1.1", "1.0.0.1", "8.8.8.8", "8.8.4.4", "9.9.9.9", "223.5.5.5", "223.6.6.6", "119.29.29.29"}

def allowed_ip(a, b, c, d):
    if max(a, b, c, d) > 255:
        return True
    if a in (0, 10, 127) or a >= 240:
        return True
    if a == 172 and 16 <= b <= 31:
        return True
    if a == 192 and b == 168:
        return True
    if a == 100 and 64 <= b <= 127:
        return True
    if a == 198 and b in (18, 19):
        return True
    if a == 169 and b == 254:
        return True
    if (a, b, c) in ((192, 0, 2), (198, 51, 100), (203, 0, 113)):
        return True
    return f"{a}.{b}.{c}.{d}" in allowed_dns

for root, dirs, files in os.walk(repo_root):
    dirs[:] = [d for d in dirs if d != ".git"]
    for fname in files:
        if fname in ("check-secrets.ps1", "check-secrets.sh"):
            continue
        full = os.path.join(root, fname)
        rel = os.path.relpath(full, repo_root)
        try:
            with open(full, "r", encoding="utf-8") as f:
                lines = f.readlines()
        except (UnicodeDecodeError, OSError):
            continue
        scanned += 1
        for idx, line in enumerate(lines, 1):
            for name, pat in token_patterns:
                m = pat.search(line)
                if m:
                    violations.append(f"{rel}:{idx} [{name}] -> {m.group(0)}")
            for m in uuid_re.finditer(line):
                if m.group(0) != "00000000-0000-0000-0000-000000000000":
                    violations.append(f"{rel}:{idx} [UUID] -> {m.group(0)}")
            for m in ip_re.finditer(line):
                a, b, c, d = map(int, m.groups())
                if not allowed_ip(a, b, c, d):
                    violations.append(f"{rel}:{idx} [Public IPv4] -> {m.group(0)}")
            for m in email_re.finditer(line):
                if not re.search(r"@(cn\.mrs|example\.(com|org|net)|users\.noreply\.github\.com)$", m.group(0)):
                    violations.append(f"{rel}:{idx} [Email] -> {m.group(0)}")

if violations:
    print("SECRET CHECK FAILED! Potential sensitive items found:", file=sys.stderr)
    for v in violations:
        print(f"  - {v}", file=sys.stderr)
    sys.exit(1)

print(f"SECRET CHECK PASSED: Scanned {scanned} files, 0 violations found.")
PYEOF
