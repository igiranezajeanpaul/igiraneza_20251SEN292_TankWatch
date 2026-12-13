-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Calculation: how many litres are gone between two tank readings.
-- A negative result means the level went up, for example after a refuel.

CREATE OR REPLACE FUNCTION fn_missing_litres (
  p_level_before IN tank_readings.level_l%TYPE,
  p_level_after  IN tank_readings.level_l%TYPE
) RETURN NUMBER
IS
BEGIN
  IF p_level_before IS NULL OR p_level_after IS NULL THEN
    RAISE tankwatch_pkg.e_invalid_reading;
  END IF;

  RETURN ROUND(p_level_before - p_level_after, 2);

EXCEPTION
  WHEN tankwatch_pkg.e_invalid_reading THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_reading,
      'Both tank levels are needed to work out missing litres.');
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_reading,
      'A tank level is not a valid number.');
END fn_missing_litres;
/

SHOW ERRORS FUNCTION fn_missing_litres
