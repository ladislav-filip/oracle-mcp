# Oracle XE MCP

Předpřipravená Docker image **Oracle Database 21c Express Edition** pro lokální vývoj a testování s **Model Context Protocol (MCP)** nástroji a SQL klienty (DBeaver, sqlplus, …).

Na rozdíl od čistého Oracle XE image **není potřeba** první start s init skripty ani volume – databáze, uživatelé i ukázková data jsou už uvnitř image.

## Co image obsahuje

- **Oracle 21c XE** (PDB `XEPDB1`, listener na portu `1521`)
- Schéma **`ESHOP`** – 5 tabulek (kategorie, produkty, zákazníci, objednávky, položky)
- Ukázková data (8 produktů, objednávky, …)
- Aplikační účty:
  - `eshop_reader` – pouze `SELECT`
  - `eshop_admin` – plná práva nad schématem `ESHOP`
  - `eshop` – vlastník schématu

## Rychlý start

```bash
docker pull pilifs/oracle-xe-mcp:21.3.0

docker run -d --name oracle-xe-mcp \
  -p 1521:1521 -p 5500:5500 \
  -e ORACLE_PWD=OracleDev1 \
  --shm-size=1g \
  pilifs/oracle-xe-mcp:21.3.0
```

Po startu počkejte, až kontejner projde health checkem / v logu uvidíte `DATABASE IS READY TO USE!`.

## Výchozí hesla

| Účel | Hodnota |
|------|---------|
| SYS / SYSTEM / PDBADMIN | `OracleDev1` (`ORACLE_PWD`) |
| `eshop_reader` | `EshopReader1` |
| `eshop_admin` | `EshopAdmin1` |
| `eshop` (schéma) | `EshopSchema1` |

Hesla lze změnit uvnitř běžící databáze (`ALTER USER`); v image jsou „zapečená“ z buildu.

## Připojení

| Účel | Connection string |
|------|-------------------|
| Čtení (MCP, reporty) | `eshop_reader/EshopReader1@//localhost:1521/XEPDB1` |
| Zápis / administrace eshopu | `eshop_admin/EshopAdmin1@//localhost:1521/XEPDB1` |
| SYSDBA | `sys/OracleDev1@//localhost:1521/XEPDB1 as sysdba` |
| Oracle EM Express | https://localhost:5500/em/ |

Ověření:

```sql
SELECT COUNT(*) FROM eshop.products;  -- očekáváno 8
```

## Tagy

| Tag | Popis |
|-----|--------|
| `21.3.0` | Oracle XE 21.3.0 + eshop MCP seed |

## Požadavky

- Docker s **min. ~4 GB RAM** pro kontejner
- `shm-size` alespoň **1g** (viz příklad `docker run`)

## Licence

Image je odvozena od oficiální [Oracle Database Express Edition](https://www.oracle.com/database/technologies/appdev/xe.html). Použití Oracle Database podléhá [Oracle Free Use Terms](https://www.oracle.com/downloads/licenses/oracle-free-license.html). Před produkčním nasazením si ověřte licenční podmínky.
