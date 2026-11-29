#!/bin/sh
# Run on TR3000 only: WR в другом районе/провайдере — только Tailscale (WR_TS_IP), не LAN.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
WR="${WR_TS_IP:-100.104.207.62}"
AUTH="Authorization: Bearer diag9090wr"
API="http://${WR}:9090/proxies/main-out"

now=$(wget -qO- --timeout=5 --header="$AUTH" "$API" 2>/dev/null \
	| grep -o '"now": *"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/')
[ "$now" = "main-1-out" ] && exit 0

wget -qO- --timeout=5 --method=PUT --header="$AUTH" --header="Content-Type: application/json" \
	--body-data='{"name":"main-1-out"}' "$API" >/dev/null 2>&1
logger -t wr-remote-pin "WR main-out ${now:-?} -> main-1-out"