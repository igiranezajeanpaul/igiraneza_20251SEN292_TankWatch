-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100

CREATE OR REPLACE VIEW vw_trip_report AS
SELECT t.trip_id,
       t.vehicle_id,
       v.vehicle_type,
       e.engine_spec,
       t.ved_trip_no,
       t.start_time,
       (SELECT COUNT(*) FROM drive_readings d WHERE d.trip_id = t.trip_id) AS readings,
       (SELECT MAX(d.speed_kmh) FROM drive_readings d WHERE d.trip_id = t.trip_id) AS max_speed_kmh,
       p.level_l AS parked_level_l,
       s.level_l AS settled_level_l,
       n.level_l AS end_level_l
FROM   trips t
JOIN   vehicles v ON v.vehicle_id = t.vehicle_id
JOIN   engines e ON e.engine_id = v.engine_id
LEFT JOIN tank_readings p ON p.trip_id = t.trip_id AND p.reading_point = 'PARKED'
LEFT JOIN tank_readings s ON s.trip_id = t.trip_id AND s.reading_point = 'SETTLED'
LEFT JOIN tank_readings n ON n.trip_id = t.trip_id AND n.reading_point = 'END';

CREATE OR REPLACE VIEW vw_daily_trip_summary AS
SELECT TRUNC(t.start_time) AS trip_day,
       COUNT(DISTINCT t.vehicle_id) AS vehicles,
       COUNT(*) AS trips,
       SUM(CASE WHEN a.status = 'CONFIRMED' THEN 1 ELSE 0 END) AS confirmed_alerts,
       SUM(CASE WHEN a.status = 'CLEARED' THEN 1 ELSE 0 END) AS cleared_alerts
FROM   trips t
LEFT JOIN alerts a ON a.trip_id = t.trip_id
GROUP  BY TRUNC(t.start_time);

CREATE OR REPLACE VIEW vw_open_alerts AS
SELECT a.alert_id,
       a.alert_type,
       a.status,
       a.missing_litres,
       a.raised_at,
       t.vehicle_id,
       t.ved_trip_no,
       r.claimed_litres
FROM   alerts a
JOIN   trips t ON t.trip_id = a.trip_id
LEFT JOIN refuels r ON r.refuel_id = a.refuel_id
WHERE  a.status IN ('SUSPECTED', 'CONFIRMED')
WITH READ ONLY CONSTRAINT vw_open_alerts_ro;

CREATE OR REPLACE VIEW vw_fuel_drop_alerts AS
SELECT alert_id, trip_id, alert_type, status, missing_litres, raised_at, closed_at, resolution_note
FROM   alerts
WHERE  alert_type = 'FUEL_DROP'
WITH CHECK OPTION CONSTRAINT vw_fuel_drop_alerts_chk;

SELECT * FROM vw_trip_report WHERE parked_level_l IS NOT NULL ORDER BY start_time FETCH FIRST 15 ROWS ONLY;
SELECT * FROM vw_daily_trip_summary ORDER BY trip_day;
SELECT * FROM vw_open_alerts ORDER BY raised_at;
SELECT status, COUNT(*) FROM vw_fuel_drop_alerts GROUP BY status;

SELECT view_name, read_only FROM user_views ORDER BY view_name;
