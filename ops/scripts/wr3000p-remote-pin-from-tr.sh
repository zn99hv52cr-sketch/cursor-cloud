#!/bin/sh
# Run ON TR3000: if WR stuck on main-2-out, pin main-1-out via tailnet Clash API (no WR ssh).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
WR="${WR_TS_IP:-100.104.207.62}"
AUTH="Authorization: Bearer diag9090wr"
API="http://${WR}:9090/proxies/main-out"

now=$(wget -qO- --timeout=5 --header="$AUTH" "$API" 2>/dev/null \
	| grep -o '"now": *"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/')
[ "$now" = "main-2-out" ] || exit 0

wget -qO- --timeout=5 --method=PUT --header="$AUTH" --header="Content-Type: application/json" \
	--body-data='{"name":"main-1-out"}' "$API" >/dev/null 2>&1
logger -t wr-remote-pin "moved WR main-out main-2-out -> main-1-out"