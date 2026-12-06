# MGTS modem `192.168.1.254` unreachable

## Topology

- MGTS CPE: `192.168.1.254`
- TR3000 WAN (`eth0`): `192.168.1.72/24`, gateway `192.168.1.254`
- TR LAN: `192.168.2.0/24`
- Tailscale on TR **advertises** `192.168.1.254/32` + `192.168.2.0/24` so remote clients can open the modem / LAN via TR

## Failure mode

If TR has `--accept-routes=true` (`RouteAll`), Tailscale installs the approved subnet into **table 52**:

```text
ip route get 192.168.1.254
# BAD:  … dev tailscale0 table 52
# GOOD: … dev eth0 src 192.168.1.72
```

Then even the router cannot ping its own gateway; LAN `http://192.168.1.254/` dies. (Regression seen after a LuCI debug session that set `accept-routes=true`.)

## Fix

```sh
tailscale set --accept-routes=false
# keep advertising:
#   192.168.1.254/32
#   192.168.2.0/24
```

Persist: `/usr/bin/tr3000-tailscale-no-accept-routes.sh` from `rc.local` + `tr3000-tailnet-pin.sh`.

## Check

```sh
ip route get 192.168.1.254          # eth0
ping -c 2 192.168.1.254             # ok
curl -sS -o /dev/null -w '%{http_code}\n' http://192.168.1.254/   # 401 from RV6699
tailscale debug prefs | grep RouteAll   # false
```

Remote Tailscale clients still need **Accept routes** on the *client* to use the advertised `/32`.
