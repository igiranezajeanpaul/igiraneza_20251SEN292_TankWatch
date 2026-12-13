-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Lookup: turns the vehicle number and VED trip number a driver knows into the internal trip_id.

CREATE OR REPLACE FUNCTION fn_get_trip_id (
  p_vehicle_id  IN trips.vehicle_id%TYPE,
  p_ved_trip_no IN trips.ved_trip_no%TYPE
) RETURN trips.trip_id%TYPE
IS
  l_trip_id trips.trip_id%TYPE;
BEGIN
  SELECT trip_id
  INTO   l_trip_id
  FROM   trips
  WHERE  vehicle_id = p_vehicle_id
  AND    ved_trip_no = p_ved_trip_no;

  RETURN l_trip_id;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_trip_not_found,
      'Vehicle ' || NVL(TO_CHAR(p_vehicle_id), '(none)') || ' has no trip number '
      || NVL(TO_CHAR(p_ved_trip_no), '(none)') || '.');
  WHEN TOO_MANY_ROWS THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_unexpected,
      'More than one trip matches. Check the unique key on trips.');
END fn_get_trip_id;
/

SHOW ERRORS FUNCTION fn_get_trip_id
