#!/bin/sh
# WR3000P: срочно YouTube + Cursor (main-4-out, без main-2-out дрейфа).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="${WR_SCRIPTS_BASE:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts}"

fetch() {
	curl -fsSL "$BASE/$1" -o "/usr/bin/$2" || exit 1
	chmod +x "/usr/bin/$2"
}

for pair in \
	"wr3000p-pin-main-out.sh wr3000p-pin-main-out.sh" \
	"wr3000p-podkop-tg-pick.sh podkop-tg-pick.sh" \
	"wr3000p-cursor-wifi.sh wr3000p-cursor-wifi.sh" \
	"wr3000p-podkop-route-fix.sh wr3000p-podkop-route-fix.sh" \
	"wr3000p-emergency-up.sh wr3000p-emergency-up.sh"; do
	set -- $pair
	fetch "$1" "$2"
done

printf '%s\n' main-4-out > /root/kotikey-pinned-main-out
rm -f /root/kotikey-allow-failover 2>/dev/null

/usr/bin/wr3000p-emergency-up.sh 2>/dev/null || true
/usr/bin/wr3000p-cursor-wifi.sh
flock -n /var/lock/podkop-tg-pick.lock /usr/bin/podkop-tg-pick.sh 2>/dev/null || /usr/bin/podkop-tg-pick.sh
/etc/init.d/podkop restart 2>/dev/null || service podkop restart 2>/dev/null

AUTH="Authorization: Bearer diag9090wr"
now=$(wget -qO- --timeout=4 --header="$AUTH" http://127.0.0.1:9090/proxies/main-out 2>/dev/null \
	| grep -o '"now":"[^"]*"' | sed 's/"now":"//;s/"//')
logger -t wr-now "main-out=$now"
echo "main-out=$now pin=$(cat /root/kotikey-pinned-main-out 2>/dev/null)"
exit 0