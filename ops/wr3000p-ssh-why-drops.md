# WR3000P: почему «Enable Tailscale SSH» отваливается

**Не баг LuCI.** На роутере специально стоит защита от Tailscale RunSSH на порту **22**:

- Скрипт `/etc/init.d/tailscale-no-ssh` через ~30 с после ребута выполняет `tailscale set --ssh=false`.
- Аварийные скрипты (`wr3000p-lan-recover.sh`, аналог на TR) тоже глушат RunSSH, чтобы не зависеть от ACL админки Tailscale.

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