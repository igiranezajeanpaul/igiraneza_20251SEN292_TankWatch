-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

SET ECHO ON
SET LINESIZE 200

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

INSERT INTO engines (engine_spec, cylinders, fuel_system, displacement_l)
SELECT spec,
       TO_NUMBER(COALESCE(REGEXP_SUBSTR(spec, '^([0-9]+)-', 1, 1, NULL, 1),
                          REGEXP_SUBSTR(spec, '(^| )[VIH]-?([0-9]+)( |$)', 1, 1, NULL, 2),
                          REGEXP_SUBSTR(spec, '([0-9]+)cyl', 1, 1, NULL, 1))),
       REGEXP_SUBSTR(spec, '^[0-9]+-([^ ]+)', 1, 1, NULL, 1),
       TO_NUMBER(REGEXP_SUBSTR(spec, '([0-9]+(\.[0-9]+)?) ?L', 1, 1, NULL, 1))
FROM   (SELECT DISTINCT engine_spec AS spec FROM stg_vehicles WHERE engine_spec IS NOT NULL);

INSERT INTO vehicles (vehicle_id, engine_id, vehicle_type, transmission, generalized_weight_lb)
SELECT TO_NUMBER(s.veh_id), e.engine_id, s.vehicle_type, s.transmission, TO_NUMBER(s.generalized_weight)
FROM   stg_vehicles s
JOIN   engines e ON e.engine_spec = s.engine_spec;

INSERT INTO trips (vehicle_id, ved_trip_no, start_time)
SELECT TO_NUMBER(veh_id), TO_NUMBER(trip), DATE '2017-10-31' + MIN(TO_NUMBER(day_num))
FROM   stg_readings
GROUP  BY TO_NUMBER(veh_id), TO_NUMBER(trip);

INSERT INTO drive_readings (trip_id, offset_ms, speed_kmh, maf_gps, stft_bank1_pct, ltft_bank1_pct)
SELECT t.trip_id, TO_NUMBER(s.timestamp_ms), TO_NUMBER(s.vehicle_speed),
       TO_NUMBER(s.maf), TO_NUMBER(s.stft_b1), TO_NUMBER(s.ltft_b1)
FROM   stg_readings s
JOIN   trips t ON t.vehicle_id = TO_NUMBER(s.veh_id) AND t.ved_trip_no = TO_NUMBER(s.trip);

INSERT INTO tank_readings (trip_id, reading_point, level_l)
SELECT t.trip_id, s.reading_point, TO_NUMBER(s.level_l)
FROM   stg_tank_readings s
JOIN   trips t ON t.vehicle_id = TO_NUMBER(s.vehicle_id) AND t.ved_trip_no = TO_NUMBER(s.ved_trip_no);

INSERT INTO refuels (trip_id, level_before_l, level_after_l, claimed_litres)
SELECT t.trip_id, TO_NUMBER(s.level_before_l), TO_NUMBER(s.level_after_l), TO_NUMBER(s.claimed_litres)
FROM   stg_refuels s
JOIN   trips t ON t.vehicle_id = TO_NUMBER(s.vehicle_id) AND t.ved_trip_no = TO_NUMBER(s.ved_trip_no);

INSERT INTO simulated_events (trip_id, event_type, litres)
SELECT t.trip_id, s.event_type, TO_NUMBER(s.litres)
FROM   stg_simulated_events s
JOIN   trips t ON t.vehicle_id = TO_NUMBER(s.vehicle_id) AND t.ved_trip_no = TO_NUMBER(s.ved_trip_no);

INSERT INTO alerts (trip_id, alert_type, status, missing_litres, raised_at)
WITH levels AS (
  SELECT t.trip_id, t.vehicle_id, t.start_time,
         MAX(CASE WHEN r.reading_point = 'PARKED' THEN r.level_l END) AS parked,
         MAX(CASE WHEN r.reading_point = 'SETTLED' THEN r.level_l END) AS settled,
         MAX(CASE WHEN r.reading_point = 'END' THEN r.level_l END) AS end_level
  FROM   trips t
  JOIN   tank_readings r ON r.trip_id = t.trip_id
  GROUP  BY t.trip_id, t.vehicle_id, t.start_time
), ordered AS (
  SELECT l.*, LAG(l.end_level) OVER (PARTITION BY l.vehicle_id ORDER BY l.start_time) AS prev_end
  FROM   levels l
), checked AS (
  SELECT o.trip_id, o.start_time,
         o.prev_end - o.parked AS drop_parked,
         o.prev_end - NVL(f.level_before_l, o.settled) AS drop_settled
  FROM   ordered o
  LEFT JOIN refuels f ON f.trip_id = o.trip_id
  WHERE  o.prev_end IS NOT NULL
)
SELECT trip_id, 'FUEL_DROP',
       CASE WHEN drop_settled > 3 THEN 'CONFIRMED' ELSE 'CLEARED' END,
       GREATEST(drop_parked, drop_settled),
       start_time
FROM   checked
WHERE  drop_parked > 3 OR drop_settled > 3;

INSERT INTO alerts (trip_id, refuel_id, alert_type, status, missing_litres, raised_at)
SELECT f.trip_id, f.refuel_id, 'OVERSTATED_REFUEL', 'CONFIRMED',
       f.claimed_litres - (f.level_after_l - f.level_before_l), t.start_time
FROM   refuels f
JOIN   trips t ON t.trip_id = f.trip_id
WHERE  f.claimed_litres > (f.level_after_l - f.level_before_l) + 3;

INSERT INTO audit_log (alert_id, old_status, new_status, changed_at)
SELECT alert_id, NULL, 'SUSPECTED', raised_at FROM alerts;

INSERT INTO audit_log (alert_id, old_status, new_status, changed_at)
SELECT alert_id, 'SUSPECTED', status, raised_at + 1 / 1440 FROM alerts WHERE status <> 'SUSPECTED';

COMMIT;

SELECT 'engines' AS table_name, COUNT(*) AS rows_loaded FROM engines
UNION ALL SELECT 'vehicles', COUNT(*) FROM vehicles
UNION ALL SELECT 'trips', COUNT(*) FROM trips
UNION ALL SELECT 'drive_readings', COUNT(*) FROM drive_readings
UNION ALL SELECT 'tank_readings', COUNT(*) FROM tank_readings
UNION ALL SELECT 'refuels', COUNT(*) FROM refuels
UNION ALL SELECT 'simulated_events', COUNT(*) FROM simulated_events
UNION ALL SELECT 'alerts', COUNT(*) FROM alerts
UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log;
