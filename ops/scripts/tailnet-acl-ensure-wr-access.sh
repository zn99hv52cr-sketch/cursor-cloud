#!/usr/bin/env bash
# Дописать ACL: tag:cursor-cloud → WR/TR ssh и :2222 (нужен TAILSCALE_API_KEY в Environment).
set -euo pipefail
KEY="${TAILSCALE_API_KEY:-}"
[ -n "$KEY" ] || { echo "TAILSCALE_API_KEY not set"; exit 2; }
API="https://api.tailscale.com/api/v2/tailnet/-/acl"
HDR=/tmp/tailscale-acl-hdr.$$
POLIN=/tmp/tailscale-acl-in.$$
POLOUT=/tmp/tailscale-acl-out.$$
trap 'rm -f "$HDR" "$POLIN" "$POLOUT"' EXIT

curl -fsS -u "$KEY:" -H "Accept: application/json" -D "$HDR" "$API" -o "$POLIN"
ETAG=$(sed -n 's/^[Ee]tag: *"\?\([^"]*\)"\?\r\?$/\1/p' "$HDR" | head -1)
[ -n "$ETAG" ] || { echo "no ETag"; exit 3; }

python3 - "$POLIN" "$POLOUT" <<'PY'
import json, sys
inp, outp = sys.argv[1], sys.argv[2]
with open(inp) as f:
    data = json.load(f)

def ssh_ok(rules):
    for r in rules or []:
        if r.get("action") != "accept":
            continue
        src = set(r.get("src") or [])
        dst = " ".join(str(x) for x in (r.get("dst") or []))
        if "cursor-cloud" in src and ("100.104.207.62" in dst or "wr3000" in dst.lower()):
            return True
    return False

def acl2222_ok(acls):
    for r in acls or []:
        if r.get("action") != "accept":
            continue
        src = set(r.get("src") or [])
        for d in r.get("dst") or []:
            if ":2222" in str(d) and "cursor-cloud" in src:
                return True
    return False

changed = False
data.setdefault("ssh", [])
data.setdefault("acls", [])

if not ssh_ok(data["ssh"]):
    data["ssh"].append({
        "action": "accept",
        "src": ["tag:cursor-cloud", "100.66.76.102"],
        "dst": ["cudy-wr3000p", "100.104.207.62", "tag:tr3000", "cudy-tr3000"],
        "users": ["root", "autogroup:nonroot"],
    })
    changed = True

if not acl2222_ok(data["acls"]):
    data["acls"].append({
        "action": "accept",
        "src": ["tag:cursor-cloud", "100.66.76.102"],
        "dst": [
            "cudy-wr3000p:2222", "100.104.207.62:2222",
            "cudy-tr3000:2222", "100.81.160.52:2222",
        ],
    })
    changed = True

if not changed:
    open(outp, "w").write("NOCHANGE")
else:
    with open(outp, "w") as f:
        json.dump(data, f, indent=2)
PY

if [ "$(cat "$POLOUT")" = "NOCHANGE" ]; then
	echo "ACL already OK"
	exit 0
fi

curl -fsS -u "$KEY:" -X POST -H "Content-Type: application/json" -H "If-Match: $ETAG" \
	--data-binary @"$POLOUT" "$API" >/dev/null
echo "ACL patched"
exit 0