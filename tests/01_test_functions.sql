-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Normal, edge and invalid tests for the four functions. Functions do not change data.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS run_by,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI') AS run_at
FROM   dual;

DECLARE
  l_trip_id  trips.trip_id%TYPE;
  l_expected VARCHAR2(40);
  l_result   VARCHAR2(400);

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

  -- Turns a validation answer into OK or REJECTED so it can be compared.
  FUNCTION verdict (p_result IN VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE WHEN p_result = tankwatch_pkg.c_valid THEN 'OK' ELSE 'REJECTED' END;
  END verdict;
BEGIN
  l_trip_id := fn_get_trip_id(132, 1702);

  show('F01', 'fn_missing_litres normal: 20.00 down to 9.65', '10.35', TO_CHAR(fn_missing_litres(20, 9.65)));
  show('F02', 'fn_missing_litres edge: level did not change', '0', TO_CHAR(fn_missing_litres(25, 25)));
  show('F03', 'fn_missing_litres edge: level went up (refuel)', '-5', TO_CHAR(fn_missing_litres(20, 25)));
  BEGIN
    l_result := TO_CHAR(fn_missing_litres(NULL, 10));
    show('F04', 'fn_missing_litres invalid: a level is missing', 'ORA-20002', l_result);
  EXCEPTION WHEN OTHERS THEN
    show('F04', 'fn_missing_litres invalid: a level is missing', 'ORA-20002', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;

  show('F05', 'fn_validate_refuel normal: 10 to 40, claim 30', 'OK', verdict(fn_validate_refuel(l_trip_id, 10, 40, 30)));
  show('F06', 'fn_validate_refuel edge: filled to exactly 50 L', 'OK', verdict(fn_validate_refuel(l_trip_id, 10, 50, 40)));
  l_result := fn_validate_refuel(l_trip_id, 10, 50.01, 40);
  show('F07', 'fn_validate_refuel edge: 50.01 L, just over the tank', 'REJECTED', verdict(l_result));
  note(l_result);
  l_result := fn_validate_refuel(l_trip_id, 30, 20, 10);
  show('F08', 'fn_validate_refuel invalid: level went down', 'REJECTED', verdict(l_result));
  note(l_result);
  l_result := fn_validate_refuel(l_trip_id, 10, 40, 0);
  show('F09', 'fn_validate_refuel invalid: claimed 0 litres', 'REJECTED', verdict(l_result));
  note(l_result);
  l_result := fn_validate_refuel(999999, 10, 40, 30);
  show('F10', 'fn_validate_refuel invalid: trip does not exist', 'REJECTED', verdict(l_result));
  note(l_result);

  SELECT TO_CHAR(trip_id) INTO l_expected FROM trips WHERE vehicle_id = 132 AND ved_trip_no = 1702;
  show('F11', 'fn_get_trip_id normal: vehicle 132, trip 1702', l_expected, TO_CHAR(fn_get_trip_id(132, 1702)));
  BEGIN
    l_result := TO_CHAR(fn_get_trip_id(132, 999999));
    show('F12', 'fn_get_trip_id invalid: unknown trip number', 'ORA-20001', l_result);
  EXCEPTION WHEN OTHERS THEN
    show('F12', 'fn_get_trip_id invalid: unknown trip number', 'ORA-20001', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
  BEGIN
    l_result := TO_CHAR(fn_get_trip_id(NULL, 1702));
    show('F13', 'fn_get_trip_id invalid: no vehicle given', 'ORA-20001', l_result);
  EXCEPTION WHEN OTHERS THEN
    show('F13', 'fn_get_trip_id invalid: no vehicle given', 'ORA-20001', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;

  show('F14', 'fn_vehicle_loss_l normal: vehicle 132', '10.35', TO_CHAR(fn_vehicle_loss_l(132)));
  show('F15', 'fn_vehicle_loss_l edge: vehicle 8 has no alerts', '0', TO_CHAR(fn_vehicle_loss_l(8)));
  BEGIN
    l_result := TO_CHAR(fn_vehicle_loss_l(999999));
    show('F16', 'fn_vehicle_loss_l invalid: vehicle does not exist', 'ORA-20008', l_result);
  EXCEPTION WHEN OTHERS THEN
    show('F16', 'fn_vehicle_loss_l invalid: vehicle does not exist', 'ORA-20008', 'ORA' || SQLCODE);
    note(SQLERRM);
  END;
  SELECT TO_CHAR(COUNT(*)) INTO l_result FROM vehicles WHERE fn_vehicle_loss_l(vehicle_id) > 0;
  show('F17', 'fn_vehicle_loss_l called from SQL: vehicles with loss', '14', l_result);
END;
/
