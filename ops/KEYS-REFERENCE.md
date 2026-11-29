# SSH / API keys (public only — private keys never in git)

## Cloud Agent → Cudy dropbear **:2222**

| Comment | Public key (full line for `authorized_keys`) | Private key lives |
|---------|---------------------------------------------|-------------------|
| **cursor-cloud-tr3000** (актуальный для облака) | `ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPi1U3bTk9JUyrnSU1tWTe6QZdbJN3wJr5CqBDbevIqT cursor-cloud-tr3000` | Cursor Cloud secret **`CUDY_TR3000_SSH_KEY`** → `~/.ssh/wr3000p_ed25519`; копия в user store `cursor-cloud-tr3000` |
| **cursor-wr3000p-diag** (старый из README/скриптов) | `ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGdYxd9EAfEsQipBfEwneZqUjd3RL3LZQat39Hj8K2gb cursor-wr3000p-diag` | **`/root/.ssh/id_ed25519` на TR3000** (OpenSSH, 412 байт). **Не** совпадает с `CUDY_TR3000_SSH_KEY`. |

Fingerprint **cursor-cloud-tr3000**: `SHA256:+bU1Sadt8EQgbJhRiGlfhpWUTJV49RiMIfZRTgyWusU`

### Где должны стоять публичные строки

| Роутер | Tailscale | `authorized_keys` на 2026-11-23 USB снимок TR |
|--------|-----------|--------------------------------------------------|
| **TR3000** | `100.81.160.52` | да: `andrei-pc-cudy`, `cursor-wr3000p-diag`, `cursor-cloud-tr3000` |
| **WR3000P** | `100.104.207.62` | облако **не принимает** ни cloud, ни diag — на WR **нет** этих строк в живом `dropbear` (или другой файл/инстанс) |

Порт **22** = Tailscale SSH (не для агента). Агент = **2222**.

## Tailnet / Clash (не SSH)

| Secret / const | Use |
|----------------|-----|
| **`TAILSCALE_AUTHKEY`** | облако в tailnet (`cursor-cloud`) |
| **`diag9090wr`** | Bearer для `http://<router>:9090` на WR (в скриптах) |
| TR Clash API | `http://192.168.2.1:9090` (не `127.0.0.1` на TR) |

## Историческая путаница (из транскрипта bc-3725a80b)

- В `ops/tr3000-agent-access.md` и `tr3000-agent-access-permanent.sh` прописан **diag** pubkey.
- В секрет **`CUDY_TR3000_SSH_KEY`** залит **cursor-cloud-tr3000** — с ним TR SSH работает.
- Пользователь «добавлял ключи», но на **WR** облако всё ещё видит `Permission denied` → нужна строка **cursor-cloud-tr3000** (или замена секрета на приватник от **diag**, если на WR только diag).

Скрипт на WR: `ops/scripts/wr3000p-grant-cloud-ssh.sh` (подставляет cloud pubkey + firewall :2222 tailscale).