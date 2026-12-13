-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Saves a refuel. p_claimed_litres is IN OUT: if the driver gave no claim,
-- the measured increase is stored and handed back so the caller sees what was saved.

CREATE OR REPLACE PROCEDURE pr_record_refuel (
  p_trip_id        IN     refuels.trip_id%TYPE,
  p_level_before_l IN     refuels.level_before_l%TYPE,
  p_level_after_l  IN     refuels.level_after_l%TYPE,
  p_claimed_litres IN OUT refuels.claimed_litres%TYPE,
  p_refuel_id      OUT    refuels.refuel_id%TYPE
)
IS
  l_check VARCHAR2(200);
BEGIN
  IF p_claimed_litres IS NULL THEN
    p_claimed_litres := p_level_after_l - p_level_before_l;
  END IF;

  l_check := fn_validate_refuel(p_trip_id, p_level_before_l, p_level_after_l, p_claimed_litres);

  IF l_check <> tankwatch_pkg.c_valid THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_invalid_refuel, l_check);
  END IF;

  INSERT INTO refuels (trip_id, level_before_l, level_after_l, claimed_litres, data_source)
  VALUES (p_trip_id, p_level_before_l, p_level_after_l, p_claimed_litres, tankwatch_pkg.c_source_sensor)
  RETURNING refuel_id INTO p_refuel_id;

EXCEPTION
  WHEN tankwatch_pkg.e_invalid_refuel THEN
    RAISE;
  WHEN DUP_VAL_ON_INDEX THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_already_recorded,
      'A refuel is already recorded for trip ' || p_trip_id || '.');
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_unexpected,
      'The refuel could not be saved: ' || SQLERRM);
END pr_record_refuel;
/

SHOW ERRORS PROCEDURE pr_record_refuel
