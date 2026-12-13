-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Tests for tankwatch_pkg: scan_trip, scan_all_trips and resolve_alert.
-- Each block is rolled back, so the loaded data is the same after the tests as before.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI') AS run_at
FROM   dual;

-- Part 1: scan_trip on a chain of test trips for vehicle 8 (tank 50 L, limit 3 L).
DECLARE
  TYPE t_ids IS TABLE OF trips.trip_id%TYPE INDEX BY PLS_INTEGER;
  l_trip    t_ids;
  l_raised  PLS_INTEGER := 0;
  l_claimed refuels.claimed_litres%TYPE := 50;
  l_refuel  refuels.refuel_id%TYPE;
  l_result  VARCHAR2(100);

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

  -- Status and litres of the newest alert of one type on a trip, or 'none'.
  FUNCTION last_alert (p_trip_id IN trips.trip_id%TYPE, p_type IN alerts.alert_type%TYPE) RETURN VARCHAR2 IS
    l_text VARCHAR2(100);
  BEGIN
    SELECT status || ' ' || TO_CHAR(missing_litres)
    INTO   l_text
    FROM   alerts
    WHERE  trip_id = p_trip_id AND alert_type = p_type
    ORDER  BY alert_id DESC
    FETCH  FIRST 1 ROW ONLY;
    RETURN l_text;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN 'none';
  END last_alert;

  -- Registers one test trip with its three readings.
  PROCEDURE add_trip (p_no IN PLS_INTEGER, p_day IN DATE, p_parked IN NUMBER, p_settled IN NUMBER, p_end IN NUMBER) IS
  BEGIN
    pr_register_trip(8, 99100 + p_no, p_day, l_trip(p_no));
    IF p_parked IS NOT NULL THEN
      pr_record_tank_reading(l_trip(p_no), 'PARKED', p_parked);
      pr_record_tank_reading(l_trip(p_no), 'SETTLED', p_settled);
      pr_record_tank_reading(l_trip(p_no), 'END', p_end);
    END IF;
  END add_trip;
BEGIN
  add_trip(1, DATE '2018-03-01', 30, 30, 28);
  add_trip(2, DATE '2018-03-02', 20, 20, 18);
  add_trip(3, DATE '2018-03-03', 13, 18, 16);
  add_trip(4, DATE '2018-03-04', 13, 13, 12);
  add_trip(5, DATE '2018-03-05', 8.99, 8.99, 8);
  add_trip(6, DATE '2018-03-06', 50, 50, 48);
  pr_record_refuel(l_trip(6), 8, 50, l_claimed, l_refuel);
  add_trip(7, DATE '2018-03-07', NULL, NULL, NULL);

  tankwatch_pkg.scan_trip(l_trip(1), l_raised);
  show('K01', 'scan_trip edge: first trip, nothing to compare with', 'none / 0', last_alert(l_trip(1), 'FUEL_DROP') || ' / ' || l_raised);

  tankwatch_pkg.scan_trip(l_trip(2), l_raised);
  show('K02', 'scan_trip normal: 28 L at end, 20 L next morning', 'CONFIRMED 8', last_alert(l_trip(2), 'FUEL_DROP'));

  tankwatch_pkg.scan_trip(l_trip(3), l_raised);
  show('K03', 'scan_trip normal: parked on a slope, back after moving', 'CLEARED 5', last_alert(l_trip(3), 'FUEL_DROP'));

  tankwatch_pkg.scan_trip(l_trip(4), l_raised);
  show('K04', 'scan_trip edge: drop of exactly 3.00 L (the limit)', 'none', last_alert(l_trip(4), 'FUEL_DROP'));

  tankwatch_pkg.scan_trip(l_trip(5), l_raised);
  show('K05', 'scan_trip edge: drop of 3.01 L, just over the limit', 'CONFIRMED 3.01', last_alert(l_trip(5), 'FUEL_DROP'));

  tankwatch_pkg.scan_trip(l_trip(6), l_raised);
  show('K06', 'scan_trip normal: 42 L pumped, 50 L claimed', 'CONFIRMED 8', last_alert(l_trip(6), 'OVERSTATED_REFUEL'));
  show('K07', 'scan_trip IN OUT: alerts counted across calls', '4', TO_CHAR(l_raised));

  tankwatch_pkg.scan_trip(l_trip(2), l_raised);
  SELECT TO_CHAR(COUNT(*)) INTO l_result FROM alerts WHERE trip_id = l_trip(2);
  show('K08', 'scan_trip edge: trip checked twice, no duplicate alert', '1 / 4', l_result || ' / ' || l_raised);

  SELECT LISTAGG(NVL(old_status, '-') || '>' || new_status, ', ') WITHIN GROUP (ORDER BY audit_id)
  INTO   l_result
  FROM   audit_log
  WHERE  alert_id = (SELECT alert_id FROM alerts WHERE trip_id = l_trip(2));
  show('K09', 'scan_trip history: two audit rows for the new alert', '->SUSPECTED, SUSPECTED>CONFIRMED', l_result);

  BEGIN
    tankwatch_pkg.scan_trip(999999, l_raised);
    show('K10', 'scan_trip invalid: trip does not exist', 'ORA-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN
    show('K10', 'scan_trip invalid: trip does not exist', 'ORA-20001', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
  BEGIN
    tankwatch_pkg.scan_trip(l_trip(7), l_raised);
    show('K11', 'scan_trip invalid: trip has no tank readings yet', 'ORA-20002', 'no error');
  EXCEPTION WHEN tankwatch_pkg.e_invalid_reading THEN
    show('K11', 'scan_trip invalid: trip has no tank readings yet', 'ORA-20002', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
END;
/

ROLLBACK;

-- Part 2: scan_all_trips. The FUEL_DROP alerts loaded in Phase IV are removed inside this
-- transaction, the batch rebuilds them, and the result is compared with what was there before.
DECLARE
  TYPE t_ids IS TABLE OF alerts.trip_id%TYPE;
  l_old_trips t_ids;
  l_checked   PLS_INTEGER;
  l_raised    PLS_INTEGER;
  l_result    VARCHAR2(100);
  l_count     PLS_INTEGER;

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
  SELECT trip_id BULK COLLECT INTO l_old_trips FROM alerts WHERE alert_type = 'FUEL_DROP';

  DELETE FROM audit_log WHERE alert_id IN (SELECT alert_id FROM alerts WHERE alert_type = 'FUEL_DROP');
  DELETE FROM alerts WHERE alert_type = 'FUEL_DROP';

  tankwatch_pkg.scan_all_trips(l_checked, l_raised);
  show('K12', 'scan_all_trips normal: trips checked / alerts raised', '124 / 26', l_checked || ' / ' || l_raised);

  SELECT SUM(CASE WHEN status = 'CONFIRMED' THEN 1 ELSE 0 END) || ' / ' || SUM(CASE WHEN status = 'CLEARED' THEN 1 ELSE 0 END)
  INTO   l_result
  FROM   alerts WHERE alert_type = 'FUEL_DROP';
  show('K13', 'scan_all_trips: confirmed / cleared, same as Phase IV', '14 / 12', l_result);

  l_count := 0;
  FOR i IN 1 .. l_old_trips.COUNT LOOP
    SELECT l_count + COUNT(*) INTO l_count
    FROM   alerts
    WHERE  trip_id = l_old_trips(i) AND alert_type = 'FUEL_DROP';
  END LOOP;
  show('K14', 'scan_all_trips: alerts on the same 26 trips as before', '26', TO_CHAR(l_count));

  SELECT COUNT(*) INTO l_count
  FROM   audit_log WHERE alert_id IN (SELECT alert_id FROM alerts WHERE alert_type = 'FUEL_DROP');
  show('K15', 'scan_all_trips: history rows written with FORALL', '52', TO_CHAR(l_count));

  tankwatch_pkg.scan_all_trips(l_checked, l_raised);
  show('K16', 'scan_all_trips edge: run again straight away', '98 / 0', l_checked || ' / ' || l_raised);
END;
/

ROLLBACK;

-- Part 3: resolve_alert on loaded alerts.
DECLARE
  l_confirmed_1 alerts.alert_id%TYPE;
  l_confirmed_2 alerts.alert_id%TYPE;
  l_cleared     alerts.alert_id%TYPE;
  l_message     VARCHAR2(200);
  l_before      PLS_INTEGER;
  l_after       PLS_INTEGER;
  l_result      VARCHAR2(100);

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

  -- The FUEL_DROP alert of one loaded trip.
  FUNCTION alert_of (p_vehicle IN NUMBER, p_trip_no IN NUMBER) RETURN alerts.alert_id%TYPE IS
    l_id alerts.alert_id%TYPE;
  BEGIN
    SELECT alert_id INTO l_id FROM alerts
    WHERE  trip_id = fn_get_trip_id(p_vehicle, p_trip_no) AND alert_type = 'FUEL_DROP';
    RETURN l_id;
  END alert_of;

  FUNCTION audit_rows (p_alert_id IN alerts.alert_id%TYPE) RETURN PLS_INTEGER IS
    l_n PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO l_n FROM audit_log WHERE alert_id = p_alert_id;
    RETURN l_n;
  END audit_rows;
BEGIN
  l_confirmed_1 := alert_of(132, 1702);
  l_confirmed_2 := alert_of(484, 1246);
  l_cleared     := alert_of(149, 825);

  l_before := audit_rows(l_confirmed_1);
  tankwatch_pkg.resolve_alert(l_confirmed_1, 'CONFIRMED', 'Checked by the fleet manager.', l_message);
  show('R01', 'resolve_alert normal: keep CONFIRMED and close', 'Alert ' || l_confirmed_1 || ' closed as CONFIRMED.', l_message);
  SELECT CASE WHEN closed_at IS NOT NULL AND resolution_note IS NOT NULL THEN 'closed' ELSE 'open' END
  INTO   l_result FROM alerts WHERE alert_id = l_confirmed_1;
  l_after := audit_rows(l_confirmed_1);
  show('R02', 'resolve_alert edge: status unchanged, no history row', 'closed / 0', l_result || ' / ' || (l_after - l_before));

  l_before := audit_rows(l_confirmed_2);
  tankwatch_pkg.resolve_alert(l_confirmed_2, 'CLEARED', 'Sensor fault found at the garage.', l_message);
  l_after := audit_rows(l_confirmed_2);
  SELECT status INTO l_result FROM alerts WHERE alert_id = l_confirmed_2;
  show('R03', 'resolve_alert normal: CONFIRMED changed to CLEARED', 'CLEARED / 1', l_result || ' / ' || (l_after - l_before));

  tankwatch_pkg.resolve_alert(l_cleared, ' cleared ', 'Parked on a hill, as the system said.', l_message);
  show('R04', 'resolve_alert edge: status typed as '' cleared ''', 'Alert ' || l_cleared || ' closed as CLEARED.', l_message);

  BEGIN
    tankwatch_pkg.resolve_alert(l_confirmed_2, 'CLOSED', NULL, l_message);
    show('R05', 'resolve_alert invalid: status CLOSED', 'ORA-20006', 'no error');
  EXCEPTION WHEN tankwatch_pkg.e_invalid_status THEN
    show('R05', 'resolve_alert invalid: status CLOSED', 'ORA-20006', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
  BEGIN
    tankwatch_pkg.resolve_alert(999999, 'CLEARED', NULL, l_message);
    show('R06', 'resolve_alert invalid: alert does not exist', 'ORA-20004', 'no error');
  EXCEPTION WHEN tankwatch_pkg.e_alert_not_found THEN
    show('R06', 'resolve_alert invalid: alert does not exist', 'ORA-20004', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
  BEGIN
    tankwatch_pkg.resolve_alert(l_confirmed_1, 'CLEARED', NULL, l_message);
    show('R07', 'resolve_alert invalid: alert already closed', 'ORA-20005', 'no error');
  EXCEPTION WHEN tankwatch_pkg.e_alert_closed THEN
    show('R07', 'resolve_alert invalid: alert already closed', 'ORA-20005', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
  BEGIN
    tankwatch_pkg.resolve_alert(alert_of(530, 719), 'CLEARED', RPAD('x', 401, 'x'), l_message);
    show('R08', 'resolve_alert invalid: note of 401 characters', 'ORA-20009', 'no error');
  EXCEPTION WHEN tankwatch_pkg.e_note_too_long THEN
    show('R08', 'resolve_alert invalid: note of 401 characters', 'ORA-20009', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
END;
/

ROLLBACK;
