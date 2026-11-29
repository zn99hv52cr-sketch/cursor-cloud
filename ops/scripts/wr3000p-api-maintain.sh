#!/bin/sh
# WR3000P via tailnet Clash API (cloud agent or TR). No SSH.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
WR_TS="${WR_TS_IP:-100.104.207.62}"
AUTH="Authorization: Bearer diag9090wr"
API="http://${WR_TS}:9090/proxies/main-out"
PIN="${WR_PIN_MAIN:-main-1-out}"

now=$(wget -qO- --timeout=6 --header="$AUTH" "$API" 2>/dev/null \
	| grep -o '"now": *"[^"]*"' | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
[ "$now" = "$PIN" ] && exit 0

wget -qO- --timeout=6 --method=PUT --header="$AUTH" --header="Content-Type: application/json" \
	--body-data="{\"name\":\"$PIN\"}" "$API" >/dev/null 2>&1 \
	&& logger -t wr-api-maint "main-out ${now:-?} -> $PIN" 2>/dev/null || true