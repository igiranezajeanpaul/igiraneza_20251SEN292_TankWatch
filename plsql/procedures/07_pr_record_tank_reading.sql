-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Saves one tank level reading (PARKED, SETTLED or END) for a trip.
-- The level is checked against the tank size of that vehicle before it is saved.

CREATE OR REPLACE PROCEDURE pr_record_tank_reading (
  p_trip_id       IN tank_readings.trip_id%TYPE,
  p_reading_point IN tank_readings.reading_point%TYPE,
  p_level_l       IN tank_readings.level_l%TYPE
)
IS
  l_point      tank_readings.reading_point%TYPE;
  l_capacity_l vehicles.tank_capacity_l%TYPE;
BEGIN
  l_point := UPPER(TRIM(p_reading_point));

  IF l_point IS NULL OR l_point NOT IN (tankwatch_pkg.c_point_parked,
                                        tankwatch_pkg.c_point_settled,
                                        tankwatch_pkg.c_point_end) THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_reading,
      'The reading point must be ' || tankwatch_pkg.c_point_parked || ', '
      || tankwatch_pkg.c_point_settled || ' or ' || tankwatch_pkg.c_point_end || '.');
  END IF;

  SELECT v.tank_capacity_l
  INTO   l_capacity_l
  FROM   trips t
  JOIN   vehicles v ON v.vehicle_id = t.vehicle_id
  WHERE  t.trip_id = p_trip_id;

  IF p_level_l IS NULL OR p_level_l < 0 OR p_level_l > l_capacity_l THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_reading,
      'The tank level must be between 0 and ' || l_capacity_l || ' litres for this vehicle.');
  END IF;

  INSERT INTO tank_readings (trip_id, reading_point, level_l, data_source)
  VALUES (p_trip_id, l_point, p_level_l, tankwatch_pkg.c_source_sensor);

EXCEPTION
  WHEN tankwatch_pkg.e_invalid_reading THEN
    RAISE;
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_trip_not_found,
      'Trip ' || NVL(TO_CHAR(p_trip_id), '(none)') || ' does not exist.');
  WHEN DUP_VAL_ON_INDEX THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_already_recorded,
      'Trip ' || p_trip_id || ' already has a ' || l_point || ' reading.');
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_unexpected,
      'The reading could not be saved: ' || SQLERRM);
END pr_record_tank_reading;
/

SHOW ERRORS PROCEDURE pr_record_tank_reading
