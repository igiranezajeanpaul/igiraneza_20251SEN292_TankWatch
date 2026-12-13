-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Business question: how does confirmed fuel loss build up over the week?
-- SUM with an ordered window gives a running total day by day.

SET LINESIZE 200
SET PAGESIZE 50

WITH days AS (
  SELECT DISTINCT TRUNC(start_time) AS trip_day FROM trips
), daily AS (
  SELECT d.trip_day,
         COUNT(a.alert_id) AS confirmed_drops,
         NVL(SUM(a.missing_litres), 0) AS litres_lost
  FROM   days d
  LEFT   JOIN trips t ON TRUNC(t.start_time) = d.trip_day
  LEFT   JOIN alerts a ON a.trip_id = t.trip_id
                      AND a.alert_type = 'FUEL_DROP'
                      AND a.status = 'CONFIRMED'
  GROUP  BY d.trip_day
)
SELECT TO_CHAR(trip_day, 'DY DD-MON-YY') AS trip_day,
       confirmed_drops,
       litres_lost,
       SUM(litres_lost) OVER (ORDER BY trip_day ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_l
FROM   daily
ORDER  BY daily.trip_day;
