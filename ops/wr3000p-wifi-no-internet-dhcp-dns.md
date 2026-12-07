# WR3000P: на Wi‑Fi «нет интернета», помогает VPN на телефоне

## Корневая причина (07.12.2026)

В DHCP для LAN было:

```text
dhcp.lan.dhcp_option='6,192.168.1.1/24'
```

Опция **6 = DNS**. Значение должно быть **IP без маски**: `6,192.168.1.1`.

С `/24` клиенты (особенно iOS) получают битый DNS → сразу после коннекта к Wi‑Fi «без интернета» / ошибка сети. VPN на телефоне поднимает **свой DNS** и обходит поломку — поэтому «спасает».

### Фикс (уже на роутере)

```sh
uci -q delete dhcp.lan.dhcp_option
uci add_list dhcp.lan.dhcp_option='6,192.168.1.1'
uci commit dhcp
/etc/init.d/dnsmasq restart
# проверка:
grep dhcp-option /var/etc/dnsmasq.conf.cfg*
# → dhcp-option=lan,6,192.168.1.1
```

На телефоне: забыть сеть Maggot-Network / Maggot-Network_5G и подключиться снова (новый DHCP lease).

## Вторая линия (прокси)

`google.com` / `cursor.com` → FakeIP `198.20.x` → FI VLESS. Когда FI `:443` с WR таймаутится, сайты через списки podkop тоже «падают». Cursor при этом может показать **403 Not Supported in Your Region** (уходит в RU CGNAT).

Сейчас urltest FI ~250 ms OK; в логах были массовые `i/o timeout` к `89.125.57.161` / `185.141.217.43`.

Captive probes вынесены в `/etc/dnsmasq.d/captive-direct.conf` (мимо FakeIP).

## Mesh на WR

| Параметр | Значение |
|----------|----------|
| iface | `wireless.mesh0` на `radio1` (5 GHz ch 149) |
| mesh_id | `Maggot-Mesh` |
| encryption | SAE (в uci), `mesh_fwding=1`, в `br-lan` |
| **estab_plinks** | **0** |

Mesh **поднят, но пиров нет** — второй узел не в сетке. `C0:09:25:2D:4D:00` в mpath — это **Xiaomi TV Box** (`192.168.1.164`) как обычный STA, не mesh-сосед.

Пока `estab_plinks=0`, mesh на покрытие не влияет; телефон ходит только в AP `Maggot-Network` / `_5G`.
