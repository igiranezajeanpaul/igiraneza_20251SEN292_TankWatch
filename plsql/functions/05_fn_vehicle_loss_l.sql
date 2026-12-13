-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Calculation: total confirmed fuel lost by one vehicle, in litres.
-- Cleared alerts are left out because they were slope or sensor noise.

CREATE OR REPLACE FUNCTION fn_vehicle_loss_l (
  p_vehicle_id IN vehicles.vehicle_id%TYPE
) RETURN NUMBER
IS
  l_vehicle_id vehicles.vehicle_id%TYPE;
  l_loss_l     NUMBER;
BEGIN
  SELECT vehicle_id
  INTO   l_vehicle_id
  FROM   vehicles
  WHERE  vehicle_id = p_vehicle_id;

  SELECT NVL(SUM(a.missing_litres), 0)
  INTO   l_loss_l
  FROM   alerts a
  JOIN   trips t ON t.trip_id = a.trip_id
  WHERE  t.vehicle_id = l_vehicle_id
  AND    a.alert_type = tankwatch_pkg.c_type_fuel_drop
  AND    a.status = tankwatch_pkg.c_status_confirmed;

  RETURN l_loss_l;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(tankwatch_pkg.c_err_vehicle_not_found,
      'Vehicle ' || NVL(TO_CHAR(p_vehicle_id), '(none)') || ' does not exist.');
END fn_vehicle_loss_l;
/

SHOW ERRORS FUNCTION fn_vehicle_loss_l
