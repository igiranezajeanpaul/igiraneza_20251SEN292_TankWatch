-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET VERIFY OFF
ACCEPT admin_password CHAR PROMPT 'Password for igiraneza_admin: ' HIDE
ACCEPT clerk_password CHAR PROMPT 'Password for tankwatch_clerk: ' HIDE
ACCEPT viewer_password CHAR PROMPT 'Password for tankwatch_viewer: ' HIDE

-- Access control, the append-only log and SQL injection.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 100
COLUMN pdb_name FORMAT A32
COLUMN run_by FORMAT A18
COLUMN real_date FORMAT A22
COLUMN object_name FORMAT A26
COLUMN object_type FORMAT A13
COLUMN status FORMAT A8
COLUMN db_user FORMAT A16
COLUMN os_user FORMAT A16
COLUMN client_host FORMAT A16
COLUMN action_time FORMAT A20
COLUMN rule_date FORMAT A16
COLUMN table_name FORMAT A16
COLUMN operation FORMAT A9
COLUMN result FORMAT A7
COLUMN rows_affected FORMAT 9999 HEADING ROWS
COLUMN reason FORMAT A56
COLUMN username FORMAT A18
COLUMN account_status FORMAT A14
COLUMN profile FORMAT A16
COLUMN grantee FORMAT A24
COLUMN privileges FORMAT A30
COLUMN checked_on FORMAT A12
COLUMN upcoming_from FORMAT A13
COLUMN upcoming_to FORMAT A12
COLUMN holidays_in_upcoming_month FORMAT A60
COLUMN holiday_name FORMAT A22
COLUMN day_name FORMAT A8

CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by FROM dual;

SELECT username, account_status, profile FROM dba_users
WHERE  username IN ('IGIRANEZA_ADMIN', 'TANKWATCH_CLERK', 'TANKWATCH_VIEWER') ORDER BY username;

SELECT grantee, table_name, LISTAGG(privilege, ', ') WITHIN GROUP (ORDER BY privilege) AS privileges
FROM   user_tab_privs_made
WHERE  grantee IN ('TANKWATCH_EMPLOYEE_ROLE', 'TANKWATCH_VIEWER_ROLE')
AND    table_name NOT LIKE '%SEQ'
GROUP  BY grantee, table_name
ORDER  BY grantee, table_name;

-- Part 1: the viewer can read but not change anything.
CONNECT tankwatch_viewer/&&viewer_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by FROM dual;

DECLARE
  PROCEDURE run (p_id VARCHAR2, p_case VARCHAR2, p_sql VARCHAR2, p_expected VARCHAR2) IS
    l_actual VARCHAR2(20);
    l_msg    VARCHAR2(600);
  BEGIN
    BEGIN
      EXECUTE IMMEDIATE p_sql;
      l_actual := 'OK';
    EXCEPTION
      WHEN OTHERS THEN
        l_msg := SQLERRM;
        l_actual := 'ORA' || SQLCODE;
    END;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 55) || '| expected: ' || RPAD(p_expected, 10)
      || '| actual: ' || RPAD(l_actual, 10) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('V01', 'viewer reads trips', 'SELECT COUNT(*) FROM igiraneza_admin.trips', 'OK');
  run('V02', 'viewer inserts a trip',
      'INSERT INTO igiraneza_admin.trips (vehicle_id, ved_trip_no, start_time) VALUES (8, 99601, DATE ''2018-02-21'')',
      'ORA-1031');
  run('V03', 'viewer deletes alerts', 'DELETE FROM igiraneza_admin.alerts WHERE alert_id = 0', 'ORA-1031');
  run('V04', 'viewer reads the change log', 'SELECT COUNT(*) FROM igiraneza_admin.dml_audit_log', 'ORA-942');
  ROLLBACK;
END;
/

-- Part 2: the clerk cannot touch the holiday list, the alert history, the log or the test clock.
CONNECT tankwatch_clerk/&&clerk_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by FROM dual;

DECLARE
  PROCEDURE run (p_id VARCHAR2, p_case VARCHAR2, p_sql VARCHAR2, p_expected VARCHAR2) IS
    l_actual VARCHAR2(20);
    l_msg    VARCHAR2(600);
  BEGIN
    BEGIN
      EXECUTE IMMEDIATE p_sql;
      l_actual := 'OK';
    EXCEPTION
      WHEN OTHERS THEN
        l_msg := SQLERRM;
        l_actual := 'ORA' || SQLCODE;
    END;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 55) || '| expected: ' || RPAD(p_expected, 10)
      || '| actual: ' || RPAD(l_actual, 10) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('C01', 'clerk adds a holiday to unlock a day',
      'INSERT INTO igiraneza_admin.holidays VALUES (DATE ''2026-12-14'', ''Fake day'')', 'ORA-1031');
  run('C02', 'clerk deletes alert history', 'DELETE FROM igiraneza_admin.audit_log WHERE audit_id = 0', 'ORA-1031');
  run('C03', 'clerk reads the change log', 'SELECT COUNT(*) FROM igiraneza_admin.dml_audit_log', 'ORA-942');
  run('C04', 'clerk moves the test clock to a Sunday',
      'BEGIN igiraneza_admin.tankwatch_rules.set_test_date(DATE ''2026-12-13''); END;', 'ORA-6550');
  ROLLBACK;
END;
/

-- Part 3: the log is append-only, even for the owner.
CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
  PROCEDURE run (p_id VARCHAR2, p_case VARCHAR2, p_sql VARCHAR2, p_expected VARCHAR2) IS
    l_actual VARCHAR2(20);
    l_msg    VARCHAR2(600);
  BEGIN
    BEGIN
      EXECUTE IMMEDIATE p_sql;
      l_actual := 'OK';
    EXCEPTION
      WHEN OTHERS THEN
        l_msg := SQLERRM;
        l_actual := 'ORA' || SQLCODE;
    END;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 55) || '| expected: ' || RPAD(p_expected, 10)
      || '| actual: ' || RPAD(l_actual, 10) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('L01', 'owner deletes a denied attempt from the log',
      'DELETE FROM dml_audit_log WHERE result = ''DENIED''', 'ORA-20021');
  run('L02', 'owner rewrites DENIED as ALLOWED',
      'UPDATE dml_audit_log SET result = ''ALLOWED'' WHERE result = ''DENIED''', 'ORA-20021');
  ROLLBACK;
END;
/

-- Part 4: SQL injection.
DECLARE
  l_attack  VARCHAR2(100) := 'NOBODY'' OR ''1''=''1';
  l_count   NUMBER;
  l_total   NUMBER;
  l_rows    SYS_REFCURSOR;
  l_id      NUMBER;
  l_user    VARCHAR2(128);
  l_time    VARCHAR2(30);
  l_table   VARCHAR2(30);
  l_op      VARCHAR2(6);
  l_result  VARCHAR2(7);
  l_actual  VARCHAR2(40);

  PROCEDURE line (p_id VARCHAR2, p_case VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 55) || '| expected: ' || RPAD(p_expected, 18)
      || '| actual: ' || RPAD(p_actual, 18) || '| ' || CASE WHEN p_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
  END;

  FUNCTION fetch_count (p_cur IN OUT SYS_REFCURSOR) RETURN NUMBER IS
    n NUMBER := 0;
  BEGIN
    LOOP
      FETCH p_cur INTO l_id, l_user, l_time, l_table, l_op, l_result;
      EXIT WHEN p_cur%NOTFOUND;
      n := n + 1;
    END LOOP;
    CLOSE p_cur;
    RETURN n;
  END;
BEGIN
  SELECT COUNT(*) INTO l_total FROM dml_audit_log;
  DBMS_OUTPUT.PUT_LINE('     attack text: ' || l_attack || '   (rows in the log: ' || l_total || ')');

  -- How the attack works on code that glues user text into the SQL. Shown here only, never installed.
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM dml_audit_log WHERE db_user = ''' || l_attack || '''' INTO l_count;
  line('I01', 'unsafe concatenated query, attack text', 'all rows (bad)', CASE WHEN l_count = l_total THEN 'all rows (bad)' ELSE TO_CHAR(l_count) END);

  pr_audit_search(p_db_user => l_attack, p_rows => l_rows);
  line('I02', 'pr_audit_search, same attack text (bind variable)', '0 rows', fetch_count(l_rows) || ' rows');

  pr_audit_search(p_db_user => 'tankwatch_clerk', p_result => 'denied', p_rows => l_rows);
  l_count := fetch_count(l_rows);
  line('I03', 'pr_audit_search, normal use: clerk, denied', 'some rows', CASE WHEN l_count > 0 THEN 'some rows' ELSE '0 rows' END);

  line('I04', 'fn_table_rows, normal use: trips', '443', TO_CHAR(fn_table_rows('trips')));

  BEGIN
    l_actual := TO_CHAR(fn_table_rows('trips WHERE 1=0 UNION ALL SELECT COUNT(*) FROM dml_audit_log'));
  EXCEPTION WHEN OTHERS THEN l_actual := 'ORA' || SQLCODE;
  END;
  line('I05', 'fn_table_rows, UNION attack on the table name', 'ORA-20030', l_actual);

  BEGIN
    l_actual := TO_CHAR(fn_table_rows('trips; DROP TABLE holidays'));
  EXCEPTION WHEN OTHERS THEN l_actual := 'ORA' || SQLCODE;
  END;
  line('I06', 'fn_table_rows, second statement in the table name', 'ORA-20030', l_actual);

  BEGIN
    pr_audit_search(p_sort => 'audit_id; DELETE FROM dml_audit_log', p_rows => l_rows);
    l_actual := 'ran';
  EXCEPTION WHEN OTHERS THEN l_actual := 'ORA' || SQLCODE;
  END;
  line('I07', 'pr_audit_search, attack in the sort column', 'ORA-20031', l_actual);

  SELECT COUNT(*) INTO l_count FROM holidays;
  line('I08', 'holidays table still there after the attacks', '6', TO_CHAR(l_count));
END;
/
