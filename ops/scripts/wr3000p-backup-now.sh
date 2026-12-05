#!/bin/sh
# WR3000P LuCI/SSH: один раз положить бекап на флешку.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="${WR_SCRIPTS_BASE:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts}"
grep -q raw.githubusercontent.com /etc/hosts 2>/dev/null || \
	echo "185.199.111.133 raw.githubusercontent.com" >>/etc/hosts
curl -fsSL "$BASE/wr3000p-backup-to-usb.sh" -o /usr/bin/wr3000p-backup-to-usb.sh
chmod +x /usr/bin/wr3000p-backup-to-usb.sh
exec /usr/bin/wr3000p-backup-to-usb.sh