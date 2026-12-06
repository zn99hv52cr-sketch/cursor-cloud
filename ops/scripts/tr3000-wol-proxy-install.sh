#!/bin/sh
# TR3000: HTTP CGI proxy → WR WOL (for iOS when cloud→WR TCP is dead).
# Requires WR already installed (wr3000p-install-wol-ios.sh) with same token.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
TOKEN_FILE=/etc/wol-ios.token
WR_CGI="${WR_WOL_URL:-http://100.104.207.62/cgi-bin/wol-andrei}"

[ -s "$TOKEN_FILE" ] || {
	echo "Put the same token as WR into $TOKEN_FILE"
	exit 1
}
TOKEN=$(cat "$TOKEN_FILE")
mkdir -p /www/cgi-bin
cat >/www/cgi-bin/wol-andrei <<CGI
#!/bin/sh
printf 'Content-Type: text/plain; charset=utf-8\r\n\r\n'
TOKEN_OK=\$(cat $TOKEN_FILE 2>/dev/null)
k=""; dry=""
IFS='&'
for part in \${QUERY_STRING:-}; do
	case "\$part" in
		k=*) k=\${part#k=} ;;
		dry=*) dry=\${part#dry=} ;;
	esac
done
[ -n "\$TOKEN_OK" ] && [ "\$k" = "\$TOKEN_OK" ] || { echo FORBIDDEN; exit 0; }
case "\${REMOTE_ADDR:-}" in
	100.*|192.168.2.*|127.*|"") ;;
	*) echo "BAD_SRC \$REMOTE_ADDR"; exit 0 ;;
esac
if [ "\$dry" = 1 ]; then
	wget -qO- --timeout=8 "${WR_CGI}?k=\${TOKEN_OK}&dry=1" 2>/dev/null || echo DRY_FAIL
	exit 0
fi
wget -qO- --timeout=12 "${WR_CGI}?k=\${TOKEN_OK}" 2>/dev/null || echo WOL_FAIL
CGI
chmod +x /www/cgi-bin/wol-andrei
uci -q delete uhttpd.main.listen_http
uci add_list uhttpd.main.listen_http='0.0.0.0:80'
uci set uhttpd.main.redirect_https='0'
uci set uhttpd.main.rfc1918_filter='0'
uci commit uhttpd
/etc/init.d/uhttpd restart
echo "iOS URL: http://100.81.160.52/cgi-bin/wol-andrei?k=$TOKEN"
echo "dry:     http://100.81.160.52/cgi-bin/wol-andrei?k=$TOKEN&dry=1"
