# Kemerovo squad + Yota (2026-12-29)

Siberia / Yota. Named user `Sasha_Myaus` was on **Default-Squad only**. Kemerovo members at the time:

| User | Squads |
|------|--------|
| `Vitalina_Myaus` | Kemerovo only |
| `Myaus_A_A` | Default-Squad + Kemerovo |
| `Arisha` | Default-Squad + Kemerovo |
| `Sasha_Myaus` | Default-Squad (then added Kemerovo, Default kept) |

## Why Yota failed on Kemerovo

Kemerovo hosts were built for Beeline (`Kem-xHTTP`, `Kem-WS`, `Kem-gRPC`, …). All Yota hosts **excluded** the Kemerovo squad, so a Kemerovo-only subscription had no Yota profiles.

Kemerovo and Default both expose four inbounds: WS, gRPC, xHTTP, Reality on 443 (`vless-reality-248`). Extra Reality ports 2053/2083/2096 stay on Sveta-DomRu; squad inbound lists were not changed (that can bounce the node).

## Live panel change

- Removed Kemerovo from the exclude list of `Yota-1`, `Yota-2`, `Yota iOS`, `Yota packet-up iOS`, `Yota Reality`, `Yota CF WS`.
- Added Kemerovo-only hosts: `Kem-Yota-packet`, `Kem-Yota-iOS`, `Kem-Yota-WS-ff`, `Kem-Yota-Reality`, `Kem-Yota-CF`, `Kem-Yota-xHTTP-ff`.
- Existing `Kem-*` Beeline hosts left in place.
- Node stayed connected. Default-only users (for example `iTruba`) still do not see `Kem-*` hosts.

Happ: refresh subscription, then try `Kem-Yota-packet`, `Kem-Yota-Reality`, `Kem-Yota-CF`, `Kem-Yota-iOS`.
