#!/bin/sh
# TR3000: LuCI reachable from ANY device in the Tailscale tailnet.
#
# URLs (pick one):
#   http://100.81.160.52/                         — works without MagicDNS
#   https://cudy-tr3000.tailab2ae5.ts.net/         — Tailscale Serve (MagicDNS on client)
#   http://192.168.2.1/                           — if client has Accept Routes / subnet routes
#
# Important:
#   Do NOT enable `tailscale serve --http=80` — it intercepts the Tailscale IP
#   and returns a Go "404 page not found" for raw-IP Host headers.
#   HTTPS Serve on :443 is fine (hostname-based).
#
# Safe to re-run. Does not restart podkop/tailscaled.
set -e
PATH=/usr/sbin:/usr/bin:/sbin:/bin

# uhttpd: allow CGNAT Tailscale clients + listen on all IPv4 :80
uci set uhttpd.main.rfc1918_filter=0
uci set uhttpd.main.listen_http='0.0.0.0:80'
# Keep LAN-only HTTPS so Tailscale Serve can own 100.x:443
uci set uhttpd.main.listen_https='192.168.2.1:443'
uci commit uhttpd
/etc/init.d/uhttpd restart >/dev/null 2>&1 || true

# Firewall: LuCI from tailscale zone / interface
if ! uci -q get firewall.allow_luci_ts >/dev/null; then
	uci set firewall.allow_luci_ts=rule
	uci set firewall.allow_luci_ts.name='Allow-LuCI-from-tailscale'
	uci set firewall.allow_luci_ts.src='tailscale'
	uci set firewall.allow_luci_ts.proto='tcp'
	uci set firewall.allow_luci_ts.dest_port='80 443'
	uci set firewall.allow_luci_ts.target='ACCEPT'
fi

# WireGuard disco/data on WAN (TR WAN is often behind CGNAT / another 192.168.1.0/24)
if ! uci -q get firewall.allow_ts_wg_wan >/dev/null; then
	uci set firewall.allow_ts_wg_wan=rule
	uci set firewall.allow_ts_wg_wan.name='Allow-Tailscale-WG-wan'
	uci set firewall.allow_ts_wg_wan.src='wan'
	uci set firewall.allow_ts_wg_wan.proto='udp'
	uci set firewall.allow_ts_wg_wan.dest_port='41641'
	uci set firewall.allow_ts_wg_wan.target='ACCEPT'
fi
uci commit firewall
fw4 reload >/dev/null 2>&1 || /etc/init.d/firewall reload >/dev/null 2>&1 || true

# Return path / accept inbound peers
sysctl -w net.ipv4.conf.all.rp_filter=0 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.tailscale0.rp_filter=0 >/dev/null 2>&1 || true
tailscale set --shields-up=false >/dev/null 2>&1 || true

# HTTPS Serve only (MagicDNS clients). No HTTP Serve on :80.
tailscale serve --http=80 off >/dev/null 2>&1 || true
tailscale serve --bg --https=443 http://127.0.0.1:80 >/dev/null 2>&1 || true

# Persist across reboot
cat > /usr/bin/tr3000-luci-serve.sh << 'EOF'
#!/bin/sh
PATH=/usr/sbin:/usr/bin:/sbin:/bin
uci set uhttpd.main.rfc1918_filter=0
uci set uhttpd.main.listen_http='0.0.0.0:80'
uci set uhttpd.main.listen_https='192.168.2.1:443'
uci commit uhttpd
/etc/init.d/uhttpd restart >/dev/null 2>&1
sleep 1
tailscale serve --http=80 off >/dev/null 2>&1 || true
tailscale serve --bg --https=443 http://127.0.0.1:80 >/dev/null 2>&1 || true
logger -t tr-luci-serve 'https-serve+uhttpd-tsip ready'
exit 0
EOF
chmod +x /usr/bin/tr3000-luci-serve.sh

if [ -f /etc/rc.local ] && ! grep -q tr3000-luci-serve /etc/rc.local; then
	sed -i 's|^exit 0|/usr/bin/tr3000-luci-serve.sh \&\nexit 0|' /etc/rc.local
fi

echo "OK: LuCI on Tailscale"
echo "  http://$(tailscale ip -4 2>/dev/null | head -1)/"
echo "  https://cudy-tr3000.tailab2ae5.ts.net/"
tailscale serve status 2>/dev/null || true
