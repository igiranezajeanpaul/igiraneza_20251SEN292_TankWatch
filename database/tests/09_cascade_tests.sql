-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200

SELECT USER AS connected_user, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS') AS tested_at FROM dual;

COLUMN cascade_trip NEW_VALUE cascade_trip
SELECT MIN(t.trip_id) AS cascade_trip
FROM   trips t
WHERE  EXISTS (SELECT 1 FROM tank_readings r WHERE r.trip_id = t.trip_id)
AND    NOT EXISTS (SELECT 1 FROM alerts a WHERE a.trip_id = t.trip_id)
AND    NOT EXISTS (SELECT 1 FROM refuels f WHERE f.trip_id = t.trip_id);

SELECT (SELECT COUNT(*) FROM drive_readings WHERE trip_id = &cascade_trip) AS drive_readings,
       (SELECT COUNT(*) FROM tank_readings WHERE trip_id = &cascade_trip) AS tank_readings,
       (SELECT COUNT(*) FROM simulated_events WHERE trip_id = &cascade_trip) AS simulated_events
FROM   dual;

DELETE FROM trips WHERE trip_id = &cascade_trip;

SELECT (SELECT COUNT(*) FROM drive_readings WHERE trip_id = &cascade_trip) AS drive_readings,
       (SELECT COUNT(*) FROM tank_readings WHERE trip_id = &cascade_trip) AS tank_readings,
       (SELECT COUNT(*) FROM simulated_events WHERE trip_id = &cascade_trip) AS simulated_events
FROM   dual;
ROLLBACK;

COLUMN null_refuel NEW_VALUE null_refuel
SELECT MIN(refuel_id) AS null_refuel FROM alerts WHERE refuel_id IS NOT NULL;

SELECT alert_id, alert_type, refuel_id FROM alerts WHERE refuel_id = &null_refuel;

DELETE FROM refuels WHERE refuel_id = &null_refuel;

SELECT alert_id, alert_type, refuel_id FROM alerts
WHERE  alert_type = 'OVERSTATED_REFUEL' AND refuel_id IS NULL;
ROLLBACK;

COLUMN busy_vehicle NEW_VALUE busy_vehicle
SELECT MIN(vehicle_id) AS busy_vehicle FROM trips;

SELECT COUNT(*) AS trips_of_vehicle FROM trips WHERE vehicle_id = &busy_vehicle;

DELETE FROM vehicles WHERE vehicle_id = &busy_vehicle;

SELECT COUNT(*) AS trips_of_vehicle FROM trips WHERE vehicle_id = &busy_vehicle;
ROLLBACK;
