#!/bin/sh
# WR: без нормального DNS (podkop/FakeIP). Не требует raw.githubusercontent.com.
PATH=/usr/sbin:/usr/bin:/sbin:/bin

grep -q 'raw.githubusercontent.com' /etc/hosts 2>/dev/null || \
	printf '%s\n' '185.199.111.133 raw.githubusercontent.com' >> /etc/hosts
printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > /etc/resolv.conf

uci set tailscale.settings.fw_mode='nftables' 2>/dev/null || true
uci commit tailscale 2>/dev/null || true
apk add iptables-nft 2>/dev/null || opkg install iptables-nft 2>/dev/null || true
/etc/init.d/tailscale restart
sleep 12

# --- agent :2222 + ключи (inline) ---
AK=/etc/dropbear/authorized_keys
for PUB in \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag" \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000"; do
	grep -qF "$PUB" "$AK" 2>/dev/null || echo "$PUB" >> "$AK"
done
if ! uci -q get dropbear.alt.Port >/dev/null 2>&1; then
	uci add dropbear dropbear
	uci rename dropbear.@dropbear[-1]='alt'
fi
uci set dropbear.alt=dropbear
uci set dropbear.alt.enable='1'
uci set dropbear.alt.Port='2222'
uci set dropbear.alt.Interface=''
uci set dropbear.alt.PasswordAuth='on'
uci set dropbear.alt.RootPasswordAuth='on'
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

# --- YouTube / Cursor pin ---
printf '%s\n' main-4-out > /root/kotikey-pinned-main-out
rm -f /root/kotikey-allow-failover 2>/dev/null
AUTH="Authorization: Bearer diag9090wr"
API=http://127.0.0.1:9090/proxies/main-out
wget -qO- --timeout=5 --method=PUT --header="$AUTH" --header="Content-Type: application/json" \
	--body-data='{"name":"main-4-out"}' "$API" >/dev/null 2>&1 || true

for d in cursor.com cursor.sh api2.cursor.sh api3.cursor.sh cursorapi.com; do
	uci get podkop.main.user_domains 2>/dev/null | tr " " "\n" | grep -Fx "$d" >/dev/null \
		|| uci add_list podkop.main.user_domains="$d"
	uci get dhcp.@dnsmasq[0].server 2>/dev/null | tr " " "\n" | grep -Fx "/${d}/127.0.0.42" >/dev/null \
		|| uci add_list dhcp.@dnsmasq[0].server="/${d}/127.0.0.42"
done
uci commit podkop
uci commit dhcp
/etc/init.d/dnsmasq restart 2>/dev/null
[ -x /usr/bin/podkop-tg-pick.sh ] && /usr/bin/podkop-tg-pick.sh 2>/dev/null
[ -x /usr/bin/wr3000p-cursor-wifi.sh ] && /usr/bin/wr3000p-cursor-wifi.sh 2>/dev/null
/etc/init.d/podkop restart 2>/dev/null

now=$(wget -qO- --timeout=4 --header="$AUTH" "$API" 2>/dev/null \
	| grep -o '"now":"[^"]*"' | sed 's/"now":"//;s/"//')
echo "main-out=$now tailscale=$(tailscale status 2>/dev/null | grep wr3000 | head -1)"
logger -t wr-offline-emergency "main-out=$now"