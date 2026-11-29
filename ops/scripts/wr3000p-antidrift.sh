#!/bin/sh
# WR3000P: каждые 5 мин — без автоподбора нод, только lock selector + pin + tun/HDrezka.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
[ -x /usr/bin/wr3000p-singbox-fakeip-route.sh ] && /usr/bin/wr3000p-singbox-fakeip-route.sh 2>/dev/null
[ -x /usr/bin/wr3000p-kotikey-lock-selector.sh ] && /usr/bin/wr3000p-kotikey-lock-selector.sh 2>/dev/null
[ -x /usr/bin/wr3000p-enforce-pin.sh ] && /usr/bin/wr3000p-enforce-pin.sh 2>/dev/null
killall podkop-path-watch 2>/dev/null || true
[ -x /usr/bin/wr3000p-ssh-watchdog.sh ] && /usr/bin/wr3000p-ssh-watchdog.sh 2>/dev/null

if ! ip link show sbtun >/dev/null 2>&1 || ! ip route show 198.20.0.0/15 2>/dev/null | grep -q 'dev sbtun'; then
	[ -x /usr/bin/podkop-tun-up ] && /usr/bin/podkop-tun-up 2>/dev/null
fi

H=$(dig +short @192.168.1.1 hdrzk.org 2>/dev/null | head -1)
case "$H" in 198.20.*|198.18.*)
	logger -t wr-antidrift "hdrzk fakeip $H — repair"
	[ -x /usr/bin/wr3000p-hdrezka-kotikey.sh ] && /usr/bin/wr3000p-hdrezka-kotikey.sh >/dev/null 2>&1
	;;
esac
exit 0