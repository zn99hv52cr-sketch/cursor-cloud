# Один раз — чтобы агент больше не просил чинить SSH руками

## В чём злость (и ты прав)

С облака **502 / timeout** — это **ACL tailnet** + иногда **RunSSH выключен на WR**.  
Пока в Cursor Environment нет **API-ключа**, агент **не может** сам нажать Save в админке Tailscale.

## Вариант A (лучший): API key в секретах Cloud Agent Environment

1. [Tailscale → Settings → Keys](https://login.tailscale.com/admin/settings/keys) → **Generate API access token** (90 дней, Owner).
2. Cursor → **Cloud Agent → Environment → Secrets** (тот же environment, что WR-репо) → добавь:

   - Name: `TAILSCALE_API_KEY`
   - Value: `tskey-api-...` (не путать с `tskey-auth-` для роутеров)

3. Перезапусти агента / rebuild environment (чтобы сработал `start-tailscale.sh`).

Скрипт `ops/scripts/tailnet-acl-ensure-wr-access.sh` **сам** допишет правила `ssh` и `:2222` для `tag:cursor-cloud` → WR/TR.

## Вариант B: Self-hosted worker на домашнем ПК (без API key)

На **ПК в домашней сети** (где открывается `ssh -p 2222 root@192.168.1.1`):

```bash
agent login
agent worker start
```

Пока worker онлайн, Cloud Agent может ходить на WR по **LAN**, минуя ACL на 100.66.76.102.

## WR всё равно должен слушать :2222

Один раз с LuCI (или когда агент снова зайдёт):

```sh
curl -fsSL …/wr3000p-ssh-fix-now.sh | sh
```

Дальше держит **cron** `wr3000p-ssh-watchdog.sh` (ставится тем же скриптом).