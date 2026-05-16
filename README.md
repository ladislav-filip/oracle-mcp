# Oracle MCP – lokální Oracle XE s testovacím eshopem

Repozitář obsahuje **Docker infrastrukturu** pro Oracle Database 21c Express Edition s ukázkovým schématem `ESHOP` a aplikačními účty. Slouží jako lokální databáze pro **Model Context Protocol (MCP)** nástroje, SQL klienty (DBeaver, sqlplus) a vývoj – **neobsahuje vlastní MCP server**, pouze připravená data a připojení.

## Co projekt nabízí

| Režim | Soubor | Popis |
|-------|--------|--------|
| Vývoj / reset dat | [`docker-compose.yml`](docker-compose.yml) | Oficiální Oracle image + volume + idempotentní startup skripty |
| Předpřipravená DB | [`docker-compose.prebuilt.yml`](docker-compose.prebuilt.yml) | Vlastní nebo Hub image, rychlý start bez init skriptů |

V obou režimech:

- PDB **`XEPDB1`**, listener na portu **`1521`**
- Schéma **`ESHOP`** – 5 tabulek a ukázková data
- Účty **`eshop`** (vlastník), **`eshop_reader`** (SELECT), **`eshop_admin`** (plná práva nad `ESHOP`)

## Požadavky

- Docker Desktop (Windows: doporučen WSL2 backend)
- cca **4 GB RAM** pro kontejner, `shm_size: 1g` (nastaveno v compose)
- Oracle účet a přijetí licence na [Oracle Container Registry](https://container-registry.oracle.com) – jen pro režim vývoje a vlastní build (u předpřipravené Hub image stačí `docker pull`)

## Rychlý start (předpřipravená image z Docker Hub)

Bez buildu a bez Oracle registry – vhodné pro MCP a rychlé testy:

```bash
cp .env.example .env
docker compose -f docker-compose.prebuilt.yml up -d
docker compose -f docker-compose.prebuilt.yml logs -f oracle-xe
```

Počkejte na hlášku `DATABASE IS READY TO USE!` v logu (první start může trvat několik minut).

Ověření:

```bash
docker exec -it oracle-xe sqlplus eshop_reader/EshopReader1@XEPDB1
```

```sql
SELECT COUNT(*) FROM eshop.products;  -- očekáváno 8
EXIT;
```

Výchozí image: `pilifs/oracle-xe-mcp:21.3.0` (přepíšte přes `ORACLE_IMAGE` v `.env`).

## Rychlý start (vývoj – base image + init skripty)

1. Přihlášení do Oracle Container Registry (jednorázově, viz [Přístup do Oracle Container Registry](#přístup-do-oracle-container-registry)):

```bash
docker login container-registry.oracle.com
```

2. Konfigurace – **všechna čtyři hesla jsou povinná** (`docker-compose.yml` je bez nich nespustí):

```bash
cp .env.example .env
# upravte ORACLE_PWD, ESHOP_SCHEMA_PWD, ESHOP_READER_PWD, ESHOP_ADMIN_PWD
```

3. Spuštění:

```bash
docker compose up -d
docker compose logs -f oracle-xe
```

4. Ověření – stejné jako výše (`eshop_reader`, `SELECT COUNT(*) FROM eshop.products`).

Startup skripty v [`docker/startup/`](docker/startup/) se spouštějí automaticky při prvním vytvoření databáze (abecedně `00` → `03`).

## Připojení

| Účel | Connection string |
|------|-------------------|
| Čtení (MCP, reporty, AI agenti) | `eshop_reader/<ESHOP_READER_PWD>@//localhost:1521/XEPDB1` |
| Zápis / administrace eshopu | `eshop_admin/<ESHOP_ADMIN_PWD>@//localhost:1521/XEPDB1` |
| Vlastník schématu | `eshop/<ESHOP_SCHEMA_PWD>@//localhost:1521/XEPDB1` |
| Administrace (SYS) | `sys/<ORACLE_PWD>@//localhost:1521/XEPDB1 as sysdba` |
| Oracle EM Express | https://localhost:5500/em/ |

### Výchozí hesla

Hodnoty z [`.env.example`](.env.example) (u předpřipravené image jsou „zapečené“ z buildu):

| Proměnná / účet | Výchozí hodnota |
|-----------------|-----------------|
| `ORACLE_PWD` (SYS, SYSTEM, PDBADMIN) | `OracleDev1` |
| `ESHOP_SCHEMA_PWD` (`eshop`) | `EshopSchema1` |
| `ESHOP_READER_PWD` (`eshop_reader`) | `EshopReader1` |
| `ESHOP_ADMIN_PWD` (`eshop_admin`) | `EshopAdmin1` |

Porty: `ORACLE_PORT` (1521), `ORACLE_EM_PORT` (5500).

V SQL Editoru používejte schéma velkými písmeny: `SELECT * FROM ESHOP.PRODUCTS;`

## Eshop schéma

Vlastník objektů: uživatel **`eshop`**, PDB: **`XEPDB1`**.

| Tabulka | Popis |
|---------|--------|
| `categories` | Kategorie produktů |
| `products` | Produkty včetně ceny a skladu |
| `customers` | Zákazníci |
| `orders` | Objednávky |
| `order_items` | Položky objednávek |

**Ukázková data** (po prvním seedu): 3 kategorie, 8 produktů, 4 zákazníci, 5 objednávek a odpovídající položky. Seed v [`02_seed.sql`](docker/startup/02_seed.sql) je idempotentní – při neprázdné tabulce `products` se znovu nevloží.

DDL a granty jsou idempotentní (`01_schema.sql`, `03_users.sql`).

## Uživatelské účty

| Účet | Oprávnění |
|------|-----------|
| `eshop` | Vlastník schématu `ESHOP` (`CONNECT`, `RESOURCE`, kvóta na `USERS`) |
| `eshop_reader` | `SELECT` na tabulky a sekvence schématu `ESHOP` |
| `eshop_admin` | `ALL PRIVILEGES` na objekty `ESHOP`, kvóta na tablespace |

Hesla se při vývojovém režimu nastavují z `.env` skriptem [`00_init_users.sh`](docker/startup/00_init_users.sh).

## Konfigurace (`.env`)

| Proměnná | Popis |
|----------|--------|
| `ORACLE_PWD` | Heslo SYS / SYSTEM / PDBADMIN |
| `ESHOP_SCHEMA_PWD` | Heslo vlastníka `eshop` |
| `ESHOP_READER_PWD` | Heslo `eshop_reader` |
| `ESHOP_ADMIN_PWD` | Heslo `eshop_admin` |
| `ORACLE_PORT`, `ORACLE_EM_PORT` | Mapování portů na host |
| `ORACLE_IMAGE` | Image pro `docker-compose.prebuilt.yml` |
| `DOCKERHUB_USER` | Uživatel pro [`docker/push-image.ps1`](docker/push-image.ps1) |

## Reset databáze (vývojový režim)

```bash
docker compose down -v
docker compose up -d
```

U předpřipravené image stačí znovu vytvořit kontejner (`docker compose -f docker-compose.prebuilt.yml up -d --force-recreate`); data jsou v image, ne ve volume.

## Vlastní Docker image

Místo mountu startup skriptů a volume při každém prvním startu můžete **zapečetit** databázi do vlastní image:

- uživatelé `eshop`, `eshop_reader`, `eshop_admin` s hesly z `.env` / `.env.example`
- schéma `ESHOP` a ukázková data

### Sestavení

Vyžaduje přihlášení k Oracle Container Registry a stažený base image `21.3.0-xe`. První build trvá obvykle **15–35 minut** (vytvoření DB + seed, timeout ve skriptu 35 min).

**Windows (PowerShell):**

```powershell
.\docker\build-image.ps1
```

**Linux / macOS / Git Bash:**

```bash
chmod +x docker/build-image.sh
./docker/build-image.sh
```

Výchozí lokální tag: `oracle-mcp/eshop-xe:21.3.0`. Hesla se berou z `.env`, jinak z výchozích hodnot `.env.example`.

**Způsob sestavení:**

| Metoda | Příkaz | Výsledek |
|--------|--------|----------|
| `docker commit` (výchozí) | `build-image.ps1` / `build-image.sh` | Rychlejší, image zastaveného kontejneru |
| Export `oradata` + Dockerfile | `-ExportOradata` / `EXPORT_ORADATA=1` | Reprodukovatelnější build přes [`docker/Dockerfile`](docker/Dockerfile) |

Spuštění vlastní image:

```bash
# v .env: ORACLE_IMAGE=oracle-mcp/eshop-xe:21.3.0
docker compose -f docker-compose.prebuilt.yml up -d
```

U tohoto režimu **nepoužívejte** volume `oracle-data` ani mount `docker/startup`.

### Poznámky k vlastní image

- `ORACLE_PWD` a hesla eshop účtů musí při buildu odpovídat hodnotám uvnitř image. Změna `ORACLE_PWD` v `.env` po buildu nezmění SYS heslo – použijte `docker exec oracle-xe ./setPassword.sh <nové_heslo>`.
- Image je velká (řádově několik GB) – adresář `docker/.build/` je v [`.gitignore`](.gitignore).

### Push na Docker Hub

**Licence:** Image obsahuje Oracle Database – ověřte [Oracle Free Use Terms](https://www.oracle.com/downloads/licenses/oracle-free-license.html) před veřejným sdílením.

```bash
docker login
# DOCKERHUB_USER v .env nebo parametr -DockerHubUser
```

```powershell
.\docker\push-image.ps1
# volitelně: .\docker\push-image.ps1 -AlsoLatest
```

```bash
./docker/push-image.sh
```

Výchozí vzdálený název: `<DOCKERHUB_USER>/oracle-xe-mcp:21.3.0`. Popis na Hubu: zkopírujte [`docker/hub-README.md`](docker/hub-README.md) do *Repository → Edit → Full description*.

## Přístup do Oracle Container Registry

Oficiální image `container-registry.oracle.com/database/express:21.3.0-xe` vyžaduje bezplatný Oracle účet a souhlas s licencí.

### 1. Vytvoření Oracle účtu

[Registrace Oracle účtu](https://profile.oracle.com/myprofile/account/create-account.jspx) – stejný e-mail a heslo použijte pro `docker login`.

### 2. Přijetí licence

1. Přihlaste se na [container-registry.oracle.com](https://container-registry.oracle.com).
2. **Database** → **Express** → tag `21.3.0-xe`.
3. Přijměte **Oracle Free Use Terms** u repozitáře.

### 3. Přihlášení Dockeru

```bash
docker login container-registry.oracle.com
docker pull container-registry.oracle.com/database/express:21.3.0-xe
```

### Časté problémy

| Problém | Řešení |
|---------|--------|
| `unauthorized: authentication required` | Znovu `docker login`, zkontrolujte Oracle účet |
| `pull access denied` | Na webu registry přijměte licenci u Express / `21.3.0-xe` |
| Přihlášení na webu jde, pull ne | `docker logout container-registry.oracle.com` a přihlaste se znovu |
| `set ORACLE_PWD in .env` při `docker compose up` | Zkopírujte `.env.example` → `.env` a vyplňte všechna povinná hesla |
| ORA-01017 / chybí účty eshop | Viz [DBeaver a ruční init](#dbeaver-a-ruční-init) |

### DBeaver a ruční init

Nastavení připojení:

- **Username:** `eshop_admin` nebo `eshop_reader`
- **Password:** z `.env` (`ESHOP_ADMIN_PWD` / `ESHOP_READER_PWD`)
- **Service name:** `XEPDB1`

Když účty po startu neexistují, startup skript mohl selhat (často **CRLF** v `.sh` na Windows). Repozitář má [`.gitattributes`](.gitattributes) (`*.sh text eol=lf`); po klonu zkontrolujte konce řádků nebo znovu checkoutněte skripty.

Ověření účtů:

```bash
docker exec oracle-xe bash -c "sqlplus -s / as sysdba <<'EOF'
ALTER SESSION SET CONTAINER = XEPDB1;
SELECT username FROM dba_users WHERE username LIKE 'ESHOP%';
EXIT;
EOF"
```

Ruční doplnění (hesla podle `.env`):

```bash
docker exec -e ESHOP_SCHEMA_PWD=EshopSchema1 -e ESHOP_READER_PWD=EshopReader1 -e ESHOP_ADMIN_PWD=EshopAdmin1 oracle-xe bash /opt/oracle/scripts/startup/00_init_users.sh
docker exec oracle-xe bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/01_schema.sql"
docker exec oracle-xe bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/02_seed.sql"
docker exec oracle-xe bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/03_users.sql"
```

## Struktura projektu

```
docker-compose.yml              # vývoj: base image + volume + startup skripty
docker-compose.prebuilt.yml     # běh z předpřipravené / vlastní image
.env.example                    # vzor konfigurace
.gitattributes                  # LF pro *.sh (Windows)
docker/
  Dockerfile                    # image z exportovaného oradata (ExportOradata)
  .dockerignore
  build-image.ps1 / .sh         # sestavení image (commit nebo Dockerfile)
  hub-README.md                 # popis pro Docker Hub
  push-image.ps1 / .sh          # tag + push na Docker Hub
  startup/
    00_init_users.sh            # uživatelé eshop / reader / admin
    01_schema.sql               # DDL tabulek
    02_seed.sql                 # ukázková data
    03_users.sql                # granty pro reader a admin
```

## Licence

Oracle Database podléhá [Oracle Free Use Terms](https://www.oracle.com/downloads/licenses/oracle-free-license.html). Použití oficiální image vyžaduje souhlas s licencí v [Oracle Container Registry](https://container-registry.oracle.com).
