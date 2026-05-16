---
name: oracle-sqlcl-mcp
description: >-
  Pracuje s Oracle databází přes MCP server user-oracle-sqlcl-xe (SQLcl): připojení
  uloženými connection jmény, schema_information pro strukturu schématu, sql_run pro
  dotazy. Použij při dotazech na Oracle, schémata (např. ESHOP), tabulky, ER diagramy,
  nebo když uživatel pracuje s tímto repozitářem oracle-mcp a databází XE/PDB.
---

# Oracle přes SQLcl MCP (projekt oracle-mcp)

## Před prací s nástroji

1. Ověř aktivní MCP server **user-oracle-sqlcl-xe** (deskriptory nástrojů v projektu:
   `mcps/user-oracle-sqlcl-xe/tools/*.json`). Před voláním nástroje si přečti příslušný
   JSON (povinné parametry, význam `execution_type`).
2. Lokální nasazení SQLcl MCP na Windows a Docker Oracle XE je v
   [SQLCL-MCP-WINDOWS.md](../../../SQLCL-MCP-WINDOWS.md) (kořen repozitáře).

## Pořadí kroků v databázi

1. **Připojení**  
   - Pokud volání nástroje skončí chybou typu „connection is null“ / není session,
     nejdřív připoj.  
   - **connections_list** — zjisti dostupná jména uložených připojení (názvy jsou
     **case-sensitive**). Filtruj podle `name` nebo `username`, případně `show_details: true`.  
   - **connect** s přesným `connection_name` z výpisu. **Neuhýdej jméno připojení.**

2. **Struktura schématu (data dictionary)**  
   - **schema_information** — primární nástroj pro tabulky, sloupce a vazby (FK) ve
     zvoleném schématu.  
   - Parametry: `schema` (např. `ESHOP` pro cizí schéma při čtenářském účtu),
     `level`: `BRIEF` / `DETAILED`, `filter`, `execution_type`.  
   - **Nepoužívej sql_run** k ručnímu čtení datového slovníku pro strukturu — tool
     dokumentace to výslovně odrazuje; `schema_information` je rychlejší a úplnější.

3. **SQL dotazy a DML/DDL**  
   - **sql_run** — SELECT a krátké operace; výsledky v CSV.  
   - **sqlcl_run** — specifické příkazy SQLcl (Liquibase, AWR, export APEX, atd.), ne
     běžný SELECT.  
   - Pro dlouhé skeny nastav u příslušného nástroje `execution_type: ASYNCHRONOUS` a
     případně sleduj `tool_request_id` / **request_status**.

4. **Odpojení**  
   - **disconnect** podle potřeby; při změně připojení se řiď instrukcemi nástroje
     connect (např. zeptat se uživatele, pokud už session běží).

## Praktické poznámky

- Ukázkové prostředí z docker-compose používá PDB **XEPDB1** a schéma **ESHOP**; čtenářský
  uživatel z dokumentace je **eshop_reader** s uloženým connection (název v systému
  uživatele může být např. `oracle_xe_eshop_reader` — vždy ověř přes `connections_list`).
- Pro diagramy (ERD) vezmi vztahy z výstupu `schema_information` (řádky s FK) a mapuj
  je do Mermaid `erDiagram` nebo ekvivalentu.
- Nezapisuj hesla ani connection stringy s credentials do skillu ani do kódu; pouze
  názvy connection z SQLcl profilu uživatele.
