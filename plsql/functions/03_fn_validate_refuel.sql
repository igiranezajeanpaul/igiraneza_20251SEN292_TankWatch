-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Validation: checks a refuel before it is saved.
-- Returns tankwatch_pkg.c_valid ('OK') or a sentence that says what is wrong.

CREATE OR REPLACE FUNCTION fn_validate_refuel (
  p_trip_id        IN trips.trip_id%TYPE,
  p_level_before_l IN refuels.level_before_l%TYPE,
  p_level_after_l  IN refuels.level_after_l%TYPE,
  p_claimed_litres IN refuels.claimed_litres%TYPE
) RETURN VARCHAR2
IS
  l_capacity_l vehicles.tank_capacity_l%TYPE;
BEGIN
  IF p_level_before_l IS NULL OR p_level_after_l IS NULL OR p_claimed_litres IS NULL THEN
    RETURN 'Level before, level after and claimed litres are all required.';
  END IF;

  SELECT v.tank_capacity_l
  INTO   l_capacity_l
  FROM   trips t
  JOIN   vehicles v ON v.vehicle_id = t.vehicle_id
  WHERE  t.trip_id = p_trip_id;

  IF p_level_before_l < 0 THEN
    RETURN 'The level before refuelling cannot be below zero.';
  ELSIF p_level_after_l <= p_level_before_l THEN
    RETURN 'The level after refuelling must be higher than the level before.';
  ELSIF p_level_after_l > l_capacity_l THEN
    RETURN 'The level after refuelling (' || p_level_after_l || ' L) is more than the tank holds ('
           || l_capacity_l || ' L).';
  ELSIF p_claimed_litres <= 0 THEN
    RETURN 'Claimed litres must be more than zero.';
  END IF;

  RETURN tankwatch_pkg.c_valid;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 'Trip ' || p_trip_id || ' does not exist.';
  WHEN VALUE_ERROR THEN
    RETURN 'One of the refuel values is not a valid number.';
END fn_validate_refuel;
/

SHOW ERRORS FUNCTION fn_validate_refuel
