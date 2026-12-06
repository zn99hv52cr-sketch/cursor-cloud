#!/bin/sh
# WR3000P: keep IMAP/SMTP/POP out of VLESS.
#
# YouTube was forced via broad Google CIDRs in podkop user_subnets / sbtun
# routes. Those same ranges cover Gmail IMAP/SMTP, so iOS Mail on Wi‑Fi
# went FI tunnel (slow) while cellular bypassed the router (fine).
#
# Inserts sing-box route rules (ports + mail host suffixes) to direct-out
# before community/user proxy rules. Safe to re-run; hooked from podkop-tun-up.
set -e
CFG=/etc/sing-box/config.json
OK=/etc/sing-box/config.json.ok
[ -s "$CFG" ] || exit 0
command -v jq >/dev/null 2>&1 || exit 0

TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT

jq '
  def is_mail:
    (.outbound=="direct-out")
    and (
      ((.port//[]) | index(993) != null)
      or ((.domain_suffix//[] | join(","))
          | (contains("gmail") or contains("mail.me") or contains("outlook")
             or contains("imap.") or contains("smtp.")))
    );
  (.route.rules | map(select(is_mail | not))) as $clean
  | ($clean | map(select(.action=="sniff" or .action=="hijack-dns" or .protocol=="quic"))) as $head
  | ($clean | map(select(.action!="sniff" and .action!="hijack-dns" and (.protocol!="quic" or .protocol==null)))) as $tail
  | .route.rules = (
      $head + [
        {
          "action": "route",
          "inbound": "tproxy-in",
          "outbound": "direct-out",
          "port": [110, 143, 465, 587, 993, 995]
        },
        {
          "action": "route",
          "inbound": "tproxy-in",
          "outbound": "direct-out",
          "domain_suffix": [
            "mail.me.com",
            "mail.icloud.com",
            "gmail.com",
            "googlemail.com",
            "imap.gmail.com",
            "smtp.gmail.com",
            "outlook.office365.com",
            "outlook.office.com",
            "mail.protection.outlook.com",
            "imap.yandex.ru",
            "smtp.yandex.ru",
            "imap.mail.ru",
            "smtp.mail.ru"
          ]
        }
      ] + $tail
    )
' "$CFG" > "$TMP"

jq empty "$TMP"
sing-box check -c "$TMP" >/dev/null

old=$(md5sum "$CFG" | awk '{print $1}')
new=$(md5sum "$TMP" | awk '{print $1}')
if [ "$old" = "$new" ]; then
	logger -t mail-direct "unchanged"
	exit 0
fi

cp -a "$TMP" "$CFG"
cp -a "$CFG" "$OK" 2>/dev/null || true
/etc/init.d/sing-box reload 2>/dev/null || /etc/init.d/sing-box restart 2>/dev/null || true
logger -t mail-direct "mail ports/domains -> direct-out"
