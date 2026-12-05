# Tailscale: SSH на WR3000P с cloud-агента

С облака одновременно ломаются **Tailscale SSH (:22, 502)** и **dropbear (:2222, timeout)**, если в **ACL tailnet** нет правил. С роутера всё может быть ок.

IP cloud-агента: **`100.66.76.102`** (`cursor-cloud`).  
WR: **`100.104.207.62`** (`cudy-wr3000p`).

## 1. Admin → Access controls → Edit ACL file

Добавь (или проверь) **оба** блока.

### Tailscale SSH (порт 22, команда `tailscale ssh`)

```jsonc
"ssh": [
  {
    "action": "accept",
    "src": ["tag:cursor-cloud", "100.66.76.102"],
    "dst": ["cudy-wr3000p", "100.104.207.62", "tag:tr3000"],
    "users": ["root", "autogroup:nonroot"]
  }
],
```

Проверка **Check mode** в **SSH rules** — **выключен** для этого правила.

### Обычный TCP на dropbear 2222

В массив **`"acls"`**:

```jsonc
{
  "action": "accept",
  "src": ["tag:cursor-cloud", "100.66.76.102", "autogroup:member"],
  "dst": ["cudy-wr3000p:2222", "100.104.207.62:2222"]
}
```

**Save** → подожди ~30 с.

## 2. На WR (LuCI → Execute commands или LAN SSH)

```sh
curl -fsSL https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts/wr3000p-ssh-fix-now.sh | sh
```

Скрипт: ключи, **:2222**, firewall на `tailscale0`, **`tailscale set --ssh`**, отключает **`tailscale-no-ssh`**, cron watchdog.

## 3. Проверка

С ПК в tailnet:

```powershell
ssh -p 2222 root@100.104.207.62
```

На WR:

```sh
nft list chain inet fw4 input | grep 2222
```

При успешном SSH счётчик правила должен расти. Если с ПК ок, а с облака нет — проблема только в **ACL** для `100.66.76.102`.

## Частые косяки

| Симптом | Причина |
|--------|--------|
| `502 Bad Gateway` на `tailscale ssh` | Нет блока **`"ssh"`** или RunSSH выключен на WR (`tailscale-no-ssh`) |
| Timeout на `:2222` | Нет **`acls`** на **`:2222`** (не путать с `:22`) |
| Галочка Tailscale SSH слетает | **System → Startup → `tailscale-no-ssh`** — Disable |