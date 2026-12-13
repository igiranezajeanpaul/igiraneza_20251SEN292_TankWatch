-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET VERIFY OFF
ACCEPT admin_password CHAR PROMPT 'Password for igiraneza_admin: ' HIDE

-- Two ways of doing the same job, each traced into its own file.
-- Transaction A (TW_ROW):  scan the trips one at a time with tankwatch_pkg.scan_trip.
-- Transaction B (TW_BULK): scan them all at once with tankwatch_pkg.scan_all_trips (BULK COLLECT and FORALL).
-- Both first remove the Phase IV fuel-drop alerts so there is work to do, and both end with ROLLBACK.
-- Each transaction runs in a fresh session (CONNECT), so its trace file holds the parse of every statement it uses.
-- After this script, run run_tkprof.bat to format the two trace files.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250

COLUMN pdb_name FORMAT A32
COLUMN run_by FORMAT A18
COLUMN trace_file_a FORMAT A70
COLUMN trace_file_b FORMAT A70

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by FROM dual;

CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TW_ROW';
ALTER SESSION SET TIMED_STATISTICS = TRUE;
ALTER SESSION SET SQL_TRACE = TRUE;

DECLARE
  l_raised  PLS_INTEGER := 0;
  l_checked PLS_INTEGER := 0;
BEGIN
  DELETE FROM audit_log
  WHERE  alert_id IN (SELECT alert_id FROM alerts WHERE alert_type = 'FUEL_DROP');
  DELETE FROM alerts WHERE alert_type = 'FUEL_DROP';

  FOR r IN (SELECT t.trip_id
            FROM   trips t
            WHERE  EXISTS (SELECT 1 FROM tank_readings p WHERE p.trip_id = t.trip_id AND p.reading_point = 'PARKED')
            AND    EXISTS (SELECT 1 FROM tank_readings s WHERE s.trip_id = t.trip_id AND s.reading_point = 'SETTLED')
            ORDER  BY t.vehicle_id, t.start_time, t.ved_trip_no) LOOP
    tankwatch_pkg.scan_trip(r.trip_id, l_raised);
    l_checked := l_checked + 1;
  END LOOP;

  DBMS_OUTPUT.PUT_LINE('A (row by row): trips checked ' || l_checked || ', alerts raised ' || l_raised);
  ROLLBACK;
END;
/

ALTER SESSION SET SQL_TRACE = FALSE;

SELECT value AS trace_file_a FROM v$diag_info WHERE name = 'Default Trace File';

CONNECT igiraneza_admin/&&admin_password@//localhost:1521/mon_20251sen292_igiraneza_t_db
SET SERVEROUTPUT ON SIZE UNLIMITED

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TW_BULK';
ALTER SESSION SET TIMED_STATISTICS = TRUE;
ALTER SESSION SET SQL_TRACE = TRUE;

DECLARE
  l_checked PLS_INTEGER;
  l_raised  PLS_INTEGER;
BEGIN
  DELETE FROM audit_log
  WHERE  alert_id IN (SELECT alert_id FROM alerts WHERE alert_type = 'FUEL_DROP');
  DELETE FROM alerts WHERE alert_type = 'FUEL_DROP';

  tankwatch_pkg.scan_all_trips(l_checked, l_raised);

  DBMS_OUTPUT.PUT_LINE('B (bulk): trips checked ' || l_checked || ', alerts raised ' || l_raised);
  ROLLBACK;
END;
/

ALTER SESSION SET SQL_TRACE = FALSE;

SELECT value AS trace_file_b FROM v$diag_info WHERE name = 'Default Trace File';
