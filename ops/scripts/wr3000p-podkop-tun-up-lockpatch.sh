#!/bin/sh
# WR3000P: при /root/kotikey-lock-main4 never sharp_jq (main-2-out default).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
T=/usr/bin/podkop-tun-up
MARK='kotikey-lock-main4'
grep -q "$MARK" "$T" 2>/dev/null && exit 0
[ -f "$T" ] || exit 0

cp -a "$T" "${T}.bak-before-lockpatch-$(date -u +%Y%m%dT%H%M%SZ)" 2>/dev/null || true

sed -i 's/^if \[ "$PROXY_CFG" = "urltest" \]; then$/if [ -f \/root\/kotikey-lock-main4 ] || [ "$PROXY_CFG" = "urltest" ]; then # '"$MARK"'/' "$T" || exit 1
logger -t wr-tun-lockpatch "podkop-tun-up: lock uses kotikey_jq only"
exit 0