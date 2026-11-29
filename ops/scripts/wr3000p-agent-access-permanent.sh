#!/bin/sh
# WR3000P: постоянный доступ агента — dropbear :2222 через Tailscale (НЕ RunSSH :22).
# Галочка «Enable Tailscale SSH» в LuCI сама отваливается: /etc/init.d/tailscale-no-ssh и boot-скрипты.
set -e
PATH=/usr/sbin:/usr/bin:/sbin:/bin

logger -t wr-agent-ssh "start"

[ -x /usr/bin/wr3000p-fix-dropbear-keys.sh ] && /usr/bin/wr3000p-fix-dropbear-keys.sh 2>/dev/null || true

for PUB in \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag" \
	"ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000"; do
	grep -qF "$PUB" /etc/dropbear/authorized_keys 2>/dev/null || echo "$PUB" >> /etc/dropbear/authorized_keys
done

if ! uci -q get dropbear.alt.Port >/dev/null 2>&1; then
	uci add dropbear dropbear
	uci rename dropbear.@dropbear[-1]='alt'
fi
uci set dropbear.alt=dropbear
uci set dropbear.alt.enable='1'
uci set dropbear.alt.Port='2222'
uci set dropbear.alt.Interface=''
uci set dropbear.alt.PasswordAuth='on'
uci set dropbear.alt.RootPasswordAuth='on'
uci commit dropbear
/etc/init.d/dropbear restart

if ! uci show firewall 2>/dev/null | grep -q 'Allow-SSH-2222-Tailscale'; then
	uci add firewall rule
	uci set firewall.@rule[-1].name='Allow-SSH-2222-Tailscale'
	uci set firewall.@rule[-1].src='tailscale'
	uci set firewall.@rule[-1].dest='*'
	uci set firewall.@rule[-1].proto='tcp'
	uci set firewall.@rule[-1].dest_port='2222'
	uci set firewall.@rule[-1].target='ACCEPT'
	uci commit firewall
	/etc/init.d/firewall reload
fi

# LuCI Tailscale SSH (:22) — не для агента; после ребута снова выключим без перезапуска tailscale.
tailscale set --ssh=false --accept-risk=lose-ssh 2>/dev/null || true

if [ ! -x /etc/init.d/tailscale-no-ssh ]; then
	cat > /etc/init.d/tailscale-no-ssh << 'EOF'
#!/bin/sh /etc/rc.common
START=99
boot() { sleep 30; tailscale set --ssh=false --accept-risk=lose-ssh 2>/dev/null; }
start() { boot; }
EOF
	chmod +x /etc/init.d/tailscale-no-ssh
	/etc/init.d/tailscale-no-ssh enable
fi

# UCI: снять галочку SSH, чтобы LuCI не путала
if uci -q get tailscale.settings >/dev/null 2>&1; then
	uci set tailscale.settings.ssh='0' 2>/dev/null || true
	uci commit tailscale 2>/dev/null || true
fi

echo "=== WR AGENT ACCESS OK ==="
netstat -lnpt 2>/dev/null | grep ':2222' || ss -lnpt 2>/dev/null | grep ':2222' || true
echo "Cloud: ssh -p 2222 root@100.104.207.62"
logger -t wr-agent-ssh "done"