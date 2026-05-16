#!/bin/bash
set -eu

: "${ESHOP_SCHEMA_PWD:?ESHOP_SCHEMA_PWD is required}"
: "${ESHOP_READER_PWD:?ESHOP_READER_PWD is required}"
: "${ESHOP_ADMIN_PWD:?ESHOP_ADMIN_PWD is required}"

SCHEMA_PWD=$(printf '%s' "${ESHOP_SCHEMA_PWD}" | sed 's/"/""/g')
READER_PWD=$(printf '%s' "${ESHOP_READER_PWD}" | sed 's/"/""/g')
ADMIN_PWD=$(printf '%s' "${ESHOP_ADMIN_PWD}" | sed 's/"/""/g')

sqlplus -s / as sysdba <<EOSQL
WHENEVER SQLERROR EXIT SQL.SQLCODE
ALTER SESSION SET CONTAINER = XEPDB1;

DECLARE
  PROCEDURE ensure_user(p_user VARCHAR2, p_pwd VARCHAR2, p_grants VARCHAR2 DEFAULT NULL) IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM dba_users WHERE username = UPPER(p_user);
    IF v_count = 0 THEN
      EXECUTE IMMEDIATE 'CREATE USER ' || p_user || ' IDENTIFIED BY "' || p_pwd || '"';
    ELSE
      EXECUTE IMMEDIATE 'ALTER USER ' || p_user || ' IDENTIFIED BY "' || p_pwd || '"';
    END IF;
    IF p_grants IS NOT NULL THEN
      EXECUTE IMMEDIATE p_grants;
    END IF;
  END;
BEGIN
  ensure_user('eshop', '${SCHEMA_PWD}', 'GRANT CONNECT, RESOURCE TO eshop');
  EXECUTE IMMEDIATE 'ALTER USER eshop QUOTA UNLIMITED ON USERS';
  ensure_user('eshop_reader', '${READER_PWD}', 'GRANT CONNECT TO eshop_reader');
  ensure_user('eshop_admin', '${ADMIN_PWD}', 'GRANT CONNECT, RESOURCE TO eshop_admin');
  EXECUTE IMMEDIATE 'ALTER USER eshop_admin QUOTA UNLIMITED ON USERS';
END;
/
EXIT;
EOSQL
