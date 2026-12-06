# iOS Mail медленно на Wi‑Fi (WR3000P)

## Симптом

Нативный Mail на iPhone долго обновляется **на домашнем Wi‑Fi**, на LTE/5G — нормально.

## Причина

На WR для YouTube в `podkop.main.user_subnets` и в `podkop-tun-up` → `sbtun` висят широкие **Google CIDR** (`66.102.0.0/20`, `108.177.0.0/17`, `142.250.0.0/15`, …).

Gmail IMAP/SMTP резолвится в те же сети → на Wi‑Fi уходит в **FI VLESS**, на мобильной сети роутер не участвует.

iCloud/Yandex/Mail.ru по IP в эти CIDR не попадали (direct), но порты почты всё равно лучше явно держать в direct.

## Фикс (уже на роутере)

`/usr/bin/wr3000p-mail-direct.sh` — в sing-box **до** community/user proxy:

- TCP порты `110,143,465,587,993,995` → `direct-out`
- `domain_suffix` для Gmail / iCloud Mail / Outlook / Yandex / Mail.ru IMAP-SMTP → `direct-out`

Хук в `finish_hooks` у `/usr/bin/podkop-tun-up`.

Репо: `ops/scripts/wr3000p-mail-direct.sh`.

## Проверка

```sh
# на WR
jq -c '.route.rules[]' /etc/sing-box/config.json | head -10
# должны быть direct-out port [110…] и domain_suffix mail/gmail до main-out rule_set

nft get element inet PodkopTable podkop_subnets { 66.102.1.109 }
# HIT — CIDR ещё для YT, но :993 уже direct в sing-box
```

На iPhone (Wi‑Fi): обновить ящик Gmail — должно стать как на LTE.

## TR3000

На TR **той же проблемы не было**: в `user_subnets` нет Google CIDR под YouTube (YT идёт через FakeIP `russia_inside`, напр. `youtube.com` → `198.18.x`), а `imap.gmail.com` / iCloud резолвятся в реальные IP вне `@podkop_subnets` → уже **direct**.

На всякий случай поставлен тот же safety-хук: `/usr/bin/tr3000-mail-direct.sh` (из `ops/scripts/wr3000p-mail-direct.sh`) + строка в `podkop-tun-up`.
