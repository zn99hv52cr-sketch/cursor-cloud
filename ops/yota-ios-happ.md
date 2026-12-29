# Yota iPhone Happ profiles (2026-12-29)

iPhone user `iTruba` (Default-Squad) reported Happ drops on Yota LTE. Megafon had been working. Profiles tried: `Yota-1` and `Yota-2`.

## What was healthy

- Remnawave node `Fi- Finland` connected, Xray up.
- Panel `https://vpn2.sharpmaind.ru` answers from WR3000P and TR3000.
- Existing Yota hosts were unchanged:
  - `Yota-1`: VLESS WS `/vpn`, fingerprint `chrome`, `89.125.57.161:443`
  - `Yota-2`: VLESS gRPC `vpngrpc`, fingerprint `chrome`, same IP
- Default-Squad subscription already had Megafon/Dom.ru iOS variants (`fp=ios`, packet-up, Reality, CF), but no Yota equivalents.

## Live panel change

Added four hosts, same squad exclude list as `Yota-1`/`Yota-2` (visible to Default-Squad). Existing hosts were not edited.

| Remark | Transport | Fingerprint | Address |
|--------|-----------|-------------|---------|
| `🇫🇮 Yota iOS` | WS `/vpn` | ios | `89.125.57.161:443` |
| `🇫🇮 Yota packet-up iOS` | xHTTP packet-up `/xh/` | ios | `89.125.57.161:443` |
| `🇫🇮 Yota Reality` | Reality TCP, SNI `www.microsoft.com` | safari | `89.125.57.161:443` |
| `🇫🇮 Yota CF WS` | WS `/vpn` | safari | `home.sharpmaind.ru:443` |

Happ: refresh subscription, then try those four names. Old Yota-1/Yota-2 remain in the list.

## Routers (same day)

- WR3000P and TR3000 reach the panel; YouTube generate_204 and Telegram API succeed after a brief WR YouTube reset.
- WR sing-box still logs intermittent `dial tcp 89.125.57.161:443` / `185.141.217.43:443` i/o timeouts. TR timeouts are rarer. No router config was changed.
