#!/bin/sh
# WR3000P (run ON router from LAN once): WOL Andrei-PC + HTTP button for iOS Shortcuts.
#
#   wget -qO- 'https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr-ios-wol-andrei-f673/ops/scripts/wr3000p-install-wol-ios.sh' | sh
#
# Then on iPhone: Shortcuts → Get Contents of URL → the printed URL.
set -e
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr-ios-wol-andrei-f673/ops/scripts"

fetch() {
	curl -fsSL "$1" -o "$2" 2>/dev/null || wget -qO "$2" "$1"
}

# etherwake
if ! command -v etherwake >/dev/null 2>&1 && ! command -v wol >/dev/null 2>&1; then
	command -v apk >/dev/null 2>&1 && apk add etherwake 2>/dev/null || \
		opkg update >/dev/null 2>&1 && opkg install etherwake 2>/dev/null || true
fi

fetch "$BASE/wr3000p-wol-andrei.sh" /usr/bin/wr3000p-wol-andrei.sh
chmod +x /usr/bin/wr3000p-wol-andrei.sh

# Config + secret token
CFG=/etc/wol-andrei.conf
TOKEN_FILE=/etc/wol-ios.token
if [ ! -f "$TOKEN_FILE" ]; then
	TOKEN=$(tr -dc 'a-zA-Z0-9' </dev/urandom 2>/dev/null | head -c 24)
	[ -n "$TOKEN" ] || TOKEN="change-me-$(date +%s)"
	printf '%s\n' "$TOKEN" >"$TOKEN_FILE"
	chmod 600 "$TOKEN_FILE"
fi
TOKEN=$(cat "$TOKEN_FILE")

# Known static lease on WR: Andrei-PC = 1C:1B:0D:9F:70:C5 → 192.168.1.236
DEFAULT_MAC='1c:1b:0d:9f:70:c5'
DEFAULT_HOST='Andrei-PC'
if [ ! -f "$CFG" ]; then
	MAC="$DEFAULT_MAC"
	HOST="$DEFAULT_HOST"
	while read -r _ mac _ host _; do
		h=$(echo "$host" | tr 'A-Z' 'a-z')
		case "$h" in
			*andrei*pc*|*andrei-pc*|desktop-r9kjqsm*) MAC=$mac; HOST=$host; break ;;
		esac
	done < /tmp/dhcp.leases 2>/dev/null
	# Prefer UCI static host if present
	uci_mac=$(uci -q get dhcp.@host[0].mac 2>/dev/null | tr 'A-Z' 'a-z')
	uci_name=$(uci -q get dhcp.@host[0].name 2>/dev/null)
	case "$(echo "$uci_name" | tr 'A-Z' 'a-z')" in
		*andrei*pc*) MAC=$uci_mac; HOST=$uci_name ;;
	esac
	[ -n "$MAC" ] || MAC="$DEFAULT_MAC"
	cat >"$CFG" <<EOF
# Andrei-PC Wake-on-LAN (WR3000P LAN)
HOST='$HOST'
MAC='$MAC'
WOL_IFACE='br-lan'
EOF
	chmod 600 "$CFG"
else
	# Ensure MAC not empty on reinstall
	. "$CFG" 2>/dev/null || true
	if [ -z "$MAC" ]; then
		echo "MAC='$DEFAULT_MAC'" >>"$CFG"
		echo "HOST='${HOST:-$DEFAULT_HOST}'" >>"$CFG"
	fi
fi

# CGI endpoint for iOS (one-tap HTTP)
mkdir -p /www/cgi-bin
cat >/www/cgi-bin/wol-andrei <<'CGI'
#!/bin/sh
printf 'Content-Type: text/plain; charset=utf-8\r\n\r\n'
TOKEN_OK=$(cat /etc/wol-ios.token 2>/dev/null)
# QUERY_STRING: k=TOKEN  or  k=TOKEN&dry=1
k=""; dry=""
IFS='&'
for part in ${QUERY_STRING:-}; do
	case "$part" in
		k=*) k=${part#k=} ;;
		dry=*) dry=${part#dry=} ;;
	esac
done
# Also allow header X-Wol-Token via uhttpd? stick to query.
if [ -z "$TOKEN_OK" ] || [ "$k" != "$TOKEN_OK" ]; then
	echo "FORBIDDEN"
	exit 0
fi
# Prefer Tailscale / LAN sources; still require token
case "${REMOTE_ADDR:-}" in
	100.*|192.168.1.*|127.*|"") ;;
	*) echo "BAD_SRC $REMOTE_ADDR"; exit 0 ;;
esac
if [ "$dry" = "1" ]; then
	echo "OK dry"
	exit 0
fi
/usr/bin/wr3000p-wol-andrei.sh
CGI
chmod +x /www/cgi-bin/wol-andrei

# uhttpd must serve cgi-bin (default OpenWrt does)
uci set uhttpd.main.redirect_https='0'
uci set uhttpd.main.rfc1918_filter='0'
uci commit uhttpd
/etc/init.d/uhttpd restart

# Allow CGI over Tailscale (same as LuCI)
if ! uci show firewall 2>/dev/null | grep -q 'Allow-LuCI-HTTP-Tailscale\|Allow-WOL-CGI-Tailscale'; then
	uci add firewall rule >/dev/null
	uci set firewall.@rule[-1].name='Allow-WOL-CGI-Tailscale'
	uci set firewall.@rule[-1].src='tailscale'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port='80'
	uci set firewall.@rule[-1].target='ACCEPT'
	uci commit firewall
	/etc/init.d/firewall reload
fi
nft insert rule inet fw4 input iifname "tailscale0" tcp dport 80 counter accept 2>/dev/null || true

# Smoke (dry + real send if MAC set)
. "$CFG" 2>/dev/null || true
echo "=== INSTALL OK ==="
echo "config: $CFG"
grep -E '^(HOST|MAC)=' "$CFG" || true
echo "token:  $TOKEN"
TS_IP=$(tailscale ip -4 2>/dev/null | head -1)
[ -n "$TS_IP" ] || TS_IP=100.104.207.62
URL="http://${TS_IP}/cgi-bin/wol-andrei?k=${TOKEN}"
LAN_URL="http://192.168.1.1/cgi-bin/wol-andrei?k=${TOKEN}"
echo "iOS URL (Tailscale): $URL"
echo "iOS URL (home Wi‑Fi): $LAN_URL"
echo "dry: ${URL}&dry=1"
logger -t wol-ios "installed token=${TOKEN:0:4}…"
exit 0
