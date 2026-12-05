#!/bin/sh
# WR3000P: восстановление из LAN (LuCI / SSH), когда агент по Tailscale недоступен.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="${WR_SCRIPTS_BASE:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts}"

fetch() { curl -fsSL "$BASE/$1" -o "/usr/bin/$2"; chmod +x "/usr/bin/$2"; }

fetch wr3000p-boot-stable.sh wr3000p-boot-stable.sh
fetch wr3000p-stable-apply.sh wr3000p-stable-apply.sh
fetch wr3000p-enforce-pin.sh wr3000p-enforce-pin.sh
cp /usr/bin/wr3000p-enforce-pin.sh /usr/bin/podkop-tg-pick.sh
fetch wr3000p-pin-main-out.sh wr3000p-pin-main-out.sh
fetch wr3000p-kotikey-lock-selector.sh wr3000p-kotikey-lock-selector.sh
fetch wr3000p-hdrezka-kotikey.sh wr3000p-hdrezka-kotikey.sh
fetch wr3000p-hdrezka-video-vpn.sh wr3000p-hdrezka-video-vpn.sh
fetch wr3000p-podkop-tun-up.sh podkop-tun-up
fetch wr3000p-podkop-route-fix.sh wr3000p-podkop-route-fix.sh
fetch wr3000p-emergency-up.sh wr3000p-emergency-up.sh
fetch wr3000p-antidrift.sh wr3000p-antidrift.sh
fetch wr3000p-cursor-wifi.sh wr3000p-cursor-wifi.sh
fetch wr3000p-list-update-guard.sh wr3000p-list-update-guard.sh
fetch wr3000p-podkop-tun-up-lockpatch.sh wr3000p-podkop-tun-up-lockpatch.sh
printf '%s\n' main-4-out > /root/kotikey-pinned-main-out
touch /root/kotikey-lock-main4
/usr/bin/wr3000p-podkop-tun-up-lockpatch.sh 2>/dev/null || true

if [ -s /overlay/backups/sing-box-config.ok.json ] && [ ! -s /etc/sing-box/config.json ]; then
	cp /overlay/backups/sing-box-config.ok.json /etc/sing-box/config.json
	cp /etc/sing-box/config.json /etc/sing-box/config.json.ok
fi

/usr/bin/wr3000p-boot-stable.sh
/usr/bin/wr3000p-stable-apply.sh
[ -x /usr/bin/wr3000p-agent-access-permanent.sh ] && /usr/bin/wr3000p-agent-access-permanent.sh 2>/dev/null || true
[ -x /usr/bin/wr3000p-tailnet-agent-open.sh ] && /usr/bin/wr3000p-tailnet-agent-open.sh 2>/dev/null || true
tailscale set --ssh 2>/dev/null || true
logger -t wr-lan-recover done
exit 0