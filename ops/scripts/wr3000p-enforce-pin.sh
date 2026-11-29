#!/bin/sh
# Только вернуть pin из файла. НЕ перебирать ноды.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
PIN="${1:-$(cat /root/kotikey-pinned-main-out 2>/dev/null)}"
[ -n "$PIN" ] || PIN=main-4-out
printf '%s\n' "$PIN" > /root/kotikey-pinned-main-out
[ -x /usr/bin/wr3000p-pin-main-out.sh ] || exit 0
AUTH="Authorization: Bearer diag9090wr"
API=http://127.0.0.1:9090/proxies/main-out
now=$(curl -fsS -m 5 -H "$AUTH" "$API" 2>/dev/null | jq -r '.now // empty' 2>/dev/null)
[ "$now" = "$PIN" ] && exit 0
/usr/bin/wr3000p-pin-main-out.sh "$PIN"
logger -t wr-enforce-pin "restored $PIN from ${now:-unknown}"