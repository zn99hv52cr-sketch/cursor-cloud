#!/usr/bin/env bash
# Cloud Agent: apply wr3000p-now.sh on WR3000P when SSH key or OPENWRT_PASSWORD works.
set -euo pipefail
HOST="${WR_HOST:-100.104.207.62}"
PORT="${WR_SSH_PORT:-2222}"
KEY="${HOME}/.ssh/wr3000p_ed25519"
NOW_URL="${WR_NOW_URL:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts/wr3000p-now.sh}"

ssh_wr() {
	if [ -f "$KEY" ] && ssh -p "$PORT" -i "$KEY" -o BatchMode=yes -o ConnectTimeout=12 \
		-o StrictHostKeyChecking=accept-new "root@${HOST}" 'echo PING' 2>/dev/null; then
		ssh -p "$PORT" -i "$KEY" -o ConnectTimeout=30 -o StrictHostKeyChecking=accept-new \
			"root@${HOST}" "$@"
		return 0
	fi
	if [ -n "${OPENWRT_PASSWORD:-}" ]; then
		sshpass -p "$OPENWRT_PASSWORD" ssh -p "$PORT" -o PreferredAuthentications=password \
			-o PubkeyAuthentication=no -o ConnectTimeout=12 -o StrictHostKeyChecking=accept-new \
			"root@${HOST}" "$@"
		return 0
	fi
	echo "No SSH: add cursor-cloud-tr3000 or cursor-wr3000p-diag to WR authorized_keys, or set OPENWRT_PASSWORD" >&2
	exit 1
}

ssh_wr "curl -fsSL '$NOW_URL' | sh"