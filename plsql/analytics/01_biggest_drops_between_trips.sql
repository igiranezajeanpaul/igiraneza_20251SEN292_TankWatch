-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Business question: at which stops did the tank level fall the most between the end of
-- one trip and the moment the car was found parked for the next one?
-- LAG compares each trip with the same vehicle's previous trip.

SET LINESIZE 200
SET PAGESIZE 50

WITH levels AS (
  SELECT t.trip_id, t.vehicle_id, t.ved_trip_no, t.start_time,
         MAX(CASE WHEN r.reading_point = 'PARKED' THEN r.level_l END) AS parked_l,
         MAX(CASE WHEN r.reading_point = 'SETTLED' THEN r.level_l END) AS settled_l,
         MAX(CASE WHEN r.reading_point = 'END' THEN r.level_l END) AS end_l
  FROM   trips t
  JOIN   tank_readings r ON r.trip_id = t.trip_id
  GROUP  BY t.trip_id, t.vehicle_id, t.ved_trip_no, t.start_time
), compared AS (
  SELECT l.*,
         LAG(l.end_l) OVER (PARTITION BY l.vehicle_id ORDER BY l.start_time, l.ved_trip_no) AS prev_end_l
  FROM   levels l
)
SELECT vehicle_id, ved_trip_no, TO_CHAR(start_time, 'DD-MON-YY') AS trip_day,
       prev_end_l, parked_l, settled_l,
       prev_end_l - parked_l  AS drop_when_parked_l,
       prev_end_l - settled_l AS drop_after_moving_l
FROM   compared
WHERE  prev_end_l - parked_l > 0
ORDER  BY drop_when_parked_l DESC
FETCH  FIRST 10 ROWS ONLY;
