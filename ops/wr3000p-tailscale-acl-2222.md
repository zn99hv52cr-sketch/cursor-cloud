# Tailscale ACL: доступ к WR dropbear :2222

**Важно:** блок **`"ssh": [...]`** в ACL — только для **Tailscale SSH** (порт **22**).  
На **dropbear :2222** он **не влияет**.

Нужна обычная запись в **`"acls": [...]`** с портом **`2222`**.

## Куда зайти

1. [https://login.tailscale.com/admin/acls](https://login.tailscale.com/admin/acls)  
   (или **Admin console → Access controls → General access rules**).
2. **Edit ACL file** — JSON/HuJSON.

## Что добавить

В массив **`"acls"`** (перед любыми `deny`, если есть) добавь:

```jsonc
// Cloud Agent + твои устройства → WR dropbear :2222
{
  "action": "accept",
  "src": [
    "100.66.76.102",
    "cursor-cloud",
    "tag:cursor-cloud",
    "autogroup:member"
  ],
  "dst": [
    "100.104.207.62:2222",
    "cudy-wr3000p:2222"
  ]
}
```

Сохрани ACL (**Save**). Обычно применяется за 10–30 секунд.

## Проверка

На WR (уже настроено):

```sh
nft list chain inet fw4 input | grep 2222
```

С **ПК** (PowerShell):

```powershell
ssh -p 2222 root@100.104.207.62
```

На WR счётчик `Allow-SSH-2222-tailscale0` (**packets**) должен стать **> 0**.  
Если SSH ок, а счётчик **0** — пакеты режет **Tailscale ACL**, не fw4.

## Частая ошибка

Правило вида `"dst": ["cudy-wr3000p:22"]` или только **`"ssh"`** — открывает **22**, не **2222**.