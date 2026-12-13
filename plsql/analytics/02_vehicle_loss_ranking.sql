-- Name: Igiraneza Jean Paul
-- Student ID: 20251SEN292
-- Group: mon
-- Project: TankWatch (vehicle fuel theft detection)

-- Business question: which vehicles lost the most confirmed fuel this week,
-- and what share of the total loss does each one carry?
-- RANK orders the vehicles; RATIO_TO_REPORT gives each vehicle's share.

SET LINESIZE 200
SET PAGESIZE 50

SELECT RANK() OVER (ORDER BY SUM(a.missing_litres) DESC) AS loss_rank,
       t.vehicle_id,
       COUNT(*) AS confirmed_drops,
       SUM(a.missing_litres) AS litres_lost,
       ROUND(100 * RATIO_TO_REPORT(SUM(a.missing_litres)) OVER (), 1) AS share_pct
FROM   alerts a
JOIN   trips t ON t.trip_id = a.trip_id
WHERE  a.alert_type = 'FUEL_DROP'
AND    a.status = 'CONFIRMED'
GROUP  BY t.vehicle_id
ORDER  BY loss_rank, t.vehicle_id;
