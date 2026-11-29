#!/bin/sh
# WR3000P: полный снимок рабочих настроек на USB (/mnt/usb/backups) + overlay fallback.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
[ -x /etc/init.d/usb-data-mount ] && /etc/init.d/usb-data-mount start 2>/dev/null
sleep 1

mkdir -p /mnt/usb
if ! grep -q " /mnt/usb " /proc/mounts 2>/dev/null; then
	for dev in /dev/sda1 /dev/sdb1; do
		[ -b "$dev" ] || continue
		mount -t ext4 "$dev" /mnt/usb 2>/dev/null \
			|| mount -t vfat -o rw,sync "$dev" /mnt/usb 2>/dev/null \
			|| mount "$dev" /mnt/usb 2>/dev/null && break
	done
fi

USB_ROOT="/mnt/usb/backups"
OVERLAY_ROOT="/overlay/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
AUTH="Authorization: Bearer diag9090wr"
USB_OK=0
OVERLAY_OK=0

do_backup() {
	ROOT="$1"
	case "$ROOT" in
	"$USB_ROOT")
		[ -d /mnt/usb ] && grep -q " /mnt/usb " /proc/mounts 2>/dev/null || return 1
		mkdir -p "$ROOT/archive"
		;;
	"$OVERLAY_ROOT")
		mkdir -p "$ROOT/archive"
		;;
	*) return 1 ;;
	esac

	DIR="$ROOT/archive/wr3000p-WORKING-$STAMP"
	mkdir -p "$DIR/uci" "$DIR/usr-bin" "$DIR/dnsmasq.d" "$DIR/sysctl.d" "$DIR/init.d" \
		"$DIR/live" "$DIR/koty-k-kotikey" "$DIR/root-state"

	cp -a /etc/config "$DIR/etc-config" 2>/dev/null || true
	for s in podkop network firewall dhcp dropbear system wireless tailscale; do
		uci export "$s" >"$DIR/uci/$s.uci" 2>/dev/null || true
	done
	uci show >"$DIR/uci/all.txt" 2>/dev/null || true

	cp /etc/sing-box/config.json "$DIR/sing-box-config.json" 2>/dev/null || true
	cp /etc/sing-box/config.json.ok "$DIR/sing-box-config.json.ok" 2>/dev/null || true
	[ -d /tmp/sing-box/rulesets ] && cp -a /tmp/sing-box/rulesets "$DIR/sing-box-rulesets" 2>/dev/null || true

	for f in /root/kotikey-pinned-main-out /root/kotikey-lock-main4 /root/kotikey-allow-failover; do
		[ -f "$f" ] && cp "$f" "$DIR/root-state/" 2>/dev/null || true
	done
	[ -f /root/koty-k-kotikey/urltest-preferred.links ] && \
		cp /root/koty-k-kotikey/urltest-preferred.links "$DIR/koty-k-kotikey/" 2>/dev/null || true

	for f in /usr/bin/podkop-tun-up /usr/bin/podkop-restore-mangle.sh /usr/bin/podkop-guard.sh \
		/usr/bin/podkop-path-watch /usr/bin/podkop-tg-pick.sh /usr/bin/tv-yt-policy /usr/bin/wr-helper \
		/usr/bin/wr3000p-*; do
		[ -f "$f" ] && cp "$f" "$DIR/usr-bin/" 2>/dev/null || true
	done
	for f in /etc/init.d/usb-data-mount /etc/init.d/tailscale /etc/init.d/sing-box /etc/init.d/podkop; do
		[ -f "$f" ] && cp "$f" "$DIR/init.d/" 2>/dev/null || true
	done
	ls /etc/rc.d/ >"$DIR/init.d/rc.d-listing.txt" 2>/dev/null || true

	cp /etc/sysctl.d/*.conf "$DIR/sysctl.d/" 2>/dev/null || true
	cp /etc/dnsmasq.d/*.conf "$DIR/dnsmasq.d/" 2>/dev/null || true
	cp /etc/crontabs/root "$DIR/crontab-root" 2>/dev/null || true
	cp /etc/dropbear/authorized_keys "$DIR/dropbear-authorized_keys" 2>/dev/null || true
	[ -f /etc/rc.local ] && cp /etc/rc.local "$DIR/rc.local" 2>/dev/null || true
	[ -f /etc/firewall.user ] && cp /etc/firewall.user "$DIR/firewall.user" 2>/dev/null || true

	nft list ruleset >"$DIR/live/nft.ruleset" 2>/dev/null || true
	ip rule >"$DIR/live/ip-rule.txt" 2>/dev/null || true
	ip route >"$DIR/live/ip-route.txt" 2>/dev/null || true
	ip route show table podkop >"$DIR/live/ip-route-podkop.txt" 2>/dev/null || true
	logread | tail -400 >"$DIR/live/logread-tail.txt" 2>/dev/null || true

	curl -fsS -m 5 -H "$AUTH" http://127.0.0.1:9090/proxies/main-out \
		>"$DIR/live/clash-main-out.json" 2>/dev/null \
		|| wget -qO- --timeout=4 --header="$AUTH" http://127.0.0.1:9090/proxies/main-out \
			>"$DIR/live/clash-main-out.json" 2>/dev/null || true

	NOW=$(grep -o '"now":"[^"]*"' "$DIR/live/clash-main-out.json" 2>/dev/null | head -1)
	PIN=$(cat /root/kotikey-pinned-main-out 2>/dev/null)
	YT=$(curl -4 -sS -m10 -o /dev/null -w '%{http_code}' https://www.youtube.com/generate_204 2>/dev/null || echo fail)

	cat >"$DIR/HEALTH.txt" <<EOF
WR3000P snapshot $STAMP (local: $(date))
uptime: $(uptime)
sing-box pid: $(pidof sing-box)
pin=$PIN
clash $NOW
youtube_check=$YT
usb_mount=$(grep ' /mnt/usb ' /proc/mounts 2>/dev/null)
EOF

	cat >"$DIR/RESTORE-HINT.txt" <<'EOF'
См. ops/scripts/wr3000p-lan-recover.sh в репозитории cursor-cloud.
Критично: podkop-tg-pick = enforce-pin, /root/kotikey-lock-main4, main-4-out.
Не восстанавливать podkop-path-watch.bak без disable-path-watch.
EOF

	tar -czf "$ROOT/archive/wr3000p-WORKING-$STAMP.tar.gz" -C "$ROOT/archive" "wr3000p-WORKING-$STAMP" 2>/dev/null || true
	printf '%s\n%s\n' "$DIR" "$(date)" >"$ROOT/CURRENT-WORKING.txt"
	logger -t wr-backup "saved $DIR"
	echo "$DIR"
	return 0
}

if do_backup "$USB_ROOT"; then USB_OK=1; fi
if do_backup "$OVERLAY_ROOT"; then OVERLAY_OK=1; fi

if [ "$USB_OK" -eq 0 ] && [ "$OVERLAY_OK" -eq 0 ]; then
	echo "BACKUP_FAIL: USB and overlay both failed"
	ls -la /mnt/usb 2>/dev/null || true
	exit 1
fi

echo "BACKUP_OK stamp=$STAMP usb=$USB_OK overlay=$OVERLAY_OK"
exit 0