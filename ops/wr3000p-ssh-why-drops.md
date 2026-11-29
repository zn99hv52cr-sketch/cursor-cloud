# WR3000P: почему «Enable Tailscale SSH» отваливается

**Если галочка слетает после ребута:** на WR отключи **System → Startup → `tailscale-no-ssh`** (старый скрипт с TR).

**Нормальный путь:** LuCI **Enable Tailscale SSH** + автонастройка firewall + правило во вкладке **Tailscale SSH** в админке.

**Как заходить агенту и с ПК:** обычный **dropbear на порту 2222**, не галочка «Enable Tailscale SSH».

С облака / с ПК в tailnet:

```text
ssh -p 2222 root@100.104.207.62
```

Один раз на WR (с ПК в Wi‑Fi роутера):

```sh
curl -fsSL https://raw.githubusercontent.com/zn99hv52cr-sketch/cursor-cloud/cursor/wr3000p-yt-cursor-hotfix-dead/ops/scripts/wr3000p-agent-access-permanent.sh | sh
```

В LuCI на странице Tailscale полезно нажать **«Автонастройка файрвола»** и **«Сохранить и применить»**, но доступ всё равно через **:2222**, а не RunSSH.