# TR3000: постоянный доступ Cloud Agent (Tailscale)

Роутер: **cudy-tr3000**, Tailscale `100.81.160.52`, LAN `192.168.2.1`. MagicDNS на роутере **не включать**.

## Что уже работает (без твоего клика)

Агент заходит по **dropbear на порту 2222**, ключ `wr3000p_ed25519` (тот же, что на WR3000P).

В Cursor Cloud секрет **`CUDY_TR3000_SSH_KEY`** — это **тело** приватного ключа (не путь). `ops/scripts/cloud-agent-env-install.sh` пишет его в `~/.ssh/wr3000p_ed25519` при старте среды.

```bash
ssh -p 2222 -i ~/.ssh/wr3000p_ed25519 root@100.81.160.52
```

Порт **22** на этом IP перехватывает **Tailscale SSH** — без браузера облако туда не попадёт.

Публичный ключ агента (уже должен быть в `/etc/dropbear/authorized_keys` на TR):

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag
```

Проверка с агента: `ssh tr3000 'echo OK'` при `~/.ssh/config` → `Port 2222`.

---

## Вариант A — разовый пуск через Tailscale SSH (порт 22)

Когда агент пишет:

```text
# Tailscale SSH requires an additional check.
# To authenticate, visit: https://login.tailscale.com/a/...
```

1. Открой ссылку **под аккаунтом sharpmaind** (не «Machines → …» в админке).
2. Подтверди доступ для узла агента (**cursor-cloud**, `100.66.76.102`).
3. В тот же запуск агента команда повторится и пройдёт.

Актуальная ссылка (22 ноя 2026):  
https://login.tailscale.com/a/lbc2a33f2ae846  

(При новой сессии URL может смениться — смотри вывод `tailscale ssh` / `ssh root@100.81.160.52` в логе агента.)

После клика доступен:

```bash
tailscale ssh root@100.81.160.52
```

Это **не заменяет** 2222: на TR снова `RunSSH: true` после ребута, и снова понадобится `/a/...` для новой машины/сессии.

---

## Вариант B — политика SSH в Tailscale Admin (стабильнее для :22)

[Admin Console → SSH](https://login.tailscale.com/admin/acls) (или Access controls → SSH):

Пример правила:

| From | To | Action |
|------|-----|--------|
| `autogroup:member` | tag или имя `cudy-tr3000` | SSH as root |

Или явно разрешить исходящий SSH с тега/узла `cursor-cloud` на `100.81.160.52`.

Сохранить ACL, при первом входе с нового агента — один раз `/a/...` как выше.

---

## Для Cloud Agent — что реально включать

**Облако НЕ использует «Tailscale SSH» на порту 22.** Оно заходит так же, как на WR:

```text
ssh -p 2222 -i wr3000p_ed25519 root@100.81.160.52
```

Один раз с LAN (Termius):

```sh
wget -O- "https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/fi-vps-outage-runbook-dead/ops/scripts/tr3000-agent-access-permanent.sh" | sh
```

В админке Tailscale **дополнительно** (если нужен ещё и `tailscale ssh` с телефона на :22) — [Access controls → SSH](https://login.tailscale.com/admin/acls), в JSON:

```json
"ssh": [
  {
    "action": "accept",
    "src": ["tag:cursor-cloud"],
    "dst": ["tag:TR3000"],
    "users": ["root"]
  }
]
```

У **cursor-cloud** и **cudy-tr3000** должны быть теги; **Check mode: Off** для этого правила (или один раз клик `/a/...`).

**Не включай** на роутере routine `tailscale up --ssh` / полный `tailscale restart` — убивает rx и podkop. RunSSH на :22 **выключен** специально; агент = **2222**.

---

## Вариант C — постоянно без Tailscale SSH (рекомендуется для агента)

Один раз с дома (LAN `ssh root@192.168.2.1` или LuCI → Terminal):

```sh
# 1) Ключ агента в authorized_keys
grep -q 'cursor-wr3000p-diag' /etc/dropbear/authorized_keys 2>/dev/null || \
  echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag' >> /etc/dropbear/authorized_keys

# 2) Второй dropbear — порт 2222 (облако всегда сюда)
uci -q get dropbear.alt.Port || {
  uci set dropbear.alt=dropbear
  uci set dropbear.alt.enable='1'
  uci set dropbear.alt.Port='2222'
  uci set dropbear.alt.PasswordAuth='on'
  uci set dropbear.alt.RootPasswordAuth='on'
  uci commit dropbear
  /etc/init.d/dropbear restart
}

# 3) Отключить перехват SSH на 22
tailscale set --ssh=false --accept-risk=lose-ssh

# 4) После ребута снова выключить RunSSH
cat > /etc/init.d/tailscale-no-ssh << 'EOF'
#!/bin/sh /etc/rc.common
START=99
boot() { sleep 25; tailscale set --ssh=false --accept-risk=lose-ssh 2>/dev/null; }
start() { boot; }
EOF
chmod +x /etc/init.d/tailscale-no-ssh
/etc/init.d/tailscale-no-ssh enable
```

Готовый скрипт (LuCI/LAN): `ops/scripts/tr3000-enable-remote-access.sh` — LuCI/HTTP; для полного набора выше дополни пункты 2–4.

Агент в Cloud Environment должны держать:

- `TS_AUTHKEY` — многоразовый ключ Tailscale (обновлять до ~янв 2027).
- При старте сессии: `tailscale up --auth-key="$TS_AUTHKEY" --hostname=cursor-cloud --accept-routes=false`
- **Не** использовать `--accept-routes=true` (не тянуть `192.168.2.0/24` на агента).

---

## LuCI с любого устройства с Tailscale

Для человека (ноут / телефон / PC), не для Cloud Agent.

| URL | Когда использовать |
|-----|--------------------|
| `http://100.81.160.52/` | Надёжный вариант — MagicDNS не нужен |
| `https://cudy-tr3000.tailab2ae5.ts.net/` | Tailscale Serve (в клиенте включён MagicDNS) |
| `http://192.168.2.1/` | Если на клиенте включены Accept Routes / subnet routes |

Скрипт на роутере: `ops/scripts/tr3000-luci-tailscale.sh` (или `tr3000-enable-remote-access.sh`).

- `uhttpd` слушает `0.0.0.0:80`, `rfc1918_filter=0` (иначе отсекает Tailscale CGNAT).
- HTTPS Serve на `:443` → `127.0.0.1:80`.
- **Не** включать `tailscale serve --http=80`: на сыром IP будет `404 page not found`.
- На WAN разрешён UDP `41641` (прямой WG с пирами за CGNAT).

Пока в статусе пира **`relay … rx 0`** без handshake — TCP до роутера нет (ни LuCI, ни `:2222`). После `direct …` или ненулевого rx LuCI открывается.

## LuCI для Cloud Agent?

**Нет** как замены SSH. Агент в облаке не «кликает» веб-интерфейс; проверка с агента: `curl -sS -o /dev/null -w '%{http_code}\n' http://100.81.160.52/` → `200`.

## Настоящая причина повторяющегося `rx 0` (найдена 23 ноя 2026)

Симптом выглядел как проблема доступа, а был проблемой **управляющего канала tailscaled**.

Что наблюдалось: с агента `tailscale ping` отвечал `pong via DERP(hel)`, но любое TCP-соединение на `:2222` висело и в статусе стояло `tx N rx 0`. На роутере картина была зеркальной: `tailscale status` показывал узел агента как `offline, last seen 41m ago`, его собственный `tailscale ping` до агента давал `timed out`, а TCP на агента — `http=000`.

Почему так: в цепочке `mangle_output` таблицы `PodkopTable` правило `ip daddr 198.18.0.0/15 ... meta mark set 0x00100000` имело ненулевой счётчик, то есть **собственные сокеты tailscaled** (управляющий long-poll и DERP) разрешались через fakeip и уходили в sing-box. При каждом перезапуске sing-box эти соединения рвались, netmap роутера замерзал, и пиры начинали выглядеть offline. DERP-сокет при этом оставался жив, поэтому disco-ping отвечал и узел казался рабочим — именно это сбивало диагностику с толку.

Постоянное решение — `ops/scripts/tr3000-tailnet-pin.sh` плюс `ops/scripts/tr3000-tailscale-watchdog.sh`, устанавливаются одной командой `ops/scripts/tr3000-tailscale-unfreeze.sh`:

- первым правилом в `mangle` и `mangle_output` ставится `meta mark and 0xff0000 == 0x80000 return` — этой меткой tailscaled помечает свои сокеты, так что они больше не попадают в podkop;
- `ip daddr 100.64.0.0/10 return` в тех же цепочках и `ip rule ... priority 90 to 100.64.0.0/10 table main` (раньше правила podkop с приоритетом 105);
- `/etc/dnsmasq.d/tailscale-direct.conf` резолвит `tailscale.com` и `tailscale.io` напрямую, минуя fakeip;
- пин вызывается из cron каждую минуту, из `/etc/init.d/tailnet-pin` (`S98`) при загрузке и последней строкой `/usr/bin/podkop-tun-up`;
- сторож раз в пять минут ловит заморозку по трём признакам (`BackendState` не `Running`, жалобы health на map poll, ни одного живого пира при живом WAN) и перезапускает tailscaled с паузой 15 минут.

Проверено `ops/scripts/tr3000-resilience-test.sh`: после полного удаления правил cron вернул их за 13 секунд, после `/etc/init.d/podkop restart` правила стояли уже на 30-й секунде, доступ агента и YouTube/Instagram/Telegram не прерывались.

Важно: контроллер sing-box слушает только `192.168.2.1:9090`. Обращение к `127.0.0.1:9090` отклоняется, и закрепление узла молча не срабатывает — в скриптах должен быть LAN-адрес.

## Если LuCI без терминала и SSH просит ключ

В этой сборке (OpenWrt 25.12, Cudy) нет `luci-app-ttyd`, пункта **System → Terminal** не существует, а `luci-app-tailscale` установлен неполно: страница `Службы → Tailscale` отдаёт 404 на `view/tailscale.js`, и в репозитории пакета нет, так что переустановить его нечем.

Вход с ПК на Windows: `ssh -p 2222 root@192.168.2.1` из PowerShell. Если отвечает `Permission denied (publickey)`, пароль для dropbear выключен — включается в **System → Administration**: задать root-пароль в секции **Router Password**, затем в **SSH Access** отметить **Password authentication** и **Allow root logins with password**.

## Симптом `rx 0` (после ребута «агент не заходит»)

В `tailscale status` на агенте: `cudy-tr3000 … active; relay "hel", tx … rx 0` — до роутера **нет входящего** пути (DERP-only + firewall/dropbear).

**Один раз с LAN** (LuCI → System → **Terminal**, или `ssh root@192.168.2.1`):

Скопируй на роутер и выполни `ops/scripts/tr3000-fix-agent-access-lan.sh` (LuCI Terminal: вставь содержимое целиком, или с ПК `scp` + `sh`).

Скрипт: ключ агента, **dropbear :2222 на всех интерфейсах**, firewall **tailscale → 2222**, **RunSSH=false**.

Проверка с телефона с Tailscale:

```sh
ssh -p 2222 root@100.81.160.52
```

Если с телефона ок, а агент всё ещё `rx 0` — в [админке Tailscale](https://login.tailscale.com/admin/machines) у **cudy-tr3000**: снять key expiry, переподключить; на роутере проверить, что **UDP 41641** не режется провайдером (иначе останется relay).

После успешной проверки напиши агенту **«доступ открыт»** — сразу выполнится `tr3000-hdrezka-mitv-apply.sh`.

## Сводка

| Способ | Нужен ты | Постоянство |
|--------|----------|-------------|
| `ssh -p 2222` + ключ | Нет (если ключ и 2222 на месте) | Да |
| Клик `/a/...` | Да, раз на связку агент↔аккаунт | Повтор при новой VM/ссылке |
| ACL SSH в админке | Настройка один раз | Да, с редким `/a/` |
| `tailscale set --ssh=false` + 2222 | Один раз с LAN | Да |
| LuCI Terminal + `fix-agent-access-lan.sh` | Один раз с LAN | Чинит `rx 0` / 2222 |