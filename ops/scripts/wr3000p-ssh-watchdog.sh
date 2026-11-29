#!/bin/sh
# WR3000P: каждые 3 мин — dropbear :2222 + Tailscale SSH + firewall (без podkop).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
[ -x /usr/bin/wr3000p-kill-tailscale-no-ssh.sh ] && /usr/bin/wr3000p-kill-tailscale-no-ssh.sh 2>/dev/null

listen2222=0
netstat -lnpt 2>/dev/null | grep -q ':2222 ' && listen2222=1
ss -lnpt 2>/dev/null | grep -q ':2222 ' && listen2222=1

if [ "$listen2222" -eq 0 ]; then
	/etc/init.d/dropbear restart 2>/dev/null || true
	logger -t wr-ssh-watch "dropbear restart"
fi

if ! nft list chain inet fw4 input 2>/dev/null | grep -q 'dport 2222'; then
	[ -x /usr/bin/wr3000p-tailnet-agent-open.sh ] && /usr/bin/wr3000p-tailnet-agent-open.sh >/dev/null 2>&1
	logger -t wr-ssh-watch "reopen 2222 firewall"
fi

tailscale set --ssh 2>/dev/null || true
uci set tailscale.settings.fw_mode='nftables' 2>/dev/null
uci commit tailscale 2>/dev/null

exit 0