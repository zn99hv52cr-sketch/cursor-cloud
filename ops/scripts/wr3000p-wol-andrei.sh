#!/bin/sh
# WR3000P: Wake-on-LAN → Andrei-PC (LAN broadcast).
# Config: /etc/wol-andrei.conf  (MAC=.. HOST=..)
PATH=/usr/sbin:/usr/bin:/sbin:/bin
CFG=/etc/wol-andrei.conf
IFACE="${WOL_IFACE:-br-lan}"

[ -f "$CFG" ] && . "$CFG"
[ -n "$WOL_IFACE" ] && IFACE="$WOL_IFACE"

discover_mac() {
	want=$(echo "${HOST:-andrei}" | tr 'A-Z' 'a-z')
	while read -r _ mac _ host _; do
		[ -z "$mac" ] && continue
		h=$(echo "$host" | tr 'A-Z' 'a-z')
		case "$h" in
			*andrei-pc*|*andrei*pc*|desktop-r9kjqsm*|*$want*)
				echo "$mac"
				return 0
				;;
		esac
	done < /tmp/dhcp.leases 2>/dev/null

	# Static dhcp.@host
	idx=0
	while [ "$idx" -lt 32 ]; do
		n=$(uci -q get "dhcp.@host[$idx].name" | tr 'A-Z' 'a-z')
		m=$(uci -q get "dhcp.@host[$idx].mac")
		idx=$((idx + 1))
		[ -z "$m" ] && [ -z "$n" ] && continue
		case "$n" in
			*andrei-pc*|*andrei*pc*|*$want*)
				echo "$m"
				return 0
				;;
		esac
	done
	return 1
}

[ -n "$MAC" ] || MAC=$(discover_mac) || true
[ -n "$MAC" ] || {
	echo "NO_MAC: set MAC=aa:bb:cc:dd:ee:ff in $CFG"
	exit 2
}

MAC=$(echo "$MAC" | tr 'A-Z' 'a-z' | tr '-' ':')

if command -v etherwake >/dev/null 2>&1; then
	etherwake -i "$IFACE" "$MAC"
elif command -v wol >/dev/null 2>&1; then
	wol -i 192.168.1.255 "$MAC"
elif command -v python3 >/dev/null 2>&1; then
	python3 - "$MAC" <<'PY'
import sys, socket, re
mac = re.sub(r"[^0-9a-f]", "", sys.argv[1].lower())
assert len(mac) == 12
payload = bytes.fromhex("ff" * 6 + mac * 16)
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
for dest in ("255.255.255.255", "192.168.1.255"):
    s.sendto(payload, (dest, 9))
print("sent", sys.argv[1])
PY
else
	echo "NEED_PKG: apk add etherwake"
	exit 3
fi

echo "WOL_OK mac=$MAC host=${HOST:-andrei-pc} if=$IFACE"
logger -t wol-andrei "sent $MAC"
exit 0
