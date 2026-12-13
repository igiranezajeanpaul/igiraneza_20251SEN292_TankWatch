-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Transaction tests: a failure part-way through must leave the data exactly as it was,
-- and a COMMIT made by the calling program must survive a later ROLLBACK.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI') AS run_at
FROM   dual;

-- T01: resolve_alert changes the status and writes history before it saves the note.
-- A note that is too long fails on the last step, so the procedure must undo the first two.
DECLARE
  l_alert_id alerts.alert_id%TYPE;
  l_message  VARCHAR2(200);
  l_before   VARCHAR2(100);
  l_after    VARCHAR2(100);

  -- Prints one test line so the expected and actual results sit side by side.
  PROCEDURE show (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 4) || ' | ' || RPAD(p_case, GREATEST(55, LENGTH(p_case))) || ' | expected: ' || RPAD(p_expected, GREATEST(14, LENGTH(p_expected)))
      || ' | actual: ' || RPAD(NVL(p_actual, '(null)'), GREATEST(14, LENGTH(NVL(p_actual, '(null)')))) || ' | '
      || CASE WHEN p_expected = p_actual THEN 'PASS' ELSE 'FAIL' END);
  END show;

  -- Prints the message the user would see.
  PROCEDURE note (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('     message: ' || p_text);
  END note;

  -- Status, open or closed, and number of history rows of one alert.
  FUNCTION state_of (p_alert_id IN alerts.alert_id%TYPE) RETURN VARCHAR2 IS
    l_text VARCHAR2(100);
  BEGIN
    SELECT a.status || ' / ' || CASE WHEN a.closed_at IS NULL THEN 'open' ELSE 'closed' END
           || ' / ' || (SELECT COUNT(*) FROM audit_log l WHERE l.alert_id = a.alert_id) || ' history rows'
    INTO   l_text
    FROM   alerts a
    WHERE  a.alert_id = p_alert_id;
    RETURN l_text;
  END state_of;
BEGIN
  SELECT alert_id INTO l_alert_id FROM alerts
  WHERE  trip_id = fn_get_trip_id(530, 719) AND alert_type = 'FUEL_DROP';

  l_before := state_of(l_alert_id);
  BEGIN
    tankwatch_pkg.resolve_alert(l_alert_id, 'CLEARED', RPAD('x', 401, 'x'), l_message);
  EXCEPTION WHEN tankwatch_pkg.e_note_too_long THEN
    note(SQLERRM);
  END;
  l_after := state_of(l_alert_id);
  show('T01', 'failed resolve_alert leaves the alert as it was', l_before, l_after);
END;
/

-- T02: the calling program saves a trip, a reading and a refuel as one unit with its own SAVEPOINT.
-- The refuel is invalid, so the trip and the reading must be undone too.
DECLARE
  l_trip_id   trips.trip_id%TYPE;
  l_refuel_id refuels.refuel_id%TYPE;
  l_claimed   refuels.claimed_litres%TYPE := 10;
  l_trips     PLS_INTEGER;
  l_readings  PLS_INTEGER;

  -- Prints one test line so the expected and actual results sit side by side.
  PROCEDURE show (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 4) || ' | ' || RPAD(p_case, GREATEST(55, LENGTH(p_case))) || ' | expected: ' || RPAD(p_expected, GREATEST(14, LENGTH(p_expected)))
      || ' | actual: ' || RPAD(NVL(p_actual, '(null)'), GREATEST(14, LENGTH(NVL(p_actual, '(null)')))) || ' | '
      || CASE WHEN p_expected = p_actual THEN 'PASS' ELSE 'FAIL' END);
  END show;

  -- Prints the message the user would see.
  PROCEDURE note (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('     message: ' || p_text);
  END note;
BEGIN
  SAVEPOINT sp_new_trip;
  BEGIN
    pr_register_trip(8, 99201, DATE '2018-03-10', l_trip_id);
    pr_record_tank_reading(l_trip_id, 'PARKED', 20);
    pr_record_refuel(l_trip_id, 30, 20, l_claimed, l_refuel_id);
  EXCEPTION WHEN OTHERS THEN
    note(SQLERRM);
    ROLLBACK TO sp_new_trip;
  END;

  SELECT COUNT(*) INTO l_trips FROM trips WHERE vehicle_id = 8 AND ved_trip_no = 99201;
  SELECT COUNT(*) INTO l_readings FROM tank_readings WHERE trip_id = l_trip_id;
  show('T02', 'unit of three steps fails on step 3, all undone', '0 trips / 0 readings',
       l_trips || ' trips / ' || l_readings || ' readings');
END;
/

-- T03: a manager closes alert 607/419. The calling program commits, so a later ROLLBACK cannot undo it.
-- This is the only test that changes the data for good. Run again, it finds the alert already closed.
DECLARE
  l_alert_id  alerts.alert_id%TYPE;
  l_closed_at alerts.closed_at%TYPE;
  l_message   VARCHAR2(200);

  -- Prints one test line so the expected and actual results sit side by side.
  PROCEDURE show (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 4) || ' | ' || RPAD(p_case, GREATEST(55, LENGTH(p_case))) || ' | expected: ' || RPAD(p_expected, GREATEST(14, LENGTH(p_expected)))
      || ' | actual: ' || RPAD(NVL(p_actual, '(null)'), GREATEST(14, LENGTH(NVL(p_actual, '(null)')))) || ' | '
      || CASE WHEN p_expected = p_actual THEN 'PASS' ELSE 'FAIL' END);
  END show;

  -- Prints the message the user would see.
  PROCEDURE note (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('     message: ' || p_text);
  END note;
BEGIN
  SELECT alert_id, closed_at INTO l_alert_id, l_closed_at FROM alerts
  WHERE  trip_id = fn_get_trip_id(607, 419) AND alert_type = 'FUEL_DROP';

  IF l_closed_at IS NULL THEN
    tankwatch_pkg.resolve_alert(l_alert_id, 'CONFIRMED', 'Reviewed by the fleet manager and confirmed.', l_message);
    COMMIT;
    note(l_message || ' Committed.');
  ELSE
    note('Alert ' || l_alert_id || ' was closed and committed in an earlier run.');
  END IF;
END;
/

ROLLBACK;

DECLARE
  l_result VARCHAR2(100);

  -- Prints one test line so the expected and actual results sit side by side.
  PROCEDURE show (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 4) || ' | ' || RPAD(p_case, GREATEST(55, LENGTH(p_case))) || ' | expected: ' || RPAD(p_expected, GREATEST(14, LENGTH(p_expected)))
      || ' | actual: ' || RPAD(NVL(p_actual, '(null)'), GREATEST(14, LENGTH(NVL(p_actual, '(null)')))) || ' | '
      || CASE WHEN p_expected = p_actual THEN 'PASS' ELSE 'FAIL' END);
  END show;

  -- Prints the message the user would see.
  PROCEDURE note (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('     message: ' || p_text);
  END note;
BEGIN
  SELECT status || ' / ' || CASE WHEN closed_at IS NULL THEN 'open' ELSE 'closed' END
  INTO   l_result
  FROM   alerts
  WHERE  trip_id = fn_get_trip_id(607, 419) AND alert_type = 'FUEL_DROP';
  show('T03', 'committed resolve_alert survives a ROLLBACK', 'CONFIRMED / closed', l_result);
END;
/
