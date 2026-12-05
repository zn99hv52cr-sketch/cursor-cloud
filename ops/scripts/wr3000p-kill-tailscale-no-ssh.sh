#!/bin/sh
# WR3000P: с TR часто приезжает init, который глушит RunSSH — убрать.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
if [ -x /etc/init.d/tailscale-no-ssh ]; then
	/etc/init.d/tailscale-no-ssh disable 2>/dev/null || true
	/etc/init.d/tailscale-no-ssh stop 2>/dev/null || true
	mv /etc/init.d/tailscale-no-ssh /etc/init.d/tailscale-no-ssh.DISABLED-wr 2>/dev/null || true
fi
CR=/etc/crontabs/root
if [ -f "$CR" ] && grep -q 'tailscale set --ssh=false' "$CR" 2>/dev/null; then
	sed -i '/tailscale set --ssh=false/d' "$CR"
	/etc/init.d/cron restart 2>/dev/null || true
fi
logger -t wr-kill-tsnossh "tailscale-no-ssh disabled"
exit 0