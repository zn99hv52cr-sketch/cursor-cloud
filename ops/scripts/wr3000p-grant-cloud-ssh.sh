#!/bin/sh
# WR3000P: allow Cloud Agent SSH (same pubkey as TR). Safe to re-run.
set -e
PATH=/usr/sbin:/usr/bin:/sbin:/bin
PUB='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000'
AK=/etc/dropbear/authorized_keys
touch "$AK"
grep -qF "$PUB" "$AK" 2>/dev/null || echo "$PUB" >> "$AK"
if ! uci -q get dropbear.alt.Port >/dev/null 2>&1; then
	uci add dropbear dropbear
	uci rename dropbear.@dropbear[-1]='alt'
fi
uci set dropbear.alt=dropbear
uci set dropbear.alt.enable='1'
uci set dropbear.alt.Port='2222'
uci set dropbear.alt.Interface=''
uci set dropbear.alt.PasswordAuth='on'
uci commit dropbear
/etc/init.d/dropbear restart
if ! uci show firewall 2>/dev/null | grep -q 'Allow-SSH-2222-Tailscale'; then
	uci add firewall rule
	uci set firewall.@rule[-1].name='Allow-SSH-2222-Tailscale'
	uci set firewall.@rule[-1].src='tailscale'
	uci set firewall.@rule[-1].dest='*'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port='2222'
	uci set firewall.@rule[-1].target='ACCEPT'
	uci commit firewall
	/etc/init.d/firewall reload
fi
echo "WR cloud SSH OK :2222"