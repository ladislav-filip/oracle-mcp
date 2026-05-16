-- Grants for eshop_reader and eshop_admin (idempotent)
ALTER SESSION SET CONTAINER = XEPDB1;

DECLARE
  PROCEDURE grant_if_missing(p_grant VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_grant;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE NOT IN (-1775, -1917, -4042) THEN
        RAISE;
      END IF;
  END;
BEGIN
  FOR t IN (
    SELECT table_name
    FROM dba_tables
    WHERE owner = 'ESHOP'
  ) LOOP
    grant_if_missing('GRANT SELECT ON eshop.' || t.table_name || ' TO eshop_reader');
    grant_if_missing('GRANT ALL PRIVILEGES ON eshop.' || t.table_name || ' TO eshop_admin');
  END LOOP;

  FOR s IN (
    SELECT sequence_name
    FROM dba_sequences
    WHERE sequence_owner = 'ESHOP'
  ) LOOP
    grant_if_missing('GRANT SELECT ON eshop.' || s.sequence_name || ' TO eshop_reader');
    grant_if_missing('GRANT ALL PRIVILEGES ON eshop.' || s.sequence_name || ' TO eshop_admin');
  END LOOP;
END;
/

EXIT;
