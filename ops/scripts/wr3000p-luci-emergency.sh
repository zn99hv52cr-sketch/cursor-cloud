#!/bin/sh
# Вставить в LuCI → System → Terminal на WR3000P (YouTube + Cursor + SSH агента).
PATH=/usr/sbin:/usr/bin:/sbin:/bin
BASE="${WR_SCRIPTS_BASE:-https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts}"

curl -fsSL "$BASE/wr3000p-fix-dropbear-keys.sh" -o /tmp/wr-fix-ak.sh && sh /tmp/wr-fix-ak.sh
curl -fsSL "$BASE/wr3000p-agent-access.sh" -o /tmp/wr-agent-ak.sh && sh /tmp/wr-agent-ak.sh
curl -fsSL "$BASE/wr3000p-now.sh" | sh