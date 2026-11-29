#!/bin/sh
# WR3000P: раз и навсегда main-4-out, без автопереключения (no tg-pick).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="${WR_SCRIPTS_BASE:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts}"
LOG=/tmp/wr-lock-main4.log

fetch() {
	curl -fsS "$BASE/$1" -o "/usr/bin/$2" || return 1
	chmod +x "/usr/bin/$2"
}

fetch wr3000p-kotikey-lock-selector.sh wr3000p-kotikey-lock-selector.sh
fetch wr3000p-pin-main-out.sh wr3000p-pin-main-out.sh
fetch wr3000p-enforce-pin.sh wr3000p-enforce-pin.sh
fetch wr3000p-antidrift.sh wr3000p-antidrift.sh
fetch wr3000p-list-update-guard.sh wr3000p-list-update-guard.sh
fetch wr3000p-stable-apply.sh wr3000p-stable-apply.sh
fetch wr3000p-podkop-tun-up-lockpatch.sh wr3000p-podkop-tun-up-lockpatch.sh
fetch wr3000p-disable-path-watch.sh wr3000p-disable-path-watch.sh
fetch wr3000p-singbox-fakeip-route.sh wr3000p-singbox-fakeip-route.sh
fetch wr3000p-instagram-tune.sh wr3000p-instagram-tune.sh
fetch wr3000p-backup-to-usb.sh wr3000p-backup-to-usb.sh

# podkop-tg-pick.sh → только enforce (старые cron/boot вызывают это имя)
cp /usr/bin/wr3000p-enforce-pin.sh /usr/bin/podkop-tg-pick.sh

printf '%s\n' main-4-out > /root/kotikey-pinned-main-out
rm -f /root/kotikey-allow-failover 2>/dev/null
touch /root/kotikey-lock-main4

/usr/bin/wr3000p-disable-path-watch.sh 2>&1 | tee -a "$LOG"
/usr/bin/wr3000p-instagram-tune.sh 2>&1 | tee -a "$LOG"
/usr/bin/wr3000p-podkop-tun-up-lockpatch.sh 2>&1 | tee -a "$LOG"
/usr/bin/wr3000p-stable-apply.sh quick 2>&1 | tee -a "$LOG"
/usr/bin/wr3000p-kotikey-lock-selector.sh 2>&1 | tee -a "$LOG"
/usr/bin/wr3000p-pin-main-out.sh main-4-out 2>&1 | tee -a "$LOG"

if [ -f /usr/bin/wr3000p-list-update-guard.sh ]; then
	sed -i 's|/usr/bin/podkop-tg-pick.sh|/usr/bin/wr3000p-enforce-pin.sh|' /usr/bin/wr3000p-list-update-guard.sh 2>/dev/null || true
fi
if [ -f /usr/bin/wr3000p-boot-stable.sh ]; then
	sed -i 's|PIN=main-1-out|PIN=main-4-out|' /usr/bin/wr3000p-boot-stable.sh 2>/dev/null || true
	sed -i 's|/usr/bin/podkop-tg-pick.sh|/usr/bin/wr3000p-enforce-pin.sh|' /usr/bin/wr3000p-boot-stable.sh 2>/dev/null || true
fi

AUTH="Authorization: Bearer diag9090wr"
echo "now=$(curl -fsS -m 5 -H "$AUTH" http://127.0.0.1:9090/proxies/main-out | grep -o '"now":"[^"]*"')" | tee -a "$LOG"
echo "default=$(jq -r '.outbounds[]|select(.tag=="main-out")|.default' /etc/sing-box/config.json 2>/dev/null)" | tee -a "$LOG"
[ -x /usr/bin/wr3000p-backup-to-usb.sh ] && /usr/bin/wr3000p-backup-to-usb.sh 2>&1 | tee -a "$LOG" || true
logger -t wr-lock-main4 "permanent main-4-out"