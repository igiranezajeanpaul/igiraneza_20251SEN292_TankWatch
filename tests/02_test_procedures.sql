-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Normal, edge and invalid tests for the three standalone procedures.
-- Test trips use vehicle 8, which has no tank data of its own. Everything is rolled back at the end.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI') AS run_at
FROM   dual;

DECLARE
  l_trip_id   trips.trip_id%TYPE;
  l_trip2_id  trips.trip_id%TYPE;
  l_new_id    trips.trip_id%TYPE;
  l_refuel_id refuels.refuel_id%TYPE;
  l_claimed   refuels.claimed_litres%TYPE;
  l_count     PLS_INTEGER;
  l_point     tank_readings.reading_point%TYPE;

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

  -- Runs a call that should fail and prints the Oracle error it raised.
  PROCEDURE expect_error (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_code IN NUMBER, p_message IN VARCHAR2) IS
  BEGIN
    show(p_id, p_case, p_expected, 'ORA' || p_code);
    note(p_message);
  END expect_error;
BEGIN
  pr_register_trip(8, 99001, DATE '2018-03-01', l_trip_id);
  SELECT COUNT(*) INTO l_count FROM trips WHERE trip_id = l_trip_id AND vehicle_id = 8;
  show('P01', 'pr_register_trip normal: vehicle 8, trip 99001', 'saved', CASE l_count WHEN 1 THEN 'saved' ELSE 'missing' END);

  pr_register_trip(8, 99002, DATE '2017-11-01', l_trip2_id);
  SELECT COUNT(*) INTO l_count FROM trips WHERE trip_id = l_trip2_id;
  show('P02', 'pr_register_trip edge: first allowed day 01-NOV-2017', 'saved', CASE l_count WHEN 1 THEN 'saved' ELSE 'missing' END);

  BEGIN
    pr_register_trip(132, 1702, DATE '2018-02-21', l_new_id);
    show('P03', 'pr_register_trip invalid: trip already exists', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P03', 'pr_register_trip invalid: trip already exists', 'ORA-20007', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_register_trip(999999, 1, DATE '2018-03-01', l_new_id);
    show('P04', 'pr_register_trip invalid: vehicle does not exist', 'ORA-20008', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P04', 'pr_register_trip invalid: vehicle does not exist', 'ORA-20008', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_register_trip(8, 99003, DATE '2017-10-31', l_new_id);
    show('P05', 'pr_register_trip invalid: day before the data starts', 'ORA-20010', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P05', 'pr_register_trip invalid: day before the data starts', 'ORA-20010', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_register_trip(8, 0, DATE '2018-03-01', l_new_id);
    show('P06', 'pr_register_trip invalid: trip number 0', 'ORA-20010', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P06', 'pr_register_trip invalid: trip number 0', 'ORA-20010', SQLCODE, SQLERRM);
  END;

  pr_record_tank_reading(l_trip_id, 'PARKED', 30.5);
  SELECT COUNT(*) INTO l_count FROM tank_readings WHERE trip_id = l_trip_id AND reading_point = 'PARKED' AND level_l = 30.5;
  show('P07', 'pr_record_tank_reading normal: PARKED 30.5 L', 'saved', CASE l_count WHEN 1 THEN 'saved' ELSE 'missing' END);

  pr_record_tank_reading(l_trip_id, 'SETTLED', 50);
  SELECT COUNT(*) INTO l_count FROM tank_readings WHERE trip_id = l_trip_id AND reading_point = 'SETTLED';
  show('P08', 'pr_record_tank_reading edge: full tank, 50 L', 'saved', CASE l_count WHEN 1 THEN 'saved' ELSE 'missing' END);

  pr_record_tank_reading(l_trip_id, 'END', 0);
  SELECT COUNT(*) INTO l_count FROM tank_readings WHERE trip_id = l_trip_id AND reading_point = 'END';
  show('P09', 'pr_record_tank_reading edge: empty tank, 0 L', 'saved', CASE l_count WHEN 1 THEN 'saved' ELSE 'missing' END);

  pr_record_tank_reading(l_trip2_id, ' parked ', 25);
  SELECT MAX(reading_point) INTO l_point FROM tank_readings WHERE trip_id = l_trip2_id;
  show('P10', 'pr_record_tank_reading edge: point typed as '' parked ''', 'PARKED', l_point);

  BEGIN
    pr_record_tank_reading(l_trip2_id, 'HALFWAY', 20);
    show('P11', 'pr_record_tank_reading invalid: point HALFWAY', 'ORA-20002', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P11', 'pr_record_tank_reading invalid: point HALFWAY', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_record_tank_reading(l_trip2_id, 'SETTLED', 50.01);
    show('P12', 'pr_record_tank_reading invalid: 50.01 L, over the tank', 'ORA-20002', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P12', 'pr_record_tank_reading invalid: 50.01 L, over the tank', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_record_tank_reading(l_trip2_id, 'SETTLED', -1);
    show('P13', 'pr_record_tank_reading invalid: level below zero', 'ORA-20002', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P13', 'pr_record_tank_reading invalid: level below zero', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_record_tank_reading(l_trip_id, 'PARKED', 29);
    show('P14', 'pr_record_tank_reading invalid: PARKED saved twice', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P14', 'pr_record_tank_reading invalid: PARKED saved twice', 'ORA-20007', SQLCODE, SQLERRM);
  END;
  BEGIN
    pr_record_tank_reading(999999, 'PARKED', 20);
    show('P15', 'pr_record_tank_reading invalid: trip does not exist', 'ORA-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P15', 'pr_record_tank_reading invalid: trip does not exist', 'ORA-20001', SQLCODE, SQLERRM);
  END;

  l_claimed := 35;
  pr_record_refuel(l_trip_id, 10, 45, l_claimed, l_refuel_id);
  show('P16', 'pr_record_refuel normal: 10 to 45 L, claim 35', '35', TO_CHAR(l_claimed));

  l_claimed := NULL;
  pr_record_refuel(l_trip2_id, 12.5, 50, l_claimed, l_refuel_id);
  show('P17', 'pr_record_refuel IN OUT: no claim, gain filled in', '37.5', TO_CHAR(l_claimed));

  BEGIN
    l_claimed := 10;
    pr_record_refuel(l_trip_id, 30, 20, l_claimed, l_refuel_id);
    show('P18', 'pr_record_refuel invalid: level went down', 'ORA-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P18', 'pr_record_refuel invalid: level went down', 'ORA-20003', SQLCODE, SQLERRM);
  END;
  BEGIN
    l_claimed := 50;
    pr_record_refuel(l_trip_id, 10, 60, l_claimed, l_refuel_id);
    show('P19', 'pr_record_refuel invalid: 60 L into a 50 L tank', 'ORA-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P19', 'pr_record_refuel invalid: 60 L into a 50 L tank', 'ORA-20003', SQLCODE, SQLERRM);
  END;
  BEGIN
    l_claimed := 30;
    pr_record_refuel(l_trip_id, 10, 40, l_claimed, l_refuel_id);
    show('P20', 'pr_record_refuel invalid: second refuel on one trip', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN expect_error('P20', 'pr_record_refuel invalid: second refuel on one trip', 'ORA-20007', SQLCODE, SQLERRM);
  END;
END;
/

ROLLBACK;

SELECT COUNT(*) AS test_trips_left_after_rollback FROM trips WHERE vehicle_id = 8 AND ved_trip_no >= 99000;
