#!/bin/sh
# WR3000P: YouTube + Cursor dead (often stuck on main-2-out or missing cursor domains).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
LAN="$(uci get network.lan.ipaddr 2>/dev/null || echo 192.168.1.1)"
AUTH="Authorization: Bearer diag9090wr"
API="http://127.0.0.1:9090/proxies/main-out"

[ -x /usr/bin/wr3000p-cursor-wifi.sh ] && /usr/bin/wr3000p-cursor-wifi.sh
[ -x /usr/bin/podkop-restore-table.sh ] && /usr/bin/podkop-restore-table.sh
[ -x /usr/bin/wr3000p-podkop-route-fix.sh ] && /usr/bin/wr3000p-podkop-route-fix.sh
[ -x /usr/bin/podkop-tun-up ] && /usr/bin/podkop-tun-up 2>/dev/null
[ -x /usr/bin/podkop-restore-mangle.sh ] && /usr/bin/podkop-restore-mangle.sh
[ -x /usr/bin/podkop-tg-pick.sh ] && /usr/bin/podkop-tg-pick.sh 2>/dev/null
[ -x /usr/bin/wr3000p-pin-main-out.sh ] && /usr/bin/wr3000p-pin-main-out.sh main-1-out 2>/dev/null
printf '%s\n' main-1-out > /root/kotikey-pinned-main-out
sed -i 's/main-4-out/main-1-out/g' /usr/bin/wr3000p-antidrift.sh 2>/dev/null

echo "node=$(wget -qO- --timeout=4 --header="$AUTH" "$API" 2>/dev/null | grep -o '"now": *"[^"]*"' | head -1)"
echo "yt=$(curl -4 -sS -m12 -o /dev/null -w '%{http_code}' https://www.youtube.com/generate_204 2>/dev/null)"
echo "cursor=$(curl -4 -sS -m12 -o /dev/null -w '%{http_code}' https://api2.cursor.sh/ 2>/dev/null)"
echo "api2.dns=$(dig +short @${LAN%%/*} api2.cursor.sh 2>/dev/null | head -1)"
echo "DONE"