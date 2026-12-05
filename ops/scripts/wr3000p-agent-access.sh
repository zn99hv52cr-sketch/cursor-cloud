#!/bin/sh
# Добавить SSH-ключи cloud-агента (чтобы снова заходить на WR3000P).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
AK=/etc/dropbear/authorized_keys
[ -x /usr/bin/wr3000p-fix-dropbear-keys.sh ] && /usr/bin/wr3000p-fix-dropbear-keys.sh 2>/dev/null || true
for PUB in \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag" \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000"; do
	grep -qF "$PUB" "$AK" 2>/dev/null || echo "$PUB" >> "$AK"
done
tailscale set --ssh=true 2>/dev/null || true
echo "agent keys ok"