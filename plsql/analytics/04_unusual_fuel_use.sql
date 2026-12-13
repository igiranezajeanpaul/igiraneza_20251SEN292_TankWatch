-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Business question: which trips used far more fuel than that car normally uses?
-- Fuel used is the SETTLED level minus the END level. AVG over the vehicle gives its normal use,
-- so a trip several times above it may mean a leak or fuel taken during the trip.

SET LINESIZE 200
SET PAGESIZE 50

WITH used AS (
  SELECT t.vehicle_id, t.ved_trip_no, t.start_time,
         MAX(CASE WHEN r.reading_point = 'SETTLED' THEN r.level_l END)
         - MAX(CASE WHEN r.reading_point = 'END' THEN r.level_l END) AS used_l
  FROM   trips t
  JOIN   tank_readings r ON r.trip_id = t.trip_id
  GROUP  BY t.vehicle_id, t.ved_trip_no, t.start_time
), compared AS (
  SELECT u.*,
         ROUND(AVG(u.used_l) OVER (PARTITION BY u.vehicle_id), 2) AS vehicle_avg_l,
         COUNT(*) OVER (PARTITION BY u.vehicle_id) AS vehicle_trips
  FROM   used u
)
SELECT vehicle_id, ved_trip_no, TO_CHAR(start_time, 'DD-MON-YY') AS trip_day,
       used_l, vehicle_avg_l, vehicle_trips,
       ROUND(used_l / vehicle_avg_l, 1) AS times_normal
FROM   compared
WHERE  vehicle_trips >= 3
AND    vehicle_avg_l > 0
ORDER  BY times_normal DESC
FETCH  FIRST 10 ROWS ONLY;
