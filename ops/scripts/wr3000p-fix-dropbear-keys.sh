#!/bin/sh
# Dropbear на WR иногда отвечает «String too long» — чистим authorized_keys (оставляем короткие ed25519).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
AK=/etc/dropbear/authorized_keys
BK="/etc/dropbear/authorized_keys.bak.$(date +%s)"
[ -f "$AK" ] && cp "$AK" "$BK"
: > /tmp/ak.new
if [ -f "$AK" ]; then
	while IFS= read -r line || [ -n "$line" ]; do
		case "$line" in
			ssh-ed25519\ *)
				len=${#line}
				[ "$len" -gt 500 ] && continue
				grep -qF "$line" /tmp/ak.new 2>/dev/null && continue
				printf '%s\n' "$line" >> /tmp/ak.new
				;;
		esac
	done < "$AK"
fi
install -m 600 /tmp/ak.new "$AK"
rm -f /tmp/ak.new
wc -c "$AK"
echo "authorized_keys trimmed (backup $BK)"