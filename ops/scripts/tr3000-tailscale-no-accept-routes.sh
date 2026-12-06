#!/bin/sh
# TR advertises 192.168.1.254/32 (MGTS modem) for remote Tailscale clients.
# TR itself must NOT accept-routes — otherwise Tailscale table 52 steals
# 192.168.1.x onto tailscale0 and the modem is unreachable via eth0 (even
# ping from the router fails). LAN clients then also lose http://192.168.1.254/.
#
# Safe / idempotent. Called from rc.local and tr3000-tailnet-pin.sh.
sleep 5
tailscale set --accept-routes=false >/dev/null 2>&1 || true
logger -t tr-ts-routes "accept-routes=false (protect MGTS 192.168.1.254 via eth0)"
