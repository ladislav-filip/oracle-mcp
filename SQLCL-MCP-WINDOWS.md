# SQLcl MCP server pro lokální Oracle XE na Windows

Tento postup nastaví Oracle SQLcl MCP server na Windows a připojí ho k databázi z
`docker-compose.prebuilt.yml`. SQLcl MCP server neběží jako další Docker kontejner:
spouští ho MCP klient přes `stdio` a SQLcl používá uložená připojení z profilu
aktuálního Windows uživatele.

## 1. Spuštění databáze

V kořeni repozitáře spusťte:

```powershell
Copy-Item .env.example .env
docker compose -f docker-compose.prebuilt.yml up -d
docker compose -f docker-compose.prebuilt.yml logs -f oracle-xe
```

Počkejte na hlášku `DATABASE IS READY TO USE!`.

Kontejner z `docker-compose.prebuilt.yml` publikuje Oracle listener na
`localhost:1521` a používá PDB `XEPDB1`.

Rychlé ověření přes sqlplus v kontejneru:

```powershell
docker exec -it oracle-xe sqlplus eshop_reader/EshopReader1@XEPDB1
```

```sql
SELECT COUNT(*) FROM eshop.products;
EXIT;
```

Očekávaný počet produktů je `8`.

## 2. Instalace SQLcl a Javy

SQLcl MCP server vyžaduje:

- Oracle SQLcl `25.2.0` nebo novější
- Java Runtime Environment `17` nebo `21`

Použijte **Oracle JDK 21 LTS**. SQLcl MCP dokumentace uvádí Javu `17` nebo
`21`; novější ne-LTS verze, například `Oracle.JDK.26`, proto pro tento návod
nedoporučujeme. Může fungovat, ale přidává zbytečné riziko nekompatibility.

### Varianta A: instalace přes winget

Nejrychlejší varianta na Windows je instalace přes `winget`:

```powershell
winget install -e --id Oracle.JDK.21
winget install -e --id Oracle.SQLcl
```

Otevřete nový PowerShell a ověřte instalaci:

```powershell
java -version
sql -version
```

Pokud příkaz `sql` není dostupný ani v novém terminálu, zkontrolujte uživatelskou
proměnnou `Path`.

### Varianta B: ruční instalace z Oracle webu

Pokud na Windows Java není nainstalovaná, nainstalujte JDK 21. Doporučená
oficiální cesta je Oracle Java Downloads:

- [Oracle Java Downloads](https://www.oracle.com/java/technologies/downloads/)
- [Instalace JDK 21 na Windows](https://docs.oracle.com/en/java/javase/21/install/installation-jdk-microsoft-windows-platforms.html)

Stáhněte Windows x64 installer pro JDK 21, spusťte `.exe` instalátor a otevřete
nový PowerShell. Ověření:

```powershell
java -version
```

SQLcl stáhněte jako ZIP z Oracle webu a rozbalte ho například do
`C:\Tools\sqlcl`:

- [Oracle SQLcl Downloads](https://www.oracle.com/sqlcl/download/sqlcl-downloads-25.2.2.html)
- [Přímý ZIP sqlcl-latest.zip](https://download.oracle.com/otn_software/java/sqldeveloper/sqlcl-latest.zip)

Ověření:

```powershell
& "C:\Tools\sqlcl\bin\sql.exe" -version
java -version
```

Pokud chcete používat příkaz `sql` bez absolutní cesty, přidejte
`C:\Tools\sqlcl\bin` do uživatelské proměnné `Path` a otevřete nový terminál.

## 3. Uložení připojení pro MCP

SQLcl MCP server nepoužívá connection string přímo z konfigurace MCP klienta.
Pracuje s uloženými SQLcl připojeními v adresáři `%USERPROFILE%\.dbtools`.
Pro MCP musí být u připojení uložené heslo, proto použijte `-savepwd`.

Spusťte SQLcl. Po instalaci přes `winget`:

```powershell
sql /nolog
```

Po ručním rozbalení do `C:\Tools\sqlcl`:

```powershell
& "C:\Tools\sqlcl\bin\sql.exe" /nolog
```

V SQLcl vytvořte čtecí připojení:

```sql
conn -save oracle_xe_eshop_reader -savepwd eshop_reader/EshopReader1@//localhost:1521/XEPDB1
SELECT COUNT(*) FROM eshop.products;
EXIT;
```

Doporučené připojení pro MCP je `eshop_reader`, protože má jen `SELECT` práva.
Pro administrativní testy lze obdobně uložit i účet `eshop_admin`, ale používejte ho
jen tam, kde opravdu potřebujete zápis:

```sql
conn -save oracle_xe_eshop_admin -savepwd eshop_admin/EshopAdmin1@//localhost:1521/XEPDB1
```

Výchozí hesla odpovídají `.env.example` a předpřipravené image:

- `eshop_reader` / `EshopReader1`
- `eshop_admin` / `EshopAdmin1`
- `eshop` / `EshopSchema1`
- `sys`, `system`, `pdbadmin` / `OracleDev1`

## 4. Konfigurace MCP klienta v Cursoru

V projektu vytvořte nebo upravte soubor `.cursor/mcp.json`:

```json
{
  "mcpServers": {
    "oracle-sqlcl-xe": {
      "type": "stdio",
      "command": "C:\\Tools\\sqlcl\\bin\\sql.exe",
      "args": ["-mcp"]
    }
  }
}
```

Po změně restartujte MCP servery v Cursoru, případně restartujte Cursor. MCP klient
spustí SQLcl automaticky, až bude server potřeba.

Pokud máte SQLcl v `Path`, můžete místo absolutní cesty použít:

```json
{
  "mcpServers": {
    "oracle-sqlcl-xe": {
      "type": "stdio",
      "command": "sql",
      "args": ["-mcp"]
    }
  }
}
```

Do MCP konfigurace nedávejte databázové heslo. Heslo je uložené v SQLcl connection
store pomocí `conn -save ... -savepwd`.

## 5. Restrict level

SQLcl MCP server se bez další konfigurace spouští v nejpřísnějším režimu
`restrict level 4`. Ten blokuje host příkazy, skripty a citlivější operace.
Pro běžné dotazy nad lokální ukázkovou databází ho ponechte:

```json
"args": ["-mcp"]
```

Pokud později potřebujete povolit spouštění SQL skriptů přes `@` nebo `@@`, ale dál
blokovat host příkazy, použijte level `1`:

```json
"args": ["-R", "1", "-mcp"]
```

Plný přístup `-R 0` používejte jen vědomě a ne pro běžnou práci agenta.

## 6. Ověření z MCP klienta

Po restartu MCP serverů se v klientovi musí objevit server `oracle-sqlcl-xe` a jeho
nástroje. V promptu pak požádejte agenta například:

```text
Použij SQLcl MCP server, připoj se k uloženému připojení oracle_xe_eshop_reader
a zjisti počet řádků v ESHOP.PRODUCTS.
```

Nebo:

```text
Přes uložené připojení oracle_xe_eshop_reader vypiš tabulky ve schématu ESHOP.
```

Pokud klient připojení nenajde, ověřte, že jste `conn -save ... -savepwd` spustili
pod stejným Windows uživatelem, pod kterým běží Cursor nebo jiný MCP klient.

## 7. Nejčastější problémy

`The Network Adapter could not establish the connection`

- kontejner neběží nebo ještě není připravený
- ověřte `docker ps` a logy přes
  `docker compose -f docker-compose.prebuilt.yml logs oracle-xe`
- ověřte, že port `1521` není obsazený jinou databází

`ORA-01017: invalid username/password`

- připojení bylo uložené s jiným heslem
- smažte nebo přepište uložené připojení přes SQLcl a znovu použijte `-savepwd`

MCP server se v klientovi nespustí

- ověřte absolutní cestu k `sql.exe`
- ověřte `java -version`
- restartujte MCP servery nebo celý Cursor

MCP klient nevidí uložené připojení

- uložená připojení jsou per Windows uživatel v `%USERPROFILE%\.dbtools`
- vytvořte připojení stejným uživatelem, který spouští MCP klienta

## Reference

- Oracle SQLcl MCP Server: SQLcl `25.2.0+`, Java `17` nebo `21`
- SQLcl MCP se spouští přes `sql -mcp`
- SQLcl MCP používá uložená SQLcl připojení vytvořená pomocí `conn -save ... -savepwd`
