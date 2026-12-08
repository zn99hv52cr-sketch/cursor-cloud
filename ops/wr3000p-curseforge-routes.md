# WR3000P: CurseForge / Overwolf через VPN

07.12.2026: на `podkop.main.user_domains` добавлены:

- `curseforge.com`, `www.curseforge.com`, `api.curseforge.com`
- `forgecdn.net`, `media.forgecdn.net`, `edge.forgecdn.net`, `apps.forgecdn.net`, `static-edge.forgecdn.net`
- `overwolf.com`, `www.overwolf.com`, `download.overwolf.com`, `content.overwolf.com`, `live-manifest.overwolf.com`
- `forgesvc.net`, `addons-ecs.forgesvc.net`
- `cursecdn.com`, `clientupdate-v6.cursecdn.com`

Проверка: `nslookup media.forgecdn.net 192.168.1.1` → `198.20.x` (FakeIP).

На ПК после добавления: `ipconfig /flushdns`, перезапуск установщика CurseForge.
DHCP `6,192.168.1.1/24` не менять.
