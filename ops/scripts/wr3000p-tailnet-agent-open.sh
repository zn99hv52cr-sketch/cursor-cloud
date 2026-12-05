#!/bin/sh
# WR3000P: открыть ssh :2222 с tailnet для cursor-cloud (100.66.76.102).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
AGENT_TS_IP="100.66.76.102"

for PUB in \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000" \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag"; do
	grep -qF "$PUB" /etc/dropbear/authorized_keys 2>/dev/null || echo "$PUB" >> /etc/dropbear/authorized_keys
done

for i in 0 1 2 3 4 5 6 7 8; do
	n=$(uci -q get "firewall.@zone[$i].name") || continue
	[ "$n" = tailscale ] && uci set "firewall.@zone[$i].input=ACCEPT"
done

nft insert rule inet fw4 input iifname tailscale0 tcp dport 2222 accept 2>/dev/null \
	|| nft add rule inet fw4 input iifname tailscale0 tcp dport 2222 accept 2>/dev/null

if ! uci show firewall 2>/dev/null | grep -q 'Allow-SSH-2222-tailscale0'; then
	uci add firewall rule
	uci set firewall.@rule[-1].name='Allow-SSH-2222-tailscale0'
	uci set firewall.@rule[-1].src='*'
	uci set firewall.@rule[-1].device='tailscale0'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port='2222'
	uci set firewall.@rule[-1].target='ACCEPT'
fi
uci commit firewall
/etc/init.d/firewall reload

/etc/init.d/tailscale start
sleep 12
tailscale up --accept-routes 2>/dev/null || true

echo "=== check ==="
tailscale status 2>/dev/null | grep -E 'wr3000|cursor-cloud' || true
netstat -lnpt 2>/dev/null | grep 2222 || true
tailscale ping -c 2 "$AGENT_TS_IP" 2>&1 | tail -2
echo "done: agent ssh -> ssh -p 2222 root@100.104.207.62"