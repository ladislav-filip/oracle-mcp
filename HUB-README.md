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

## Požadavky

- Docker s **min. ~4 GB RAM** pro kontejner
- `shm-size` alespoň **1g** (viz příklady níže)
- Pro SQLcl MCP server: [Oracle SQLcl 25.2.2 Downloads](https://www.oracle.com/sqlcl/download/sqlcl-downloads-25.2.2.html)
  nebo přímý ZIP [sqlcl-latest.zip](https://download.oracle.com/otn_software/java/sqldeveloper/sqlcl-latest.zip)

## Rychlý start – `docker run`

```bash
docker pull pilifs/oracle-xe-mcp:21.3.0

docker run -d --name oracle-xe-mcp \
  -p 1521:1521 \
  -p 5500:5500 \
  -e ORACLE_PWD=OracleDev1 \
  --shm-size=1g \
  pilifs/oracle-xe-mcp:21.3.0
```

Po startu sledujte logy, dokud neuvidíte `DATABASE IS READY TO USE!` (první start může trvat několik minut):

```bash
docker logs -f oracle-xe-mcp
```

Ověření připojení:

```bash
docker exec -it oracle-xe-mcp sqlplus eshop_reader/EshopReader1@XEPDB1
```

```sql
SELECT COUNT(*) FROM eshop.products;  -- očekáváno 8
EXIT;
```

## Rychlý start – `docker compose`

Uložte jako `docker-compose.yml` (nebo použijte soubor z repozitáře) a spusťte:

```yaml
services:
  oracle-xe-mcp:
    image: pilifs/oracle-xe-mcp:21.3.0
    container_name: oracle-xe-mcp
    ports:
      - "1521:1521"
      - "5500:5500"
    environment:
      ORACLE_PWD: OracleDev1
    shm_size: 1g
```

```bash
docker compose up -d
docker compose logs -f oracle-xe-mcp
```

Volitelně mapujte porty a heslo SYS přes `.env`:

```env
ORACLE_PORT=1521
ORACLE_EM_PORT=5500
ORACLE_PWD=OracleDev1
```

```yaml
services:
  oracle-xe-mcp:
    image: pilifs/oracle-xe-mcp:21.3.0
    container_name: oracle-xe-mcp
    ports:
      - "${ORACLE_PORT:-1521}:1521"
      - "${ORACLE_EM_PORT:-5500}:5500"
    environment:
      ORACLE_PWD: ${ORACLE_PWD:-OracleDev1}
    shm_size: 1g
```

```bash
docker compose up -d
```

## Výchozí hesla

| Účel | Hodnota |
|------|---------|
| SYS / SYSTEM / PDBADMIN | `OracleDev1` (`ORACLE_PWD`) |
| `eshop_reader` | `EshopReader1` |
| `eshop_admin` | `EshopAdmin1` |
| `eshop` (schéma) | `EshopSchema1` |

Hesla aplikačních účtů (`eshop_reader`, `eshop_admin`, `eshop`) jsou v image „zapečená“ z buildu – mění se uvnitř databáze (`ALTER USER`). Proměnná `ORACLE_PWD` při startu kontejneru ovlivňuje heslo SYS / SYSTEM.

## Připojení

| Účel | Connection string |
|------|-------------------|
| Čtení (MCP, reporty) | `eshop_reader/EshopReader1@//localhost:1521/XEPDB1` |
| Zápis / administrace eshopu | `eshop_admin/EshopAdmin1@//localhost:1521/XEPDB1` |
| Vlastník schématu | `eshop/EshopSchema1@//localhost:1521/XEPDB1` |
| SYSDBA | `sys/OracleDev1@//localhost:1521/XEPDB1 as sysdba` |
| Oracle EM Express | https://localhost:5500/em/ |

V SQL klientech používejte schéma velkými písmeny: `SELECT * FROM ESHOP.PRODUCTS;`

## SQLcl MCP server

Pro lokální MCP server nad touto databází použijte Oracle SQLcl `25.2.0+`.
Windows postup je v [`SQLCL-MCP-WINDOWS.md`](SQLCL-MCP-WINDOWS.md).

- Oficiální download: [Oracle SQLcl 25.2.2 Downloads](https://www.oracle.com/sqlcl/download/sqlcl-downloads-25.2.2.html)
- Přímý ZIP: [sqlcl-latest.zip](https://download.oracle.com/otn_software/java/sqldeveloper/sqlcl-latest.zip)

## Tagy

| Tag | Popis |
|-----|--------|
| `21.3.0` | Oracle XE 21.3.0 + eshop MCP seed |
| `latest` | Stejná image jako `21.3.0` (pokud je na Hubu publikována) |

## Licence

Image je odvozena od oficiální [Oracle Database Express Edition](https://www.oracle.com/database/technologies/appdev/xe.html). Použití Oracle Database podléhá [Oracle Free Use Terms](https://www.oracle.com/downloads/licenses/oracle-free-license.html). Před produkčním nasazením si ověřte licenční podmínky.
