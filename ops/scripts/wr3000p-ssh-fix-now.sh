#!/bin/sh
# WR3000P: один раз с LuCI/LAN — починить SSH для cloud (RunSSH + dropbear :2222).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="${WR_SCRIPTS_BASE:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts}"
fetch() { curl -fsSL "$BASE/$1" -o "/usr/bin/$2" && chmod +x "/usr/bin/$2"; }

grep -q raw.githubusercontent.com /etc/hosts 2>/dev/null || \
	echo "185.199.111.133 raw.githubusercontent.com" >>/etc/hosts

for s in wr3000p-kill-tailscale-no-ssh.sh wr3000p-agent-access-permanent.sh \
	wr3000p-tailnet-agent-open.sh wr3000p-agent-access.sh wr3000p-ssh-watchdog.sh; do
	fetch "$s" "$s"
done

/usr/bin/wr3000p-kill-tailscale-no-ssh.sh
/usr/bin/wr3000p-agent-access-permanent.sh
/usr/bin/wr3000p-tailnet-agent-open.sh
/usr/bin/wr3000p-agent-access.sh

uci set tailscale.settings.enabled='1' 2>/dev/null
uci set tailscale.settings.fw_mode='nftables' 2>/dev/null
uci commit tailscale 2>/dev/null
/etc/init.d/tailscale restart
sleep 8
tailscale set --ssh 2>/dev/null || true

CR=/etc/crontabs/root
grep -qv 'wr3000p-ssh-watchdog' "$CR" 2>/dev/null && \
	echo '*/3 * * * * /usr/bin/wr3000p-ssh-watchdog.sh' >>"$CR"
/etc/init.d/cron restart 2>/dev/null

echo "=== WR SSH FIX ==="
tailscale status 2>/dev/null | head -5
netstat -lnpt 2>/dev/null | grep -E ':22|:2222' || ss -lnpt 2>/dev/null | grep -E ':22|:2222' || true
nft list chain inet fw4 input 2>/dev/null | grep 2222 || true
echo "В Tailscale ACL нужны: ssh tag:cursor-cloud -> WR И acls :2222 (см. ops/wr3000p-tailscale-acl-2222.md)"
logger -t wr-ssh-fix "done"
exit 0