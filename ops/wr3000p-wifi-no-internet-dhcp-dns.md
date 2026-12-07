# WR3000P Wi‑Fi / DNS notes

## DHCP DNS option

На роутере **намеренно**:

```text
dhcp.lan.dhcp_option='6,192.168.1.1/24'
```

Не менять на `6,192.168.1.1` без явной просьбы владельца.

(07.12.2026 ошибочно «исправляли» на IP без `/24` — **откатили**.)

## Mesh

`Maggot-Mesh` на 5 GHz (`wireless.mesh0`): интерфейс up, **`estab_plinks=0`** — пиров нет.
