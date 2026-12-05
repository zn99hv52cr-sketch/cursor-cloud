#!/bin/sh
# WR3000P: LuCI/SSH/Clash API reachable over Tailscale.
# Root cause of "TS ping OK, http://100.104.207.62 dead": fw4 zone/input drops TCP
# on tailscale0 while WireGuard/DERP still answers disco.
#
# Run ON WR from LAN (Termius / LuCI System→Terminal):
#   wget -qO- 'https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/fi-vps-outage-runbook-dead/ops/scripts/wr3000p-open-luci-tailscale.sh' | sh
set -e
PATH=/usr/sbin:/usr/bin:/sbin:/bin

# 1) uhttpd must listen on all addrs (not only 192.168.1.1)
uci -q delete uhttpd.main.listen_http
uci -q delete uhttpd.main.listen_https
uci add_list uhttpd.main.listen_http='0.0.0.0:80'
uci add_list uhttpd.main.listen_http='[::]:80'
uci add_list uhttpd.main.listen_https='0.0.0.0:443'
uci add_list uhttpd.main.listen_https='[::]:443'
uci set uhttpd.main.redirect_https='0'
uci set uhttpd.main.rfc1918_filter='0'
uci commit uhttpd

# 2) unmanaged interface + zone for tailscale0
uci -q set network.tailscale=interface
uci -q set network.tailscale.proto='none'
uci -q set network.tailscale.device='tailscale0'
uci commit network

if ! uci show firewall 2>/dev/null | grep -q "\.name='tailscale'"; then
	uci add firewall zone >/dev/null
	uci set firewall.@zone[-1].name='tailscale'
	uci set firewall.@zone[-1].input='ACCEPT'
	uci set firewall.@zone[-1].output='ACCEPT'
	uci set firewall.@zone[-1].forward='ACCEPT'
	uci set firewall.@zone[-1].masq='1'
	uci set firewall.@zone[-1].mtu_fix='1'
	uci add_list firewall.@zone[-1].network='tailscale'
	uci add_list firewall.@zone[-1].device='tailscale0'
else
	# Ensure input ACCEPT even if zone already exists
	for i in 0 1 2 3 4 5 6 7 8 9; do
		n=$(uci -q get "firewall.@zone[$i].name") || continue
		[ "$n" = "tailscale" ] || continue
		uci set "firewall.@zone[$i].input=ACCEPT"
		uci set "firewall.@zone[$i].output=ACCEPT"
		uci -q add_list "firewall.@zone[$i].device=tailscale0" 2>/dev/null || true
		break
	done
fi

add_rule() {
	name=$1; port=$2
	uci show firewall 2>/dev/null | grep -q "$name" && return 0
	uci add firewall rule >/dev/null
	uci set firewall.@rule[-1].name="$name"
	uci set firewall.@rule[-1].src='tailscale'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port="$port"
	uci set firewall.@rule[-1].target='ACCEPT'
}

add_rule 'Allow-LuCI-HTTP-Tailscale' 80
add_rule 'Allow-LuCI-HTTPS-Tailscale' 443
add_rule 'Allow-SSH-2222-Tailscale' 2222
add_rule 'Allow-Clash-9090-Tailscale' 9090

# Device-based rules (zone name may be missing after upgrades)
if ! uci show firewall 2>/dev/null | grep -q 'Allow-LuCI-tailscale0'; then
	uci add firewall rule >/dev/null
	uci set firewall.@rule[-1].name='Allow-LuCI-tailscale0'
	uci set firewall.@rule[-1].src='*'
	uci set firewall.@rule[-1].device='tailscale0'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port='80 443'
	uci set firewall.@rule[-1].target='ACCEPT'
fi

uci commit firewall

# 3) Cloud agent pubkey (same as TR)
PUB='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000'
touch /etc/dropbear/authorized_keys
grep -qF "$PUB" /etc/dropbear/authorized_keys 2>/dev/null || echo "$PUB" >> /etc/dropbear/authorized_keys

if ! uci -q get dropbear.alt.Port >/dev/null 2>&1; then
	uci add dropbear dropbear >/dev/null
	uci rename dropbear.@dropbear[-1]='alt'
fi
uci set dropbear.alt=dropbear
uci set dropbear.alt.enable='1'
uci set dropbear.alt.Port='2222'
uci set dropbear.alt.Interface=''
uci commit dropbear

# 4) Live nft accept (immediate, before reload finishes)
nft insert rule inet fw4 input iifname "tailscale0" tcp dport { 80, 443, 2222, 9090 } counter accept 2>/dev/null || true

/etc/init.d/uhttpd restart
/etc/init.d/dropbear restart
/etc/init.d/firewall reload
tailscale set --ssh=false --accept-risk=lose-ssh 2>/dev/null || true

echo "=== VERIFY ==="
ip -br addr show tailscale0 2>/dev/null || true
uci get uhttpd.main.listen_http
netstat -lnt 2>/dev/null | grep -E ':80 |:443 |:2222 |:9090 ' || true
echo "LuCI: http://100.104.207.62/  (or MagicDNS cudy-wr3000p)"
echo "DONE"
logger -t wr-luci-ts "opened 80/443/2222/9090 on tailscale0"
exit 0
