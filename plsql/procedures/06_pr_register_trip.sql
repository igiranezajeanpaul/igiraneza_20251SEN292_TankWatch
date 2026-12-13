-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Saves a new trip sent by a vehicle's tracker and hands back the new trip_id.
-- No COMMIT here: the caller decides when the trip and its readings are saved together.

CREATE OR REPLACE PROCEDURE pr_register_trip (
  p_vehicle_id  IN  trips.vehicle_id%TYPE,
  p_ved_trip_no IN  trips.ved_trip_no%TYPE,
  p_start_time  IN  trips.start_time%TYPE,
  p_trip_id     OUT trips.trip_id%TYPE
)
IS
  e_check_failed EXCEPTION;
  e_value_missing EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_failed, -2290);
  PRAGMA EXCEPTION_INIT(e_value_missing, -1400);

  l_vehicle_id vehicles.vehicle_id%TYPE;
BEGIN
  SELECT vehicle_id
  INTO   l_vehicle_id
  FROM   vehicles
  WHERE  vehicle_id = p_vehicle_id;

  INSERT INTO trips (vehicle_id, ved_trip_no, start_time)
  VALUES (l_vehicle_id, p_ved_trip_no, p_start_time)
  RETURNING trip_id INTO p_trip_id;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_vehicle_not_found,
      'Vehicle ' || NVL(TO_CHAR(p_vehicle_id), '(none)') || ' does not exist.');
  WHEN DUP_VAL_ON_INDEX THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_already_recorded,
      'Vehicle ' || p_vehicle_id || ' already has trip number ' || p_ved_trip_no || '.');
  WHEN e_check_failed THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_trip,
      'The trip number must be above zero and the start time cannot be before the first VED day.');
  WHEN e_value_missing THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_trip,
      'Trip number and start time are both required.');
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_unexpected,
      'The trip could not be saved: ' || SQLERRM);
END pr_register_trip;
/

SHOW ERRORS PROCEDURE pr_register_trip
