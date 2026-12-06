# iOS: кнопка Wake Andrei-PC через WR3000P

Схема (надёжный путь):  
**iPhone → Tailscale → HTTP CGI на TR3000 → HTTP CGI на WR → etherwake → Andrei-PC**.

Прямой TCP cloud→WR часто таймаутит; TR↔WR direct стабилен. Magic packet уходит с WR в LAN.

**Проверено 2026-12-06:** MAC `1c:1b:0d:9f:70:c5`, IP `192.168.1.236`, CGI dry+WOL OK через `http://100.81.160.52/cgi-bin/wol-andrei?k=…`.

## 0. На ПК (один раз)

В BIOS/UEFI: **Wake on LAN / PME**.  
В Windows: NIC → Power Management → *Allow magic packet to wake*.  
Желательно **Ethernet** (Wi‑Fi WOL часто не работает).

**Andrei-PC на WR (проверено 2026-12-06):**  
MAC `1C:1B:0D:9F:70:C5`, IP `192.168.1.236` (dhcp static `Andrei-PC`).

## 1. На WR (один раз, с Wi‑Fi WR)

```sh
ssh -p 2222 root@192.168.1.1
wget -qO- 'https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr-ios-wol-andrei-f673/ops/scripts/wr3000p-install-wol-ios.sh' | sh
```

Скрипт печатает **URL с токеном**. Если `MAC=` пустой — пропиши вручную:

```sh
vi /etc/wol-andrei.conf
# MAC='aa:bb:cc:dd:ee:ff'
# HOST='andrei-pc'
```

Проверка с роутера: `/usr/bin/wr3000p-wol-andrei.sh`

## 2. iPhone — Быстрая команда (Shortcuts)

1. Установи **Tailscale** на iPhone, тот же аккаунт, узел online.  
2. **Команды** → **+** → название **Wake Andrei-PC**.  
3. Добавь действие **Получить содержимое URL** (Get Contents of URL):  
   - Метод: **GET**  
   - URL: тот, что напечатал install (`http://100.104.207.62/cgi-bin/wol-andrei?k=…`)  
4. (Опционально) **Показать уведомление** с ответом (`WOL_OK …`).  
5. В шаринге команды: **На экран «Домой»** / **Кнопка действия** / **Центр управления** / Siri «Wake Andrei».

Проверка без подъёма ПК: добавь в URL `&dry=1` — должно вернуть `OK dry`.

## 3. Запасной вариант — SSH в Shortcuts

Если HTTP с Tailscale ещё закрыт firewall’ом на WR, сначала:

```sh
wget -qO- 'https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/fi-vps-outage-runbook-dead/ops/scripts/wr3000p-open-luci-tailscale.sh' | sh
```

Либо на **домашнем Wi‑Fi WR** Shortcut → **Выполнить скрипт по SSH**:

- Host: `192.168.1.1`, Port `2222`, user `root`  
- Command: `/usr/bin/wr3000p-wol-andrei.sh`

## Безопасность

Токен в `/etc/wol-ios.token` (и в URL). CGI принимает только `100.x` / `192.168.1.x`. Не свети полный URL в публичных чатах.
