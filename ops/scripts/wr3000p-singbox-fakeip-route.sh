#!/bin/sh
# WR3000P: fakeip (198.18/198.20) без sniff уходил в direct-out → Instagram «полугруз».
CFG=/etc/sing-box/config.json
OK=/etc/sing-box/config.json.ok
[ -s "$CFG" ] && command -v jq >/dev/null 2>&1 || exit 0
grep -q '198.20.0.0/15' "$CFG" 2>/dev/null && grep -q '"tproxy-in"' "$CFG" 2>/dev/null && \
	grep -q 'main-out' "$CFG" 2>/dev/null && jq -e '.route.rules[]|select(.ip_cidr?)|.ip_cidr[]' "$CFG" 2>/dev/null | grep -q '198.20.0.0/15' && exit 0

old=$(md5sum "$CFG" 2>/dev/null | awk '{print $1}')
jq '
  .route.rules += [{
    "action": "route",
    "inbound": "tproxy-in",
    "outbound": "main-out",
    "ip_cidr": ["198.18.0.0/15", "198.20.0.0/15"]
  }]
' "$CFG" > /tmp/sb-fakeip.json 2>/dev/null || exit 0
sing-box check -c /tmp/sb-fakeip.json >/dev/null 2>&1 || { rm -f /tmp/sb-fakeip.json; exit 0; }
new=$(md5sum /tmp/sb-fakeip.json 2>/dev/null | awk '{print $1}')
[ "$old" = "$new" ] && rm -f /tmp/sb-fakeip.json && exit 0
mv /tmp/sb-fakeip.json "$CFG"
cp -a "$CFG" "$OK"
rm -f /tmp/sing-box/cache.db 2>/dev/null
if pidof sing-box >/dev/null 2>&1; then
	/etc/init.d/sing-box restart >/dev/null 2>&1 || true
	sleep 2
	/usr/bin/wr3000p-podkop-route-fix.sh 2>/dev/null || true
	PIN=$(cat /root/kotikey-pinned-main-out 2>/dev/null)
	[ -n "$PIN" ] && /usr/bin/wr3000p-pin-main-out.sh "$PIN" 2>/dev/null || true
fi
logger -t wr-fakeip-route "198.18/198.20 → main-out"
exit 0