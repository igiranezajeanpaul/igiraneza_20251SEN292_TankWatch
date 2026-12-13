-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- The two places where user text reaches dynamic SQL, written so it cannot change the statement.
-- Values go in as bind variables. Names that cannot be bound (a table, a sort column)
-- are checked against a fixed list before they get near the SQL text.

-- Row count of one TankWatch table, for the reports screen.
CREATE OR REPLACE FUNCTION fn_table_rows (
  p_table_name IN VARCHAR2
) RETURN NUMBER
IS
  e_bad_name EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_bad_name, -44003);
  l_name  user_tables.table_name%TYPE;
  l_found PLS_INTEGER;
  l_rows  NUMBER;
BEGIN
  l_name := UPPER(TRIM(p_table_name));

  SELECT COUNT(*)
  INTO   l_found
  FROM   user_tables
  WHERE  table_name = l_name
  AND    table_name IN ('ENGINES', 'VEHICLES', 'TRIPS', 'DRIVE_READINGS', 'TANK_READINGS',
                        'REFUELS', 'ALERTS', 'AUDIT_LOG', 'SIMULATED_EVENTS', 'HOLIDAYS');

  IF l_found = 0 THEN
    RAISE_APPLICATION_ERROR(-20030, 'Unknown table name. Choose one of the TankWatch tables.');
  END IF;

  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || DBMS_ASSERT.ENQUOTE_NAME(DBMS_ASSERT.SIMPLE_SQL_NAME(l_name))
  INTO l_rows;
  RETURN l_rows;
EXCEPTION
  WHEN e_bad_name THEN
    RAISE_APPLICATION_ERROR(-20030, 'Unknown table name. Choose one of the TankWatch tables.');
END fn_table_rows;
/

SHOW ERRORS FUNCTION fn_table_rows

-- Search screen over the audit log. Every filter is optional.
CREATE OR REPLACE PROCEDURE pr_audit_search (
  p_db_user IN  VARCHAR2 DEFAULT NULL,
  p_result  IN  VARCHAR2 DEFAULT NULL,
  p_sort    IN  VARCHAR2 DEFAULT 'TIME',
  p_rows    OUT SYS_REFCURSOR
)
IS
  l_order VARCHAR2(30);
BEGIN
  l_order := CASE UPPER(TRIM(p_sort))
               WHEN 'TIME'  THEN 'audit_id'
               WHEN 'USER'  THEN 'db_user, audit_id'
               WHEN 'TABLE' THEN 'table_name, audit_id'
             END;

  IF l_order IS NULL THEN
    RAISE_APPLICATION_ERROR(-20031, 'Sort must be TIME, USER or TABLE.');
  END IF;

  OPEN p_rows FOR
    'SELECT audit_id, db_user, TO_CHAR(action_time, ''DD-MON-YYYY HH24:MI:SS'') AS action_time,
            table_name, operation, result
     FROM   dml_audit_log
     WHERE  (:u IS NULL OR db_user = UPPER(:u))
     AND    (:r IS NULL OR result = UPPER(:r))
     ORDER  BY ' || l_order
    USING p_db_user, p_db_user, p_result, p_result;
END pr_audit_search;
/

SHOW ERRORS PROCEDURE pr_audit_search
