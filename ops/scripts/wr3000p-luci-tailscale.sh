#!/bin/sh
# WR3000P: LuCI через Tailscale (http://100.104.207.62).
# uhttpd rfc1918_filter режет клиентов 100.x; плюс явный allow 80/443 на tailscale0.
PATH=/usr/sbin:/usr/bin:/sbin:/bin

uci set uhttpd.main.rfc1918_filter='0'
uci set uhttpd.main.listen_http='0.0.0.0:80'
uci set uhttpd.main.listen_https='0.0.0.0:443'
uci commit uhttpd
/etc/init.d/uhttpd restart

if ! uci show firewall 2>/dev/null | grep -q 'Allow-LuCI-HTTP-tailscale'; then
	uci add firewall rule
	uci set firewall.@rule[-1].name='Allow-LuCI-HTTP-tailscale'
	uci set firewall.@rule[-1].src='*'
	uci set firewall.@rule[-1].device='tailscale0'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port='80 443'
	uci set firewall.@rule[-1].target='ACCEPT'
fi
uci set firewall.tailscale.input='ACCEPT'
uci set firewall.tailscale.device='tailscale0'
uci commit firewall
/etc/init.d/firewall reload

# Subnet: LuCI как http://192.168.1.1 (нужен approve в Tailscale Admin → Routes)
tailscale set --advertise-routes=192.168.1.0/24 2>/dev/null || true

logger -t wr-luci-ts "rfc1918_filter=0 LuCI 80/443 on tailscale0"
echo "OK: open http://100.104.207.62/ (or https://) from Tailscale device"
echo "If timeout: Tailscale ACL must allow :80/:443 to cudy-wr3000p (or Enable Serve)."
exit 0
