#!/bin/sh
# WR3000P: path-watch переводит на main-2-out — отключаем при фиксированном pin.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
touch /root/kotikey-lock-main4 2>/dev/null

killall podkop-path-watch 2>/dev/null || true
if [ -f /usr/bin/podkop-path-watch ]; then
	grep -q kotikey-lock-main4 /usr/bin/podkop-path-watch 2>/dev/null && exit 0
	cp -a /usr/bin/podkop-path-watch /usr/bin/podkop-path-watch.bak-before-lock 2>/dev/null || true
	cat >/usr/bin/podkop-path-watch <<'EOF'
#!/bin/sh
# Disabled: main-out pinned (see /root/kotikey-lock-main4).
[ -f /root/kotikey-lock-main4 ] && exit 0
exec /usr/bin/podkop-path-watch.bak-before-lock "$@"
EOF
	chmod +x /usr/bin/podkop-path-watch
fi

if [ -x /etc/init.d/podkop-path-watch ]; then
	/etc/init.d/podkop-path-watch stop 2>/dev/null || true
	/etc/init.d/podkop-path-watch disable 2>/dev/null || true
fi

logger -t wr-disable-path "main-4 lock: no auto main-2-out"
exit 0