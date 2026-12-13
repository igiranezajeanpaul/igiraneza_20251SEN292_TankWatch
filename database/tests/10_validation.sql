-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

SELECT USER AS connected_user, SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS') AS checked_at FROM dual;

SELECT 'readings' AS data, (SELECT COUNT(*) FROM stg_readings) AS staging_rows,
       (SELECT COUNT(*) FROM drive_readings) AS table_rows FROM dual
UNION ALL
SELECT 'trips', (SELECT COUNT(DISTINCT veh_id || '-' || trip) FROM stg_readings),
       (SELECT COUNT(*) FROM trips) FROM dual
UNION ALL
SELECT 'vehicles', (SELECT COUNT(*) FROM stg_vehicles), (SELECT COUNT(*) FROM vehicles) FROM dual
UNION ALL
SELECT 'engines', (SELECT COUNT(DISTINCT engine_spec) FROM stg_vehicles), (SELECT COUNT(*) FROM engines) FROM dual
UNION ALL
SELECT 'tank readings', (SELECT COUNT(*) FROM stg_tank_readings), (SELECT COUNT(*) FROM tank_readings) FROM dual
UNION ALL
SELECT 'refuels', (SELECT COUNT(*) FROM stg_refuels), (SELECT COUNT(*) FROM refuels) FROM dual
UNION ALL
SELECT 'simulated events', (SELECT COUNT(*) FROM stg_simulated_events), (SELECT COUNT(*) FROM simulated_events) FROM dual;

SELECT 'vehicles without engine' AS orphan_check, COUNT(*) AS orphans
FROM   vehicles v LEFT JOIN engines e ON e.engine_id = v.engine_id WHERE e.engine_id IS NULL
UNION ALL
SELECT 'trips without vehicle', COUNT(*)
FROM   trips t LEFT JOIN vehicles v ON v.vehicle_id = t.vehicle_id WHERE v.vehicle_id IS NULL
UNION ALL
SELECT 'readings without trip', COUNT(*)
FROM   drive_readings d LEFT JOIN trips t ON t.trip_id = d.trip_id WHERE t.trip_id IS NULL
UNION ALL
SELECT 'tank readings without trip', COUNT(*)
FROM   tank_readings r LEFT JOIN trips t ON t.trip_id = r.trip_id WHERE t.trip_id IS NULL
UNION ALL
SELECT 'refuels without trip', COUNT(*)
FROM   refuels f LEFT JOIN trips t ON t.trip_id = f.trip_id WHERE t.trip_id IS NULL
UNION ALL
SELECT 'alerts without trip', COUNT(*)
FROM   alerts a LEFT JOIN trips t ON t.trip_id = a.trip_id WHERE t.trip_id IS NULL
UNION ALL
SELECT 'audit rows without alert', COUNT(*)
FROM   audit_log l LEFT JOIN alerts a ON a.alert_id = l.alert_id WHERE a.alert_id IS NULL
UNION ALL
SELECT 'events without trip', COUNT(*)
FROM   simulated_events s LEFT JOIN trips t ON t.trip_id = s.trip_id WHERE t.trip_id IS NULL;

SELECT DECODE(constraint_type, 'P', 'PRIMARY KEY', 'R', 'FOREIGN KEY', 'U', 'UNIQUE', 'C', 'CHECK / NOT NULL',
              'O', 'VIEW READ ONLY', 'V', 'VIEW CHECK OPTION', constraint_type) AS type,
       status, validated, COUNT(*) AS constraints
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%' AND table_name NOT LIKE 'BIN$%'
GROUP  BY constraint_type, status, validated
ORDER  BY constraint_type;

SELECT v.vehicle_type, COUNT(DISTINCT v.vehicle_id) AS vehicles, COUNT(t.trip_id) AS trips
FROM   vehicles v
JOIN   trips t ON t.vehicle_id = v.vehicle_id
GROUP  BY v.vehicle_type
ORDER  BY trips DESC;

SELECT a.alert_type, a.status, COUNT(*) AS alerts, ROUND(AVG(a.missing_litres), 2) AS avg_litres
FROM   alerts a
GROUP  BY a.alert_type, a.status
ORDER  BY a.alert_type, a.status;

SELECT s.event_type,
       COUNT(*) AS planted,
       SUM(CASE WHEN EXISTS (SELECT 1 FROM alerts a WHERE a.trip_id = s.trip_id AND a.status = 'CONFIRMED') THEN 1 ELSE 0 END) AS confirmed_by_rule
FROM   simulated_events s
GROUP  BY s.event_type;

SELECT t.vehicle_id, COUNT(*) AS trips
FROM   trips t
GROUP  BY t.vehicle_id
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM trips GROUP BY vehicle_id))
ORDER  BY trips DESC
FETCH FIRST 10 ROWS ONLY;
