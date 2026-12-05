#!/bin/sh
# WR3000P: Meta/IG — домены + TCP buffers (без смены main-out pin).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
for d in igcdn.com igsonar.com facebook.net fna.fbcdn.net \
  i.instagram.com gateway.instagram.com test-gateway.instagram.com; do
	case " $(uci get podkop.main.user_domains 2>/dev/null) " in
	*" $d "*) ;;
	*) uci add_list podkop.main.user_domains="$d" 2>/dev/null ;;
	esac
done
uci commit podkop 2>/dev/null

mkdir -p /etc/sysctl.d
cat >/etc/sysctl.d/99-vpn-bulk.conf <<'SYS'
net.core.rmem_max=4194304
net.core.wmem_max=4194304
net.ipv4.tcp_rmem=4096 262144 4194304
net.ipv4.tcp_wmem=4096 131072 4194304
net.ipv4.tcp_slow_start_after_idle=0
net.ipv4.tcp_mtu_probing=1
SYS
sysctl -p /etc/sysctl.d/99-vpn-bulk.conf 2>/dev/null || true

[ -x /usr/bin/wr3000p-singbox-fakeip-route.sh ] && /usr/bin/wr3000p-singbox-fakeip-route.sh
[ -x /usr/bin/podkop ] && /usr/bin/podkop generate-rulesets 2>/dev/null || true
killall -HUP dnsmasq 2>/dev/null || true
logger -t wr-ig-tune "instagram tune applied"
exit 0