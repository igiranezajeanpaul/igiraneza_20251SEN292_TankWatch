-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Proves the Power BI account can read the dashboard views but cannot change or reach anything else.

SET VERIFY OFF
ACCEPT bi_password CHAR PROMPT 'Password for tankwatch_bi: ' HIDE
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 100
COLUMN pdb_name FORMAT A32
COLUMN run_by FORMAT A18

CONNECT tankwatch_bi/&&bi_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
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
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 5) || '| ' || RPAD(p_case, 50) || '| expected: ' || RPAD(p_expected, 10)
      || '| actual: ' || RPAD(l_actual, 10) || '| ' || CASE WHEN l_actual = p_expected THEN 'PASS' ELSE 'FAIL' END);
    IF l_msg IS NOT NULL THEN
      DBMS_OUTPUT.PUT_LINE('     message: ' || l_msg);
    END IF;
  END;
BEGIN
  run('B01', 'read the alerts view', 'SELECT COUNT(*) FROM igiraneza_admin.vw_bi_alerts', 'OK');
  run('B02', 'read the change-attempts view', 'SELECT COUNT(*) FROM igiraneza_admin.vw_bi_change_attempts', 'OK');
  run('B03', 'read the trips table directly', 'SELECT COUNT(*) FROM igiraneza_admin.trips', 'ORA-942');
  run('B04', 'insert a trip', 'INSERT INTO igiraneza_admin.trips (vehicle_id, ved_trip_no, start_time) VALUES (8, 99701, SYSDATE)', 'ORA-942');
  run('B05', 'close alerts through the view', 'UPDATE igiraneza_admin.vw_bi_alerts SET status = ''CLEARED''', 'ORA-1031');
  run('B06', 'call the alert procedure', 'DECLARE a PLS_INTEGER; b PLS_INTEGER; BEGIN igiraneza_admin.tankwatch_pkg.scan_all_trips(a, b); END;', 'ORA-6550');
  ROLLBACK;
END;
/
