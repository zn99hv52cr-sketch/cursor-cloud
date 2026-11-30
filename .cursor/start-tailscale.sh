#!/usr/bin/env bash
# Cloud Agent: join tailnet on boot and stay ready for `tailscale ssh` to Cudy routers.
set -euo pipefail

mkdir -p /tmp/cursor
TS_STATE_DIR="${TAILSCALE_STATE_DIR:-/var/lib/tailscale}"
TS_SOCKET="${TAILSCALE_SOCKET:-/var/run/tailscale/tailscaled.sock}"
TS_HOSTNAME="${TAILSCALE_HOSTNAME:-cursor-cloud}"

if ! command -v tailscaled >/dev/null 2>&1; then
	echo "start-tailscale: tailscaled missing (install phase should install it)" >&2
	exit 0
fi

sudo mkdir -p /var/run/tailscale "$TS_STATE_DIR"

# nft iptables rejects Tailscale's --nfmask connmark rules, so TCP to peers
# (SSH :22/:2222) times out while DERP ping still works. Force legacy iptables.
if [ -x /usr/sbin/iptables-legacy ]; then
	sudo update-alternatives --set iptables /usr/sbin/iptables-legacy >/dev/null 2>&1 || true
	sudo update-alternatives --set ip6tables /usr/sbin/ip6tables-legacy >/dev/null 2>&1 || true
fi

if ! pgrep -x tailscaled >/dev/null 2>&1; then
	sudo tailscaled \
		--state="${TS_STATE_DIR}/tailscaled.state" \
		--socket="$TS_SOCKET" \
		>>/tmp/cursor/start-tailscale.log 2>&1 &
	for _ in $(seq 1 30); do
		sudo tailscale --socket="$TS_SOCKET" status >/dev/null 2>&1 && break
		sleep 1
	done
fi

if [ -z "${TAILSCALE_AUTHKEY:-}" ]; then
	echo "start-tailscale: TAILSCALE_AUTHKEY not set; skipping tailscale up" >>/tmp/cursor/start-tailscale.log
	exit 0
fi

# Dashboard paste often adds a trailing newline; API keys are not auth keys.
TS_AUTHKEY="$(printf '%s' "$TAILSCALE_AUTHKEY" | tr -d '\n\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
if [ -z "$TS_AUTHKEY" ]; then
	echo "start-tailscale: TAILSCALE_AUTHKEY empty after trim; skipping tailscale up" >>/tmp/cursor/start-tailscale.log
	exit 0
fi
if [[ "$TS_AUTHKEY" == tskey-api-* ]]; then
	echo "start-tailscale: secret is API key (tskey-api-...); need Auth key (tskey-auth-...) from Settings → Keys" >>/tmp/cursor/start-tailscale.log
	exit 0
fi

# Re-auth with key so every fresh VM joins without a browser link.
sudo tailscale --socket="$TS_SOCKET" up \
	--auth-key="$TS_AUTHKEY" \
	--hostname="$TS_HOSTNAME" \
	--accept-routes \
	--ssh \
	>>/tmp/cursor/start-tailscale.log 2>&1 || true

if [ -n "${TAILSCALE_API_KEY:-}" ] && [ -x /agent/repos/cursor-cloud/ops/scripts/tailnet-acl-ensure-wr-access.sh ]; then
	bash /agent/repos/cursor-cloud/ops/scripts/tailnet-acl-ensure-wr-access.sh \
		>>/tmp/cursor/start-tailscale.log 2>&1 || true
fi

# Cloud VM rule 520 sends 192.168/16 to main — breaks subnet routes via TR (192.168.2.x).
for _tn in 192.168.2.0/24 192.168.1.254/32; do
	sudo ip rule add to "$_tn" lookup 52 priority 100 2>/dev/null || true
done

sudo tailscale --socket="$TS_SOCKET" status >>/tmp/cursor/start-tailscale.log 2>&1 || true
