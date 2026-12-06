#!/bin/sh
# Run once on TR3000 from LAN (ssh root@192.168.2.1 OR LuCI Terminal).
# Enables LuCI for any Tailscale device + optional media fix.
set -e
PATH=/usr/sbin:/usr/bin:/sbin:/bin

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" 2>/dev/null && pwd)
if [ -x "$SCRIPT_DIR/tr3000-luci-tailscale.sh" ]; then
	sh "$SCRIPT_DIR/tr3000-luci-tailscale.sh"
elif [ -x /usr/bin/tr3000-luci-tailscale.sh ]; then
	sh /usr/bin/tr3000-luci-tailscale.sh
else
	# Inline fallback (same as tr3000-luci-tailscale.sh core)
	uci set uhttpd.main.rfc1918_filter=0
	uci set uhttpd.main.listen_http='0.0.0.0:80'
	uci set uhttpd.main.listen_https='192.168.2.1:443'
	uci commit uhttpd
	/etc/init.d/uhttpd restart >/dev/null 2>&1 || true
	tailscale serve --http=80 off >/dev/null 2>&1 || true
	tailscale serve --bg --https=443 http://127.0.0.1:80
	tailscale serve status || true
fi

TS_IP=$(tailscale ip -4 2>/dev/null | head -1)
[ -n "$TS_IP" ] || { echo "no tailscale ip"; exit 1; }

# dropbear: SSH on tailscale + LAN (not only tailscale ssh policy)
if [ -f /etc/config/dropbear ]; then
	grep -q "$TS_IP" /etc/config/dropbear 2>/dev/null || {
		uci add dropbear dropbear
		uci set dropbear.@dropbear[-1].Interface='tailscale0'
		uci set dropbear.@dropbear[-1].Port='22'
		uci set dropbear.@dropbear[-1].PasswordAuth='on'
		uci set dropbear.@dropbear[-1].RootPasswordAuth='on'
		uci commit dropbear
		/etc/init.d/dropbear restart
	}
fi

echo "Remote LuCI:"
echo "  http://$TS_IP/"
echo "  https://cudy-tr3000.tailab2ae5.ts.net/"
echo "SSH: ssh -p 2222 root@$TS_IP"

# Apply TG/IG fix (same as tr3000-fix-instagram.sh)
if [ -x /mnt/usb/backups/../ops/scripts/tr3000-fix-instagram.sh ] 2>/dev/null; then
	sh /mnt/usb/backups/../ops/scripts/tr3000-fix-instagram.sh
elif [ -f /tmp/tr3000-fix-instagram.sh ]; then
	sh /tmp/tr3000-fix-instagram.sh
else
	/usr/bin/podkop-tun-up 2>/dev/null || true
	wget -qO- --timeout=5 --method=PUT --header='Content-Type: application/json' \
		--body-data='{"name":"main-1-out"}' http://127.0.0.1:9090/proxies/main-out 2>/dev/null || true
fi
