-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100

SELECT USER AS connected_user, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS') AS run_at FROM dual;

SELECT t.vehicle_id, e.engine_spec, t.ved_trip_no, t.start_time, a.alert_type, a.status, a.missing_litres
FROM   alerts a
JOIN   trips t ON t.trip_id = a.trip_id
JOIN   vehicles v ON v.vehicle_id = t.vehicle_id
JOIN   engines e ON e.engine_id = v.engine_id
ORDER  BY t.start_time;

SELECT t.vehicle_id, COUNT(DISTINCT t.trip_id) AS trips, COUNT(*) AS readings,
       ROUND(AVG(d.speed_kmh), 1) AS avg_speed_kmh, MAX(d.speed_kmh) AS max_speed_kmh
FROM   trips t
JOIN   drive_readings d ON d.trip_id = t.trip_id
GROUP  BY t.vehicle_id
ORDER  BY readings DESC
FETCH FIRST 10 ROWS ONLY;

SELECT e.fuel_system, COUNT(*) AS vehicles, ROUND(AVG(e.displacement_l), 2) AS avg_litres
FROM   vehicles v
JOIN   engines e ON e.engine_id = v.engine_id
GROUP  BY e.fuel_system
ORDER  BY vehicles DESC;

SELECT vehicle_id, ved_trip_no, start_time
FROM   trips
WHERE  trip_id IN (SELECT trip_id FROM alerts WHERE status = 'CONFIRMED')
ORDER  BY start_time;

SELECT v.vehicle_id, v.vehicle_type,
       (SELECT COUNT(*) FROM trips t WHERE t.vehicle_id = v.vehicle_id) AS trips
FROM   vehicles v
WHERE  NOT EXISTS (SELECT 1 FROM trips t WHERE t.vehicle_id = v.vehicle_id)
FETCH FIRST 10 ROWS ONLY;

SELECT f.refuel_id, t.vehicle_id, f.claimed_litres, f.level_after_l - f.level_before_l AS measured_gain
FROM   refuels f
JOIN   trips t ON t.trip_id = f.trip_id
WHERE  f.claimed_litres - (f.level_after_l - f.level_before_l) >
       (SELECT AVG(claimed_litres - (level_after_l - level_before_l)) FROM refuels)
ORDER  BY f.claimed_litres DESC;

SELECT * FROM vw_trip_report WHERE parked_level_l IS NOT NULL ORDER BY start_time FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_daily_trip_summary ORDER BY trip_day;
SELECT * FROM vw_open_alerts ORDER BY raised_at;
SELECT * FROM vw_fuel_drop_alerts ORDER BY raised_at;

UPDATE vw_open_alerts SET status = 'CLEARED' WHERE ROWNUM = 1;

INSERT INTO vw_fuel_drop_alerts (trip_id, alert_type, status, missing_litres)
VALUES ((SELECT MIN(trip_id) FROM trips), 'OVERSTATED_REFUEL', 'CONFIRMED', 5);
ROLLBACK;
