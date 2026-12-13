-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET VERIFY OFF
ACCEPT admin_password CHAR PROMPT 'Password for igiraneza_admin: ' HIDE
ACCEPT clerk_password CHAR PROMPT 'Password for tankwatch_clerk: ' HIDE

-- Tests for the weekday and holiday rule. The admin moves the test clock, the clerk tries the changes.
-- Real date of the first test run: Sunday 13 December 2026.
-- Test dates: Monday 14 Dec 2026 (weekday), Saturday 2 Jan 2027 (New Year holiday), Sunday 3 Jan 2027.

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
SET SERVEROUTPUT ON SIZE UNLIMITED

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by,
       TO_CHAR(SYSDATE, 'Dy DD-MON-YYYY HH24:MI', 'NLS_DATE_LANGUAGE=ENGLISH') AS real_date
FROM   dual;

SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name IN ('FN_RULE_DATE', 'FN_RESTRICTED_DAY', 'TANKWATCH_RULES', 'FN_TABLE_ROWS', 'PR_AUDIT_SEARCH')
OR     object_type = 'TRIGGER'
ORDER  BY object_type, object_name;

EXEC tankwatch_rules.set_test_date(NULL)

-- Part 1: the function on its own.
DECLARE
  PROCEDURE check_day (p_id VARCHAR2, p_date DATE, p_expected VARCHAR2) IS
    l_actual VARCHAR2(100) := NVL(fn_restricted_day(p_date), 'allowed');
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(TO_CHAR(p_date, 'Dy DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH'), 17)
      || '| expected: ' || RPAD(p_expected, 30) || '| actual: ' || RPAD(l_actual, 30)
      || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
  END;
BEGIN
  check_day('H01', DATE '2026-12-13', 'allowed');
  check_day('H02', DATE '2026-12-14', 'a weekday');
  check_day('H03', DATE '2026-12-18', 'a weekday');
  check_day('H04', DATE '2026-12-25', 'public holiday: Christmas Day');
  check_day('H05', DATE '2026-12-26', 'public holiday: Boxing Day');
  check_day('H06', DATE '2027-01-02', 'public holiday: New Year holiday');
  check_day('H07', DATE '2027-01-03', 'allowed');
  check_day('H08', DATE '2027-01-09', 'allowed');
END;
/

-- The upcoming month, worked out from three different days, including the end of the year.
SELECT TO_CHAR(d.day, 'DD-MON-YYYY') AS checked_on,
       TO_CHAR(ADD_MONTHS(TRUNC(d.day, 'MM'), 1), 'DD-MON-YYYY') AS upcoming_from,
       TO_CHAR(LAST_DAY(ADD_MONTHS(d.day, 1)), 'DD-MON-YYYY') AS upcoming_to,
       (SELECT LISTAGG(TO_CHAR(h.holiday_date, 'DD-MON') || ' ' || h.holiday_name, ', ') WITHIN GROUP (ORDER BY h.holiday_date)
        FROM   holidays h
        WHERE  h.holiday_date BETWEEN ADD_MONTHS(TRUNC(d.day, 'MM'), 1) AND LAST_DAY(ADD_MONTHS(d.day, 1))) AS holidays_in_upcoming_month
FROM  (SELECT DATE '2026-12-13' AS day FROM dual
       UNION ALL SELECT DATE '2026-12-31' FROM dual
       UNION ALL SELECT DATE '2027-01-31' FROM dual) d;

-- Part 2: real clock. Today is a Sunday and not a holiday, so the clerk's insert goes through.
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
      l_actual := 'ALLOWED';
    EXCEPTION
      WHEN OTHERS THEN
        l_msg := SQLERRM;
        l_actual := CASE WHEN INSTR(l_msg, 'ORA-20020') > 0 THEN 'DENIED' ELSE 'ORA' || SQLCODE END;
    END;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 52) || '| expected: ' || RPAD(p_expected, 8)
      || '| actual: ' || RPAD(l_actual, 8) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('R01', 'INSERT trips on the real date (Sunday 13 Dec 2026)',
      'INSERT INTO igiraneza_admin.trips (vehicle_id, ved_trip_no, start_time) VALUES (8, 99501, DATE ''2018-02-21'')',
      'ALLOWED');
  ROLLBACK;
END;
/

-- Part 3: Monday 14 December 2026, a weekday.
CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
EXEC tankwatch_rules.set_test_date(DATE '2026-12-14')

CONNECT tankwatch_clerk/&&clerk_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
  l_trip_id NUMBER;
  PROCEDURE run (p_id VARCHAR2, p_case VARCHAR2, p_sql VARCHAR2, p_expected VARCHAR2) IS
    l_actual VARCHAR2(20);
    l_msg    VARCHAR2(600);
  BEGIN
    BEGIN
      EXECUTE IMMEDIATE p_sql;
      l_actual := 'ALLOWED';
    EXCEPTION
      WHEN OTHERS THEN
        l_msg := SQLERRM;
        l_actual := CASE WHEN INSTR(l_msg, 'ORA-20020') > 0 THEN 'DENIED' ELSE 'ORA' || SQLCODE END;
    END;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 52) || '| expected: ' || RPAD(p_expected, 8)
      || '| actual: ' || RPAD(l_actual, 8) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('D01', 'INSERT trips on Monday 14 Dec 2026',
      'INSERT INTO igiraneza_admin.trips (vehicle_id, ved_trip_no, start_time) VALUES (8, 99502, DATE ''2018-02-21'')',
      'DENIED');
  run('D02', 'UPDATE vehicles on Monday 14 Dec 2026',
      'UPDATE igiraneza_admin.vehicles SET tank_capacity_l = tank_capacity_l WHERE vehicle_id = 8',
      'DENIED');
  run('D03', 'DELETE tank_readings on Monday 14 Dec 2026',
      'DELETE FROM igiraneza_admin.tank_readings WHERE trip_id = 0',
      'DENIED');
  run('D04', 'INSERT drive_readings (compound trigger) on Monday',
      'INSERT INTO igiraneza_admin.drive_readings (trip_id, offset_ms, speed_kmh) VALUES (1, 999999, 30)',
      'DENIED');
  run('D05', 'INSERT through owner''s pr_register_trip on Monday',
      'DECLARE l_id NUMBER; BEGIN igiraneza_admin.pr_register_trip(8, 99503, DATE ''2018-02-21'', l_id); END;',
      'DENIED');
  ROLLBACK;
END;
/

-- Part 4: Saturday 2 January 2027, a weekend day that is a public holiday.
CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
EXEC tankwatch_rules.set_test_date(DATE '2027-01-02')

CONNECT tankwatch_clerk/&&clerk_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
  PROCEDURE run (p_id VARCHAR2, p_case VARCHAR2, p_sql VARCHAR2, p_expected VARCHAR2) IS
    l_actual VARCHAR2(20);
    l_msg    VARCHAR2(600);
  BEGIN
    BEGIN
      EXECUTE IMMEDIATE p_sql;
      l_actual := 'ALLOWED';
    EXCEPTION
      WHEN OTHERS THEN
        l_msg := SQLERRM;
        l_actual := CASE WHEN INSTR(l_msg, 'ORA-20020') > 0 THEN 'DENIED' ELSE 'ORA' || SQLCODE END;
    END;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 52) || '| expected: ' || RPAD(p_expected, 8)
      || '| actual: ' || RPAD(l_actual, 8) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('P01', 'INSERT trips on Saturday 2 Jan 2027 (holiday)',
      'INSERT INTO igiraneza_admin.trips (vehicle_id, ved_trip_no, start_time) VALUES (8, 99504, DATE ''2018-02-21'')',
      'DENIED');
  run('P02', 'UPDATE alerts on Saturday 2 Jan 2027 (holiday)',
      'UPDATE igiraneza_admin.alerts SET resolution_note = resolution_note WHERE alert_id = 0',
      'DENIED');
  ROLLBACK;
END;
/

-- Part 5: Sunday 3 January 2027, a weekend day with no holiday.
CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
EXEC tankwatch_rules.set_test_date(DATE '2027-01-03')

CONNECT tankwatch_clerk/&&clerk_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
  l_trip_id NUMBER;
  l_rows    PLS_INTEGER;
  l_actual  VARCHAR2(20);
BEGIN
  INSERT INTO igiraneza_admin.trips (vehicle_id, ved_trip_no, start_time)
  VALUES (8, 99505, DATE '2018-02-21')
  RETURNING trip_id INTO l_trip_id;
  DBMS_OUTPUT.PUT_LINE('S01  | INSERT trips on Sunday 3 Jan 2027                   | expected: ALLOWED | actual: ALLOWED | PASS');

  INSERT INTO igiraneza_admin.drive_readings (trip_id, offset_ms, speed_kmh)
  SELECT l_trip_id, LEVEL * 1000, 30 FROM dual CONNECT BY LEVEL <= 3;
  l_rows := SQL%ROWCOUNT;
  l_actual := CASE WHEN l_rows = 3 THEN 'ALLOWED' ELSE 'ALLOWED?' END;
  DBMS_OUTPUT.PUT_LINE('S02  | INSERT 3 drive_readings on Sunday (compound trigger) | expected: ALLOWED | actual: ' || l_actual
    || ' | ' || CASE WHEN l_actual = 'ALLOWED' THEN 'PASS' ELSE 'FAIL' END);
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('S0x  | weekend insert failed | ' || SQLERRM || ' | FAIL');
    ROLLBACK;
END;
/

-- Part 6: back to the real date, and read the log as the admin.
CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED
EXEC tankwatch_rules.set_test_date(NULL)

SELECT audit_id, db_user,
       TO_CHAR(action_time, 'DD-MON-YYYY HH24:MI:SS') AS action_time,
       TO_CHAR(rule_date, 'Dy DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date,
       table_name, operation, result, rows_affected, reason
FROM   dml_audit_log
WHERE  db_user = 'TANKWATCH_CLERK'
AND    action_time > SYSTIMESTAMP - INTERVAL '2' MINUTE
ORDER  BY audit_id;

DECLARE
  l_logged  PLS_INTEGER;
  l_denied  PLS_INTEGER;
  l_rows    dml_audit_log.rows_affected%TYPE;
BEGIN
  SELECT COUNT(*), COUNT(CASE WHEN result = 'DENIED' THEN 1 END)
  INTO   l_logged, l_denied
  FROM   dml_audit_log
  WHERE  db_user = 'TANKWATCH_CLERK'
  AND    action_time > SYSTIMESTAMP - INTERVAL '2' MINUTE;

  SELECT MAX(rows_affected)
  INTO   l_rows
  FROM   dml_audit_log
  WHERE  db_user = 'TANKWATCH_CLERK'
  AND    table_name = 'DRIVE_READINGS'
  AND    result = 'ALLOWED'
  AND    action_time > SYSTIMESTAMP - INTERVAL '2' MINUTE;

  DBMS_OUTPUT.PUT_LINE('A01  | every clerk attempt is in the log (10 attempts)      | expected: 10      | actual: '
    || RPAD(l_logged, 7) || ' | ' || CASE WHEN l_logged = 10 THEN 'PASS' ELSE 'FAIL' END);
  DBMS_OUTPUT.PUT_LINE('A02  | denied attempts kept after their rollback           | expected: 7       | actual: '
    || RPAD(l_denied, 7) || ' | ' || CASE WHEN l_denied = 7 THEN 'PASS' ELSE 'FAIL' END);
  DBMS_OUTPUT.PUT_LINE('A03  | compound trigger counted the rows of its statement  | expected: 3       | actual: '
    || RPAD(NVL(TO_CHAR(l_rows), 'null'), 7) || ' | ' || CASE WHEN l_rows = 3 THEN 'PASS' ELSE 'FAIL' END);
END;
/
